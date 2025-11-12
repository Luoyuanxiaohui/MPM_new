% 梁模型测试脚本 - VTK输出版本
% 实现MPM梁模型的完整测试流程，直接输出VTK文件用于ParaView可视化
% 按照参考代码格式重写，使用单时间步简单结构
% 输出JSON格式的初始数据
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月
% ================================================================

function Test_Beam_VTK()
%% # 测试梁模型 - VTK输出版本
clear; clc;

% 设置路径 - setup_paths在上一级文件夹中
current_dir = fileparts(mfilename('fullpath'));
parent_dir = fileparts(current_dir);
addpath(parent_dir);
setup_paths();

% 静默清理输出目录
DirectoryManager.clean_output_dir(DirectoryManager.CASE_BEAM, 'keep_structure', true, 'recursive', true);

fprintf('=== 使用新的MPM类结构测试梁模型 - VTK输出版本 ===\n\n');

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
fprintf('5. 创建模拟控制器...\n');
simulation = MPM_Simulation();
simulation.dtime = 4e-4;                  % 时间步长
simulation.target_total_time = 20;        % 目标总时间
simulation.gravity = [0, -9.8];           % 重力加速度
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
fprintf('6. 设置边界条件...\n');
% 预计算边界节点索引
Grid = Boundary_Conditions.precompute_boundary_indices(Grid, 3);  % 边界厚度3个网格单元

% 设置左边界条件：固定左边界中间部分（x和y方向都固定为0）
boundary_coords = [0, 0, particle_region(3), particle_region(4)];  % [xmin, xmax, ymin, ymax]
Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'left', [1, 1], [0, 0], boundary_coords);
fprintf('   边界条件设置完成\n');

%% 6. 输出初始数据到JSON格式
fprintf('7. 输出初始数据到JSON格式...\n');
% 使用DirectoryManager获取JSON输出目录
json_dir = DirectoryManager.get_json_output_dir(DirectoryManager.CASE_BEAM);

% 准备初始数据
initial_data = struct();
initial_data.Points = Particle.particles_coord;  % 质点坐标
initial_data.Ve = zeros(size(Particle.particles_coord));  % 初始速度为零
initial_data.Stress = zeros(Particle.particles_num, 3);   % 初始应力为零

% 网格信息
initial_data.xy0 = [grid_limits(1), grid_limits(3)];  % 网格起始点
initial_data.dxy = grid_size;                         % 网格单元尺寸
initial_data.grid_num_col = Grid.gridnum_x + 1;       % 网格列数
initial_data.grid_num_row = Grid.gridnum_y + 1;       % 网格行数

% 保存初始JSON文件
initial_json_file = fullfile(json_dir, 'Result_0.json');
json_str = jsonencode(initial_data);
fid = fopen(initial_json_file, 'w');
fprintf(fid, '%s', json_str);
fclose(fid);
fprintf('   初始数据已保存到: %s\n', initial_json_file);

%% 7. 输出网格和边界轮廓线
fprintf('8. 输出网格和边界轮廓线...\n');

% 获取VTK输出目录
vtk_dir = DirectoryManager.get_vtk_output_dir(DirectoryManager.CASE_BEAM);

% 输出网格VTK文件（静默生成）
grid_vtk_file = fullfile(vtk_dir, 'background_grid.vtk');
% 创建VTK输出管理器来保存结构化网格
vtk_config = struct();
vtk_config.output_dir = vtk_dir;
vtk_config.save_interval = 200;  % 设置保存间隔
vtk_config.case_type = DirectoryManager.CASE_BEAM;  % 设置案例类型
vtk_manager = VTKOutputManager(vtk_config);
vtk_manager.write_structured_grid_vtk(Grid, grid_vtk_file);

% 输出边界轮廓线VTK文件（使用网格边界框，静默生成）
boundary_vtk_file = fullfile(vtk_dir, 'grid_boundary_box.vtk');
% 创建VTK输出管理器来保存边界框
vtk_manager.write_grid_boundary_box_vtk(Grid, boundary_vtk_file);

%% 8. 运行模拟并输出VTK文件
fprintf('9. 运行模拟并输出VTK文件...\n');

% 配置模拟参数
sim_config.total_time = simulation.target_total_time;
sim_config.enable_hdf5_output = false; % 禁用HDF5保存（VTK输出为主）
sim_config.hdf5_save_interval = 0;     % HDF5保存间隔
sim_config.progress_interval = 100;    % 每100步输出一次进度
sim_config.plot_interval = 100;        % 每100步更新一次云图
sim_config.cfl_output_interval = 200;  % 每200步输出一次CFL信息
sim_config.enable_realtime_animation = false; % 禁用实时动画（VTK输出）
sim_config.enable_vtk_output = true;   % 启用VTK输出
sim_config.vtk_save_interval = 200;    % 每200步输出一次VTK文件
sim_config.vtk_output_format = 'xml';  % 使用XML格式VTK输出（与.pvd文件兼容）
sim_config.output_dir = vtk_dir;       % 设置输出目录为VTK目录

% 使用MPM_Simulation的solve方法运行模拟
[simulation, Grid, Particle] = simulation.solve(Grid, Particle, sim_config);

%% 9. 模拟完成
fprintf('10. 模拟完成:\n');

fprintf('\n=== 梁模型模拟完成 ===\n');

end