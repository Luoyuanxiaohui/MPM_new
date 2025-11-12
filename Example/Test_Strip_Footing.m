% 条形基础大贯入测试脚本
% 实现条形基础在Tresca土体上的大贯入模拟
% 基于Monforte et al.的PFEM研究，使用投影方案解决体积锁定问题
%
% 几何建模：四个边界点 (0,0), (10,0), (10,10), (0,10)
% 条形基础：左侧 (0,10) 到 (1,10) 范围
% 材料参数：Tresca土体，近似不可压缩
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================

function Test_Strip_Footing()
%% # 测试条形基础大贯入
clear; clc;

% 设置路径
setup_paths();

fprintf('=== 条形基础大贯入测试 ===\n\n');

%% 1. 创建网格
fprintf('1. 创建网格...\n');
% 基于论文参数：网格单元尺寸0.05m，顶部需要更高空间
grid_cell_size = 0.1;  % 0.05m x 0.05m 网格 (论文参数)
grid_limits = [0, 10, 0, 12];  % 计算域：10m x 12m (顶部加高2m)
Grid = Grid_2D([grid_cell_size, grid_cell_size], grid_limits);
fprintf('   网格创建完成: %d x %d 网格节点\n', Grid.gridnum_x+1, Grid.gridnum_y+1);

%% 2. 创建土体质点
fprintf('2. 创建土体质点...\n');
particles_per_cell = 1;  % 每个网格单元4个质点 (论文参数)

% 土体区域：底部10m高度
soil_region = [0, 10, 0, 10];

Particle = Particle_2D();
Particle = Particle.generate_particles_in_region(soil_region, [grid_cell_size, grid_cell_size], particles_per_cell);
fprintf('   土体质点创建完成: %d 个质点\n', Particle.particles_num);

%% 3. 设置材料参数 (Tresca土体)
fprintf('3. 设置材料参数...\n');
% 材料参数 (基于论文Table 1)
unit_weight = 0;        % 重度 [kN/m³] = 0 (忽略自重)
E = 100;                % 杨氏模量 [kPa] = 100 kPa
nu = 0.495;             % 泊松比 = 0.495 (近似不可压缩)
phi = 0;                % 内摩擦角 [°] = 0 (纯粘性土)
coh = 1;                % 粘聚力 [kPa] = 1 kPa
dia = 0;                % 剪胀角 [°] = 0

% 单位转换
E = E * 1000;           % kPa → Pa
coh = coh * 1000;       % kPa → Pa
rho = 2000;             % 密度 [kg/m³] (假设值，因为重度为0)

% 创建Mohr-Coulomb材料 (φ=0时为Tresca材料)
material = Material_Parameters.create_mohrcoulomb(E, nu, rho, phi, dia, coh);

% 设置材料参数
Particle = Particle.set_material_parameters(material);
fprintf('   材料参数设置完成\n');

% 显示材料信息
material.display_info();

%% 4. 配置投影方案 (解决体积锁定问题)
fprintf('4. 配置投影方案...\n');
projection_config.enabled = true;      % 启用投影方案解决体积锁定
projection_config.gamma_ratio = 2.0;   % 投影网格间距比

% 创建投影方案对象
projection_scheme = ProjectionScheme(projection_config);
fprintf('   投影方案已配置: enabled=%s, gamma_ratio=%.1f\n', ...
    mat2str(projection_scheme.enabled), projection_scheme.gamma_ratio);

%% 5. 创建模拟控制器
fprintf('5. 创建模拟控制器...\n');
simulation = MPM_Simulation();
simulation.dtime = 5e-5;               % 时间步长 5.0×10⁻⁵s (论文参数)
simulation.target_total_time = 2.0;    % 目标总时间 (基于0.01m/s速度贯入)
simulation.gravity = [0, 0];           % 重力加速度 (忽略自重)
simulation.boundary_type = 'fixed';    % 边界类型
simulation.solver_type = 'explicit';   % 求解器类型
simulation.mapping_type = 'apic';      % 映射策略类型
simulation.enable_CFL = true;          % 启用CFL条件
simulation.CFL_number = 0.1;           % CFL数
simulation.shape_function_type = 'gimp'; % GIMP形状函数

% 设置投影方案
simulation.projection_scheme = projection_scheme;

Grid.damping_coefficient = 0.9;        % 人工阻尼系数

fprintf('   模拟控制器创建完成\n');

%% 6. 设置边界条件
fprintf('6. 设置边界条件...\n');
Grid = Boundary_Conditions.precompute_boundary_indices(Grid, 3);

% 底部边界：固定边界 (Y方向固定)
bottom_coords = [0, 10, 0, 0];
Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'bottom', [0, 1], [0, 0], bottom_coords);

% 左侧边界：滚动边界 (X方向固定，Y方向自由)
left_coords = [0, 0, 0, 10];
Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'left', [1, 0], [0, 0], left_coords);

% 右侧边界：滚动边界 (X方向固定，Y方向自由)
right_coords = [10, 10, 0, 10];
Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'right', [1, 0], [0, 0], right_coords);

