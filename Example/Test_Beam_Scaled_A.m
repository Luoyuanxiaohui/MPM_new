% 梁模型测试脚本 - 方案A：缩小几何尺寸100倍
% 实现MPM梁模型的完整测试流程，按照方案A修改几何尺寸
% 保持材料参数，缩小几何尺寸100倍，将18米梁改为18厘米梁，网格尺寸改为5mm，时间步长改为1e-5秒
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月6日
% ================================================================

function Test_Beam_Scaled_A()
%% # 测试梁模型 - 方案A：缩小几何尺寸100倍
clear; clc;

% 设置路径 - setup_paths在上一级文件夹中
current_dir = fileparts(mfilename('fullpath'));
parent_dir = fileparts(current_dir);
addpath(parent_dir);
setup_paths();

fprintf('=== 使用新的MPM类结构测试梁模型 - 方案A：缩小几何尺寸100倍 ===\n\n');

%% 1. 创建网格
fprintf('1. 创建网格...\n');
grid_size = [0.005, 0.005];           % 网格大小：5mm x 5mm
grid_limits = [-0.02, 0.25, -0.14, 0.06];  % 网格区域：缩小100倍
Grid = Grid_2D(grid_size, grid_limits);
fprintf('   网格创建完成: %d x %d 网格节点\n', Grid.gridnum_x+1, Grid.gridnum_y+1);

%% 2. 创建质点
fprintf('2. 创建质点...\n');
particles_per_cell = 4;               % 每单元4个质点
particle_region = [0, 0.18, 0, 0.04]; % 质点区域：18厘米 x 4厘米（缩小100倍）

Particle = Particle_2D();
Particle = Particle.generate_particles_in_region(particle_region, grid_size, particles_per_cell);
fprintf('   质点创建完成: %d 个质点\n', Particle.particles_num);

%% 3. 设置材料参数
fprintf('3. 设置材料参数...\n');
E = 1e7;                  % 杨氏模量（保持不变）
nu = 0.3;                 % 泊松比（保持不变）
rho = 1000;               % 密度（保持不变）

% 使用新的材料参数管理
material = Material_Parameters.create_elastic(E, nu, rho);

% 设置材料参数
Particle = Particle.set_material_parameters(material);
fprintf('   材料参数设置完成\n');

% 显示材料信息
material.display_info();

%% 4. 创建模拟控制器
fprintf('4. 创建模拟控制器...\n');
simulation = MPM_Simulation();
simulation.dtime = 1e-5;                  % 时间步长：1e-5秒
simulation.target_total_time = 0.2;       % 目标总时间：0.2秒（缩小100倍）
simulation.gravity = [0, -9.8];           % 重力加速度（保持不变）
simulation.boundary_type = 'fixed';       % 边界类型（固定边界）
simulation.solver_type = 'explicit';      % 求解器类型
Grid.damping_coefficient = 0.9;           % 人工阻尼系数 (0.0-1.0)，增加阻尼抑制初始振荡
simulation.mapping_type = 'apic';         % 映射策略类型
simulation.enable_CFL = true;             % 启用CFL条件自动调整时间步长
simulation.CFL_number = 0.1;              % CFL数
simulation.cfl_output_interval = 200;     % CFL信息输出间隔 (每200步输出一次)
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
Grid = Boundary_Conditions.set_boundary(Grid, 'left', [1, 1], [0, 0], boundary_coords);
fprintf('   边界条件设置完成\n');

%% 6. 显示初始状态并初始化实时动画
fprintf('6. 显示初始状态...\n');
[h_fig, h_ax] = Visualizer.show_initial_state(Grid, Particle);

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
Grid.show_boundary();
PlotConfig.apply_colormap(gca);
colorbar;

% 添加图例
legend([h_initial, h_particles], {'Initial Region', 'Current State'}, ...
    'Location', 'best', 'FontSize', PlotConfig.Font.TextSize);
drawnow;

%% 7. 清理输出目录
fprintf('7. 清理输出目录...\n');
output_dir = './output_scaled_A';  % 使用专门的输出目录

% 确保输出目录存在
if ~exist(output_dir, 'dir')
    mkdir(output_dir);
end

% 清理输出目录中的所有文件
files = dir(output_dir);
for i = 1:length(files)
    if ~files(i).isdir && ~strcmp(files(i).name, '.') && ~strcmp(files(i).name, '..')
        delete(fullfile(output_dir, files(i).name));
    end
end
fprintf('   输出目录已清理: %s\n', output_dir);

%% 8. 运行模拟
fprintf('8. 运行模拟...\n');

% 保存模拟配置
DataManager.save_simulation_config(simulation, Grid, Particle, output_dir);

% 运行模拟（基于总时间控制）
% 使用配置结构体简化参数传递
sim_config.total_time = simulation.target_total_time;
sim_config.save_interval = 100;      % 每100步保存一次结果
sim_config.progress_interval = 50;   % 每50步输出一次进度
sim_config.plot_interval = 100;      % 每100步更新一次云图
sim_config.cfl_output_interval = 200; % 每200步输出一次CFL信息
sim_config.enable_realtime_animation = true; % 启用实时动画
sim_config.h_fig = h_fig;
sim_config.h_ax = h_ax;
sim_config.particle_region = particle_region;  % 传递初始质点区域
sim_config.output_dir = output_dir;

[simulation, Grid, Particle] = simulation.solve(Grid, Particle, sim_config);

%% 9. 模拟完成
fprintf('9. 模拟完成:\n');

fprintf('\n=== 梁模型模拟完成 - 方案A：缩小几何尺寸100倍 ===\n');
fprintf('模拟数据已保存到 ./output_scaled_A 目录中\n');
fprintf('如需后处理，请运行相应的后处理函数\n');

end