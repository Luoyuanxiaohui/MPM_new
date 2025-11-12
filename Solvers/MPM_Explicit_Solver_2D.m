% MPM显式求解器
% 实现MPM方法的显式时间积分求解器
% 基于Zhou2025论文的MPM算法实现
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================

function [Grid, Particle, solver] = MPM_Explicit_Solver_2D(Grid, Particle, solver, mapping_type)
% MPM_Explicit_Solver_2D - MPM显式求解器
%
% 语法:
%   [Grid, Particle, solver] = MPM_Explicit_Solver_2D(Grid, Particle, solver)
%   [Grid, Particle, solver] = MPM_Explicit_Solver_2D(Grid, Particle, solver, mapping_type)
%
% 输入参数:
%   Grid - Grid_2D对象
%   Particle - Particle_2D对象
%   solver - MPM_Simulation对象
%   mapping_type - 映射策略类型 ('standard', 'apic') (可选)
%
% 输出参数:
%   Grid - 更新后的Grid_2D对象
%   Particle - 更新后的Particle_2D对象
%   solver - 更新后的MPM_Simulation对象
%
% 说明:
%   执行MPM显式求解器单步计算，包括P2G映射、边界条件、动量求解、G2P映射和本构模型计算

% 设置默认映射类型
if nargin < 4
    mapping_type = Mapping_Factory.STANDARD;
end

% 验证映射类型
if ~Mapping_Factory.validate_mapping_type(mapping_type)
    error('不支持的映射类型: %s', mapping_type);
end

%% 1. 形函数计算（每步更新）
tic_shape = tic;

% 使用形状函数工厂
shape_func = ShapeFunction_Factory.create(solver.shape_function_type);

% 计算所有质点的基坐标
particles_num = Particle.particles_num;

% 性能优化：避免重复计算网格尺寸倒数
grid_size = Grid.grid_size;
grid_limits = Grid.grid_limits;

% 向量化计算所有质点的归一化坐标
Xp_all = (Particle.particles_coord - [grid_limits(1), grid_limits(3)]) ./ grid_size;

% 确定每个质点对应的基节点
base_all = floor(Xp_all - 0.5);
fx_all = Xp_all - base_all;

% 计算形状函数权重和梯度
[weight_table, weight_gradient_table] = shape_func.compute(particles_num, fx_all, grid_size);

shape_function_time = toc(tic_shape);

% 记录形函数计算时间到性能统计
solver.performance_manager = solver.performance_manager.update_performance_stats('ShapeFunction', shape_function_time);

%% 3. 使用工厂创建映射策略
mapping_strategy = Mapping_Factory.create_mapping(mapping_type);

%% 4. P2G映射（第一阶段：只映射质量和动量）

[Grid, p2g_time] = mapping_strategy.particle_to_grid(Grid, Particle, ...
    weight_table, weight_gradient_table, base_all, ...
    solver.gravity, solver.dtime, shape_func);

% 记录P2G映射时间到性能统计
solver.performance_manager = solver.performance_manager.update_performance_stats('P2G', p2g_time);

% 在动量求解前应用位移增量边界条件（P2G阶段）
tic_boundary = tic;

% 只有当边界类型不是'none'时才应用边界条件
if ~strcmp(solver.boundary_type, 'none')
    % 应用位移增量边界条件（在P2G阶段设置位移增量）
    Grid = Boundary_Conditions.apply_displacement_boundary(Grid);
end

boundary_time = toc(tic_boundary);
solver.performance_manager = solver.performance_manager.update_performance_stats('Boundary', boundary_time);

%% 5. 求解动量方程（包含阻尼）
[Grid, Particle] = MPM_Solve_Momentum(Grid, Particle, solver.dtime);

% 在动量求解后应用速度边界条件（G2P阶段前）
tic_velocity_boundary = tic;

% 应用速度边界条件（在动量求解后设置速度）
if ~strcmp(solver.boundary_type, 'none')
    Grid = Boundary_Conditions.apply_velocity_boundary(Grid);
end

velocity_boundary_time = toc(tic_velocity_boundary);
solver.performance_manager = solver.performance_manager.update_performance_stats('Boundary', velocity_boundary_time);

%% 6. G2P映射（使用中间速度）
[Particle, g2p_time] = mapping_strategy.grid_to_particle(Grid, Particle, ...
    weight_table, weight_gradient_table, base_all, Xp_all, solver.dtime, shape_func);

% 记录G2P映射时间到性能统计
solver.performance_manager = solver.performance_manager.update_performance_stats('G2P', g2p_time);

%% 7. 本构模型计算 - 使用直接应力更新（避免重复计算）
tic_constitutive = tic;

% 获取应变增量
strain_increment = Particle.particle_strain_increment;

% 应用投影方案（如果启用）
if ~isempty(solver.projection_scheme) && solver.projection_scheme.enabled
    % 检查投影网格是否已初始化
    if isempty(solver.projection_scheme.projection_grid)
        % 初始化投影网格
        solver.projection_scheme = solver.projection_scheme.initialize_projection_grid(...
            Grid, Particle, solver.shape_function_type);
    end
    
    % 每个时间步重新计算投影网格形函数（因为质点位置变化）
    solver.projection_scheme.projection_grid = ...
        solver.projection_scheme.projection_grid.compute_shape_functions(...
        Particle, solver.shape_function_type);
    
    % 应用投影方案 (HE(2025)公式28-29)，传递形函数类型
    modified_strain_increment = solver.projection_scheme.apply_projection(...
        strain_increment, Particle, Grid, solver.shape_function_type);
else
    % 未启用投影方案，使用原始应变增量
    modified_strain_increment = strain_increment;
end

% 使用直接应力更新方法（避免重复计算）
% 与参考MPM项目和FEM参考代码的架构一致
Particle = Particle.update_stress_direct(modified_strain_increment);

constitutive_time = toc(tic_constitutive);
solver.performance_manager = solver.performance_manager.update_performance_stats('Constitutive', constitutive_time);

%% 9. 更新求解器状态
solver.current_step = solver.current_step + 1;
solver.total_time = solver.current_step * solver.dtime;

end
