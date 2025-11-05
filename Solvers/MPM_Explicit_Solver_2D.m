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

% 使用新的形状函数工厂
shape_func = ShapeFunction_Factory.create(solver.shape_function_type);

% 计算所有质点的基坐标 (基于存档版本的计算方式)
particles_num = Particle.particles_num;
Xp_all = (Particle.particles_coord - [Grid.grid_limits(1), Grid.grid_limits(3)]) ./ Grid.grid_size;

% 使用存档版本的基坐标计算方式
base_all = floor(Xp_all - 0.5);
fx_all = Xp_all - base_all;

% 计算形状函数权重和梯度
[weight_table, weight_gradient_table] = shape_func.compute(particles_num, fx_all, Grid.grid_size);

shape_function_time = toc(tic_shape);

% 记录形函数计算时间到性能统计
solver.performance_stats.ShapeFunction = solver.performance_stats.ShapeFunction + shape_function_time;

%% 3. 使用工厂创建映射策略
mapping_strategy = Mapping_Factory.create_mapping(mapping_type);

%% 4. P2G映射（第一阶段：只映射质量和动量）
[Grid, p2g_time] = mapping_strategy.particle_to_grid(Grid, Particle, ...
    weight_table, weight_gradient_table, base_all, ...
    solver.gravity, solver.dtime, shape_func);

% 记录P2G映射时间到性能统计
solver.performance_stats.P2G = solver.performance_stats.P2G + p2g_time;

%% 5. 求解动量方程（包含阻尼）
[Grid, Particle] = MPM_Solve_Momentum(Grid, Particle, solver.dtime);

% 在动量求解后重新应用边界条件 - 参考代码做法
tic_boundary = tic;
Grid = Boundary_Conditions.apply_fixed_velocity_boundary(Grid);
boundary_time = toc(tic_boundary);
solver.performance_stats.Boundary = solver.performance_stats.Boundary + boundary_time;

%% 6. G2P映射（使用中间速度）
[Particle, g2p_time] = mapping_strategy.grid_to_particle(Grid, Particle, ...
    weight_table, weight_gradient_table, base_all, Xp_all, solver.dtime, shape_func);

% 记录G2P映射时间到性能统计
solver.performance_stats.G2P = solver.performance_stats.G2P + g2p_time;

%% 7. 本构模型计算 - 使用应力增量更新
tic_constitutive = tic;

% 8.  使用G2P映射中计算的应变增量更新应力
Particle = Particle.update_stress_increment(Particle.particle_strain_increment);
constitutive_time = toc(tic_constitutive);
solver.performance_stats.Constitutive = solver.performance_stats.Constitutive + constitutive_time;

%% 9. 更新求解器状态
solver.current_step = solver.current_step + 1;
solver.total_time = solver.current_step * solver.dtime;

end
