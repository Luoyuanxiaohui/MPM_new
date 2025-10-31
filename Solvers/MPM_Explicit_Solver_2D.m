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

%% 1. 网格重置
Grid = Grid.reset_grid_mass_momentum_force();

%% 2. 形函数计算（每步更新）
[weight_table, weight_gradient_table, base_all, Xp_all] = ...
    ShapeFunction_2D.compute_shape_functions(Grid, Particle, solver.shape_function_type);

%% 3. 使用工厂创建映射策略
mapping_strategy = Mapping_Factory.create_mapping(mapping_type);

%% 4. P2G映射（第一阶段：只映射质量和动量）
[Grid, p2g_time] = mapping_strategy.particle_to_grid(Grid, Particle, ...
    weight_table, weight_gradient_table, base_all, ...
    solver.gravity, solver.dtime);

%% 5. 应用边界条件
Grid = Boundary_Conditions.apply_boundary_conditions(Grid, solver.boundary_type);

%% 6. 求解动量方程（包含阻尼）
[Grid, Particle] = MPM_Solve_Momentum(Grid, Particle, solver.dtime);

%% 7. 应用边界条件
Grid = Boundary_Conditions.apply_boundary_conditions(Grid, solver.boundary_type);

%% 8. G2P映射（使用中间速度）
[Particle, g2p_time] = mapping_strategy.grid_to_particle(Grid, Particle, ...
    weight_table, base_all, Xp_all, solver.dtime);

%% 9. 本构模型计算
tic_constitutive = tic;

Particle = Particle.update_stress();
constitutive_time = toc(tic_constitutive);
solver.performance_stats.Constitutive = solver.performance_stats.Constitutive + constitutive_time;

%% 10. 更新求解器状态
solver.current_step = solver.current_step + 1;
solver.total_time = solver.current_step * solver.dtime;

end
