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

% 计算所有质点的基坐标 
particles_num = Particle.particles_num;
Xp_all = (Particle.particles_coord - [Grid.grid_limits(1), Grid.grid_limits(3)]) ./ Grid.grid_size;

% 确定每个质点对应的基节点
base_all = floor(Xp_all - 0.5);
fx_all = Xp_all - base_all;

% 调试：检查边界质点的坐标计算
for p = 1:particles_num
    x = Particle.particles_coord(p, 1);
    y = Particle.particles_coord(p, 2);
    is_boundary_particle = (x <= Grid.grid_limits(1) + Grid.grid_size(1)) || ...
                          (x >= Grid.grid_limits(2) - Grid.grid_size(1)) || ...
                          (y <= Grid.grid_limits(3) + Grid.grid_size(2)) || ...
                          (y >= Grid.grid_limits(4) - Grid.grid_size(2));
    
    if is_boundary_particle
        base = base_all(p, :);
        fx = fx_all(p, :);
        
        % 检查基坐标和归一化坐标是否合理
        if any(base < -1) || any(base > Grid.gridnum_x + 1) || ...
           any(fx < -0.5) || any(fx > 1.5)
            warning('边界质点坐标异常: 位置[%.3f,%.3f], base=[%d,%d], fx=[%.3f,%.3f]', ...
                x, y, base(1), base(2), fx(1), fx(2));
        end
    end
end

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

% 调试：检查边界质点的应力奇异值
for p = 1:Particle.particles_num
    x = Particle.particles_coord(p, 1);
    y = Particle.particles_coord(p, 2);
    stress = Particle.particle_stress(p, :);
    
    % 检查是否为边界质点
    is_boundary_particle = (x <= Grid.grid_limits(1) + Grid.grid_size(1)) || ...
                          (x >= Grid.grid_limits(2) - Grid.grid_size(1)) || ...
                          (y <= Grid.grid_limits(3) + Grid.grid_size(2)) || ...
                          (y >= Grid.grid_limits(4) - Grid.grid_size(2));
    
    if is_boundary_particle
        % 检查应力是否异常
        if any(isnan(stress)) || any(isinf(stress)) || any(abs(stress) > 1e10)
            warning('边界质点应力奇异: 位置[%.3f,%.3f], 应力[%.3e,%.3e,%.3e]', ...
                x, y, stress(1), stress(2), stress(3));
        end
        
        % 检查应变增量是否异常
        strain_inc = Particle.particle_strain_increment(p, :);
        if any(isnan(strain_inc)) || any(isinf(strain_inc)) || any(abs(strain_inc) > 1)
            warning('边界质点应变增量异常: 位置[%.3f,%.3f], 应变增量[%.3e,%.3e,%.3e]', ...
                x, y, strain_inc(1), strain_inc(2), strain_inc(3));
        end
    end
end

constitutive_time = toc(tic_constitutive);
solver.performance_stats.Constitutive = solver.performance_stats.Constitutive + constitutive_time;

%% 9. 更新求解器状态
solver.current_step = solver.current_step + 1;
solver.total_time = solver.current_step * solver.dtime;

end
