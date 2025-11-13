% 颗粒柱坍塌测试脚本
% 实现颗粒柱坍塌的MPM模拟测试
% 使用Mohr-Coulomb本构模型模拟颗粒材料的坍塌行为
% 包括网格创建、质点生成、材料设置、边界条件、实时动画和模拟运行
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月6日
% ================================================================

function Test_Granular_Column_Collapse()
%% # 测试颗粒柱坍塌
clear; clc;

% 设置路径
setup_project();

fprintf('=== 使用Mohr-Coulomb本构模型测试颗粒柱坍塌 ===\n\n');

%% 1. 创建网格 (基于论文参数)
fprintf('1. 创建网格...\n');
% 论文参数: 网格宽度550mm, 高度102.5mm, 每个网格单元2.5mm
grid_cell_size = 0.005;
grid_width = 0.55;
grid_height = 0.14;

grid_size = [grid_cell_size, grid_cell_size];
grid_limits = [-0.04, grid_width, -0.04, grid_height];  % 从(0,0)开始
Grid = Grid_2D(grid_size, grid_limits);
fprintf('   网格创建完成: %d x %d 网格节点\n', Grid.gridnum_x+1, Grid.gridnum_y+1);

%% 2. 创建质点 (颗粒柱 - 基于论文参数)
fprintf('2. 创建质点...\n');
particles_per_cell = 1;              % 每个网格单元1个质点

% 颗粒柱几何参数 (论文: 高度0.1m, 宽度0.2m)
column_width = 0.2;                   % 0.2m宽度
column_height = 0.1;                  % 0.1m高度
column_x = 0.0;                       % 柱左侧位置
column_y = 0.0;                       % 柱底部位置

particle_region = [column_x, column_x + column_width, column_y, column_y + column_height];

Particle = Particle_2D();
Particle = Particle.generate_particles_in_region(particle_region, grid_size, particles_per_cell);
fprintf('   质点创建完成: %d 个质点\n', Particle.particles_num);

%% 3. 设置材料参数
fprintf('3. 设置材料参数...\n');
% 材料参数
unit_weight = 20.4;        % 单位重量 [kN/m³] = 20.4 kN/m³
E = 5840;                  % 杨氏模量 [kPa] = 5840 kPa
nu = 0.3;                  % 泊松比
phi = 21.9;                % 内摩擦角 [°]
coh = 0;                   % 粘聚力 [kPa] = 0 kPa
dia = 0;                   % 剪胀角 [°] = 0°

% 单位转换和计算
E = E * 1000;              % kPa → Pa
coh = coh * 1000;          % kPa → Pa
rho = unit_weight * 1000 / 10;  % 单位重量 → 密度 [kg/m³]

% 使用Mohr-Coulomb材料
%material = Material_Parameters.create_mohrcoulomb(E, nu, rho, phi, dia, coh);
material = Material_Parameters.create_elastic(E, nu, rho);
% 设置材料参数
Particle = Particle.set_material_parameters(material);
fprintf('   材料参数设置完成\n');

% 显示材料信息
material.display_info();

%% 4. 创建模拟控制器 (基于论文参数)
fprintf('4. 创建模拟控制器...\n');
simulation = MPM_Simulation();
simulation.dtime = 2.416310e-05;               % 时间步长
simulation.target_total_time = 2;     % 目标总时间
simulation.gravity = [0, -10];           % 重力加速度
simulation.boundary_type = 'fixed';       % 边界类型（固定边界）
simulation.solver_type = 'explicit';      % 求解器类型
Grid.damping_coefficient = 0.9;           % 人工阻尼系数
simulation.mapping_type = 'apic';         % 映射策略类型
simulation.enable_CFL = true;            % 启用CFL条件（只在初始检查）
simulation.CFL_number = 0.3;              % CFL数
fprintf('   模拟控制器创建完成\n');

% 设置形状函数
simulation.shape_function_type = 'bspline_quadratic'; % 二次B样条形函数
fprintf(['形状函数类型设置为:', simulation.shape_function_type,'\n']);

%% 4.1 应用K0地应力平衡
fprintf('4.1 应用K0地应力平衡...\n');
% 对于Mohr-Coulomb材料，使用Jaky公式计算K0: K0 = 1 - sin(φ)
phi_rad = phi * pi / 180;
K0 = 1 - sin(phi_rad);
fprintf('   根据Jaky公式计算K0: K0 = 1 - sin(%.1f°) = %.3f\n', phi, K0);

% 使用K0地应力平衡方法施加初始应力
Particle = Geostatic_Equilibrium.apply_K0_geostatic_stress(Particle, simulation.gravity, material, 'K0', K0, 'reference_y', 0);

%% 5. 设置边界条件
fprintf('5. 设置边界条件...\n');
% 预计算边界节点索引
Grid = Boundary_Conditions.precompute_boundary_indices(Grid, 3);  % 边界厚度3个网格单元

