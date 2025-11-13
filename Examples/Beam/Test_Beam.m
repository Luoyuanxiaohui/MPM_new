% 梁模型测试脚本
% 实现MPM梁模型的完整测试流程
% 包括网格创建、质点生成、材料设置、边界条件、实时动画和模拟运行
% 每次实现了新功能的测试案例
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================

function Test_Beam()
%% # 测试梁模型
clear; clc;

% 设置路径 - setup_project在Scripts文件夹中
current_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(current_dir));
addpath(fullfile(project_root, 'Scripts'));
setup_project();

fprintf('=== 测试梁模型 ===\n\n');

%% 1. 创建网格
fprintf('1. 创建网格...\n');
grid_size = [0.5, 0.5];               % 网格大小
grid_limits = [-2, 25, -14, 6];      % 网格区域
Grid = Grid_2D(grid_size, grid_limits);
fprintf('   网格创建完成: %d x %d 网格节点\n', Grid.gridnum_x+1, Grid.gridnum_y+1);

%% 2. 创建质点
fprintf('2. 创建质点...\n');
particles_per_cell = 4;               % 每单元4个质点
particle_region = [0, 18, 0, 4];      % 质点区域

Particle = Particle_2D();
Particle = Particle.generate_particles_in_region(particle_region, grid_size, particles_per_cell);
fprintf('   质点创建完成: %d 个质点\n', Particle.particles_num);

%% 3-1. 设置材料参数
fprintf('3. 设置材料参数...\n');
E = 1e7;                  % 杨氏模量
nu = 0.3;                 % 泊松比
rho = 1000;               % 密度

% 使用新的材料参数管理
material = Material_Parameters.create_elastic(E, nu, rho);

% 设置材料参数
Particle = Particle.set_material_parameters(material);
fprintf('   材料参数设置完成\n');

% 显示材料信息
material.display_info();
%% 3-2. 配置投影方案
fprintf('4. 配置投影方案...\n');
projection_config.enabled = true;      % 启用投影方案
projection_config.gamma_ratio = 2.0;   % 投影网格间距比

% 创建投影方案对象
projection_scheme = ProjectionScheme(projection_config);
fprintf('   投影方案已配置: enabled=%s, gamma_ratio=%.1f\n', ...
    mat2str(projection_scheme.enabled), projection_scheme.gamma_ratio);

%% 4. 创建模拟控制器
fprintf('4. 创建模拟控制器...\n');
simulation = MPM_Simulation();
simulation.dtime = 4e-4;                  % 时间步长
simulation.target_total_time = 0.1;        % 目标总时间
simulation.gravity = [0, -9.8];           % 重力加速度
simulation.boundary_type = 'fixed';       % 边界类型（固定边界）
simulation.solver_type = 'explicit';      % 求解器类型
Grid.damping_coefficient = 0.9;           % 人工阻尼系数 (0.0-1.0)，增加阻尼抑制初始振荡
simulation.mapping_type = 'apic';         % 映射策略类型
simulation.enable_CFL = true;             % 启用CFL条件（只在初始检查）
simulation.CFL_number = 0.1;              % CFL数
fprintf('   模拟控制器创建完成\n');

% 设置GIMP形状函数
simulation.shape_function_type = 'gimp';
fprintf(['形状函数类型设置为:', simulation.shape_function_type,'\n']);

% 阻尼系数说明：
% 0.0 - 无阻尼
% 0.01-0.1 - 轻微阻尼，适合大多数情况
% 0.1-0.3 - 中等阻尼，适合快速收敛
% 0.3-1.0 - 强阻尼，适合抑制振荡


%% 5. 设置边界条件
fprintf('5. 设置边界条件...\n');
% 预计算边界节点索引
Grid = Boundary_Conditions.precompute_boundary_indices(Grid, 3);  % 边界厚度3个网格单元

% 设置左边界条件：固定左边界中间部分（x和y方向都固定为0）
boundary_coords = [0, 0, particle_region(3), particle_region(4)];  % [xmin, xmax, ymin, ymax]
Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'left', [1, 1], [0, 0], boundary_coords);
fprintf('   边界条件设置完成\n');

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

% 显示当前质点状态
h_particles = Particle.show_value(Particle.particle_stress(:, 1), Grid.grid_limits);
Grid.show_grid();
% 显示边界条件并获取图例句柄
h_boundary = Grid.show_boundary();
PlotConfig.apply_colormap(gca);
colorbar;

% 添加图例（包含边界条件）
legend_handles = [h_initial, h_particles];
legend_labels = {'Initial Region', 'Current State'};

% 添加边界条件图例
if ~isempty(h_boundary)
    legend_handles = [legend_handles, h_boundary];
    for i = 1:length(h_boundary)
        legend_labels{end+1} = h_boundary(i).DisplayName;
    end
end

legend(legend_handles, legend_labels, ...
    'Location', 'best', 'FontSize', PlotConfig.Font.TextSize);
drawnow;

%% 7. 清理输出目录
fprintf('7. 清理输出目录...\n');
output_dir = DirectoryManager.get_case_output_dir(DirectoryManager.CASE_BEAM);

% 清理输出目录
DirectoryManager.clean_output_dir(DirectoryManager.CASE_BEAM, 'keep_structure', true);
fprintf('   输出目录已清理: %s\n', output_dir);

%% 8. 运行模拟
fprintf('8. 运行模拟...\n');

% 保存模拟配置
% 创建HDF5输出管理器来保存配置
hdf5_config = struct();
hdf5_config.save_interval = 100;  % 设置保存间隔
hdf5_config.case_type = DirectoryManager.CASE_BEAM;  % 设置案例类型
hdf5_config.verbose = true;  % 启用详细输出
hdf5_config.output_dir = DirectoryManager.get_case_output_dir(DirectoryManager.CASE_BEAM);  % 设置输出目录
hdf5_manager = HDF5OutputManager(hdf5_config);
hdf5_manager.save_simulation_config(simulation, Grid, Particle);

% 运行模拟（基于总时间控制）
% 使用配置结构体简化参数传递
sim_config.total_time = simulation.target_total_time;
sim_config.save_interval = 100;      % 每100步保存一次结果
sim_config.progress_interval = 50;   % 每50步输出一次进度
sim_config.plot_interval = 100;      % 每100步更新一次云图
sim_config.enable_realtime_animation = true; % 启用实时动画
sim_config.h_fig = h_fig;
sim_config.h_ax = h_ax;
sim_config.particle_region = particle_region;  % 传递初始质点区域
sim_config.case_type = DirectoryManager.CASE_BEAM;  % 设置案例类型

[simulation, Grid, Particle] = simulation.solve(Grid, Particle, sim_config);

%% 9. 模拟完成
fprintf('9. 模拟完成:\n');

fprintf('\n=== 梁模型模拟完成 ===\n');

end