% 条形基础边界：顶部左侧0-1m范围，使用速度边界
footing_coords = [0, 1, 10, 10];
% 设置条形基础为速度边界 (模拟刚性基础以0.01m/s速度贯入)
Grid = Boundary_Conditions.set_velocity_boundary(Grid, 'top', [0, 1], [0, -0.01], footing_coords); % 0.01 m/s贯入速度

fprintf('   边界条件设置完成\n');
fprintf('     底部: 固定Y方向\n');
fprintf('     左侧: 滚动边界\n');
fprintf('     右侧: 滚动边界\n');
fprintf('     条形基础(0-1m): 速度边界 (0.01 m/s贯入)\n');

%% 7. 初始化投影网格
fprintf('7. 初始化投影网格...\n');
projection_scheme = projection_scheme.initialize_projection_grid(Grid);
simulation.projection_scheme = projection_scheme;

%% 8. 显示初始状态
fprintf('8. 显示初始状态...\n');
% 使用新的静态可视化管理器
static_visualizer = VisualizerFactory.create_visualizer('static');
[h_fig, h_ax] = static_visualizer.show_initial_state(Grid, Particle);

% 绘制条形基础位置
hold on;
footing_x = [0, 1, 1, 0, 0];
footing_y = [10, 10, 10.1, 10.1, 10];
plot(footing_x, footing_y, 'r-', 'LineWidth', 3, 'DisplayName', 'Strip Footing (0.01 m/s)');

% 显示初始应力云图
h_particles = Particle.show_value(Particle.particle_stress(:, 2), Grid.grid_limits);
Grid.show_grid();
h_boundary = Grid.show_boundary();
PlotConfig.apply_colormap(gca);
colorbar;

% 添加图例
legend_handles = [h_particles];
legend_labels = {'YY Stress'};

if ~isempty(h_boundary)
    legend_handles = [legend_handles, h_boundary];
    for i = 1:length(h_boundary)
        legend_labels{end+1} = h_boundary(i).DisplayName;
    end
end

legend(legend_handles, legend_labels, ...
    'Location', 'best', 'FontSize', PlotConfig.Font.TextSize);
title('Strip Footing Penetration - Initial State');
drawnow;

%% 9. 清理输出目录
fprintf('9. 清理输出目录...\n');
output_dir = DirectoryManager.get_case_output_dir(DirectoryManager.CASE_STRIP_FOOTING);
DirectoryManager.clean_output_dir(DirectoryManager.CASE_STRIP_FOOTING, 'keep_structure', true);
fprintf('   输出目录已清理: %s\n', output_dir);

%% 10. 运行模拟
fprintf('10. 运行模拟...\n');

% 保存模拟配置
% 创建HDF5输出管理器来保存配置
hdf5_config = struct();
hdf5_config.output_dir = output_dir;
hdf5_config.save_interval = 10;  % 设置保存间隔
hdf5_config.case_type = DirectoryManager.CASE_STRIP_FOOTING;  % 设置案例类型
hdf5_manager = HDF5OutputManager(hdf5_config);
hdf5_manager.save_simulation_config(simulation, Grid, Particle);

% 运行模拟配置
sim_config.total_time = simulation.target_total_time;
sim_config.save_interval = 10;        % 每10步保存一次结果
sim_config.progress_interval = 5;     % 每5步输出一次进度
sim_config.plot_interval = 10;        % 每10步更新一次云图
sim_config.enable_realtime_animation = true; % 启用实时动画
sim_config.h_fig = h_fig;
sim_config.h_ax = h_ax;
sim_config.output_dir = output_dir;
sim_config.enable_vtk_output = true;  % 启用VTK输出
sim_config.vtk_save_interval = 20;    % VTK保存间隔

[simulation, Grid, Particle] = simulation.solve(Grid, Particle, sim_config);

%% 11. 模拟完成
fprintf('11. 模拟完成:\n');

fprintf('\n=== 条形基础大贯入模拟完成 ===\n');
fprintf('模拟数据已保存到 %s 目录中\n', output_dir);
fprintf('总模拟时间: %.3f s\n', simulation.target_total_time);
fprintf('总时间步数: %d 步\n', simulation.current_step);
fprintf('最终贯入深度: %.3f m\n', abs(simulation.current_step * simulation.dtime * 0.01));

%% 12. 后处理分析
fprintf('12. 后处理分析...\n');

% 计算条形基础下的压力
footing_nodes = Grid.get_boundary_indices();
footing_pressure = 0;

if ~isempty(footing_nodes)
    % 计算基础下的平均压力
    for i = 1:length(footing_nodes)
        node_idx = footing_nodes(i);
        % 这里可以添加基础压力计算逻辑
    end
    fprintf('   条形基础平均压力: %.3f kPa\n', footing_pressure / 1000);
end

fprintf('\n分析完成！\n');
fprintf('输出文件:\n');
fprintf('  模拟数据: %s/mpm_simulation.h5\n', output_dir);
fprintf('  VTK文件: %s/vtk_output/\n', output_dir);

end