% 设置底部边界条件：整个网格底部固定Y方向
boundary_coords = [particle_region(1), Grid.grid_limits(2), particle_region(3), particle_region(3)+0.01];  % 整个网格底部边界
Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'bottom', [0, 1], [0, 0], boundary_coords);

% 设置左侧边界条件：质点区域左侧固定X方向
boundary_coords = [particle_region(1), particle_region(1)+0.01, particle_region(3), particle_region(4)];  % 质点区域左侧边界
Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'left', [1, 0], [0, 0], boundary_coords);

fprintf('   边界条件设置完成 (整个网格底部固定Y方向，质点左边固定X方向)\n');
%% 3-2. 配置投影方案
fprintf('4. 配置投影方案...\n');
projection_config.enabled = true;      % 启用投影方案
projection_config.gamma_ratio = 2.0;   % 投影网格间距比

% 创建投影方案对象
projection_scheme = ProjectionScheme(projection_config);
fprintf('   投影方案已配置: enabled=%s, gamma_ratio=%.1f\n', ...
    mat2str(projection_scheme.enabled), projection_scheme.gamma_ratio);
%% 6. 显示初始状态并初始化实时动画
fprintf('6. 显示初始状态...\n');
% 使用新的静态可视化管理器
static_visualizer = VisualizerFactory.create('static');
[h_fig, h_ax] = static_visualizer.show_initial_state(Grid, Particle);

% 初始化实时动画
fprintf('   初始化实时动画...\n');
% 显示初始质点范围作为对比（矩形区域）- 使用定义的particle_region
hold on;
x_min = particle_region(1);
x_max = particle_region(2);
y_min = particle_region(3);
y_max = particle_region(4);
x_rect = [x_min, x_max, x_max, x_min, x_min];
y_rect = [y_min, y_min, y_max, y_max, y_min];
h_initial = plot(x_rect, y_rect, 'k--', 'LineWidth', PlotConfig.get_boundary_line_width(), 'Color', PlotConfig.get_boundary_color());

% 显示当前质点状态 (使用应力云图)
h_particles = Particle.show_value(Particle.particle_stress(:, 1), Grid.grid_limits);
Grid.show_grid();
% 显示边界条件并获取图例句柄
h_boundary = Grid.show_boundary();
PlotConfig.apply_colormap(gca);
colorbar;

% 添加图例（包含边界条件）
legend_handles = [h_initial, h_particles];
legend_labels = {'Initial Column', 'Current State'};

% 添加边界条件图例
if ~isempty(h_boundary)
    legend_handles = [legend_handles, h_boundary];
    for i = 1:length(h_boundary)
        legend_labels{end+1} = h_boundary(i).DisplayName;
    end
end

legend(legend_handles, legend_labels, ...
    'Location', 'best', 'FontSize', PlotConfig.Font.TextSize);
title('Granular Column Collapse - Initial State');
drawnow;

%% 7. 清理输出目录
fprintf('7. 清理输出目录...\n');
output_dir = DirectoryManager.get_case_output_dir(DirectoryManager.CASE_GRANULAR);

% 清理输出目录
DirectoryManager.clean_output_dir(DirectoryManager.CASE_GRANULAR, 'keep_structure', true);
fprintf('   输出目录已清理: %s\n', output_dir);

%% 8. 运行模拟
fprintf('8. 运行模拟...\n');

% 保存模拟配置
% 创建HDF5输出管理器来保存配置
hdf5_config = struct();
hdf5_config.output_dir = output_dir;
hdf5_config.save_interval = 100;  % 设置保存间隔
hdf5_config.case_type = DirectoryManager.CASE_GRANULAR;  % 设置案例类型
hdf5_manager = HDF5OutputManager(hdf5_config);
hdf5_manager.save_simulation_config(simulation, Grid, Particle);

% 运行模拟（基于总时间控制）
% 使用配置结构体简化参数传递
sim_config.total_time = simulation.target_total_time;
sim_config.save_interval = 100;       % 每100步保存一次结果
sim_config.progress_interval = 50;    % 每50步输出一次进度
sim_config.plot_interval = 20;        % 每20步更新一次云图
sim_config.enable_realtime_animation = true; % 启用实时动画
sim_config.h_fig = h_fig;
sim_config.h_ax = h_ax;
sim_config.particle_region = particle_region;  % 传递初始质点区域
sim_config.output_dir = output_dir;
sim_config.enable_vtk_output = false;  % 禁用VTK输出（保持HDF5输出）
sim_config.hdf5_save_interval = 100;   % HDF5保存间隔

[simulation, Grid, Particle] = simulation.solve(Grid, Particle, sim_config);

%% 9. 模拟完成
fprintf('9. 模拟完成:\n');

fprintf('\n=== 颗粒柱坍塌模拟完成 ===\n');
fprintf('模拟数据已保存到 %s 目录中\n', output_dir);
fprintf('总模拟时间: %.3f s \n', simulation.target_total_time);
fprintf('总时间步数: %d 步\n', simulation.current_step);

end