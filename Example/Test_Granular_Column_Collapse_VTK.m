% 颗粒柱坍塌测试脚本 - VTK输出版本
% 实现颗粒柱坍塌的MPM模拟测试
% 直接输出VTK文件用于ParaView可视化，使用单时间步简单结构
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月
% ================================================================

function Test_Granular_Column_Collapse_VTK()
%% # 测试颗粒柱坍塌 - VTK输出版本
clear; clc;

% 设置路径
setup_paths();

% 静默清理输出目录
DirectoryManager.clean_output_dir(DirectoryManager.CASE_GRANULAR, 'keep_structure', true, 'recursive', true);

fprintf('=== 使用Mohr-Coulomb本构模型测试颗粒柱坍塌 - VTK输出版本 ===\n\n');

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
material = Material_Parameters.create_mohrcoulomb(E, nu, rho, phi, dia, coh);

% 设置材料参数
Particle = Particle.set_material_parameters(material);
fprintf('   材料参数设置完成\n');

% 显示材料信息
material.display_info();

%% 4. 创建模拟控制器 (基于论文参数)
fprintf('4. 创建模拟控制器...\n');
simulation = MPM_Simulation();
simulation.dtime = 0.00025;               % 时间步长
simulation.target_total_time = 2;     % 目标总时间
simulation.gravity = [0, -10];           % 重力加速度
simulation.boundary_type = 'fixed';       % 边界类型（固定边界）
simulation.solver_type = 'explicit';      % 求解器类型
Grid.damping_coefficient = 0.9;           % 人工阻尼系数
simulation.mapping_type = 'apic';         % 映射策略类型
simulation.enable_CFL = true;            % 启用CFL条件
simulation.CFL_number = 0.3;              % CFL数
simulation.cfl_output_interval = 0;       % CFL信息输出间隔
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

%% 6. 输出初始数据到JSON格式
fprintf('6. 输出初始数据到JSON格式...\n');
% 使用DirectoryManager获取JSON输出目录
json_dir = DirectoryManager.get_json_output_dir(DirectoryManager.CASE_GRANULAR);

% 准备初始数据
initial_data = struct();
initial_data.Points = Particle.particles_coord;  % 质点坐标
initial_data.Ve = zeros(size(Particle.particles_coord));  % 初始速度为零
initial_data.Stress = Particle.particle_stress;  % 初始应力

% 网格信息
initial_data.xy0 = [grid_limits(1), grid_limits(3)];  % 网格起始点
initial_data.dxy = grid_size;                         % 网格单元尺寸
initial_data.grid_num_col = Grid.gridnum_x + 1;       % 网格列数
initial_data.grid_num_row = Grid.gridnum_y + 1;       % 网格行数

% 颗粒柱区域信息
initial_data.column_region = particle_region;

% 保存初始JSON文件
initial_json_file = fullfile(json_dir, 'Result_0.json');
json_str = jsonencode(initial_data);
fid = fopen(initial_json_file, 'w');
fprintf(fid, '%s', json_str);
fclose(fid);
fprintf('   初始数据已保存到: %s\n', initial_json_file);

%% 7. 输出网格和边界轮廓线
fprintf('7. 输出网格和边界轮廓线...\n');

% 获取VTK输出目录
vtk_dir = DirectoryManager.get_vtk_output_dir(DirectoryManager.CASE_GRANULAR);

% 输出网格VTK文件（静默生成）
grid_vtk_file = fullfile(vtk_dir, 'background_grid.vtk');
% 创建VTK输出管理器来保存结构化网格
vtk_config = struct();
vtk_config.output_dir = vtk_dir;
vtk_config.save_interval = 100;  % 设置保存间隔
vtk_config.case_type = DirectoryManager.CASE_GRANULAR;  % 设置案例类型
vtk_manager = VTKOutputManager(vtk_config);
vtk_manager.write_structured_grid_vtk(Grid, grid_vtk_file);

% 输出边界轮廓线VTK文件（使用网格边界框，静默生成）
boundary_vtk_file = fullfile(vtk_dir, 'grid_boundary_box.vtk');
% 创建VTK输出管理器来保存边界框
vtk_manager.write_grid_boundary_box_vtk(Grid, boundary_vtk_file);

% 输出颗粒柱初始区域VTK文件
column_vtk_file = fullfile(vtk_dir, 'initial_column_region.vtk');
x_min = particle_region(1);
x_max = particle_region(2);
y_min = particle_region(3);
y_max = particle_region(4);
column_points = [x_min, y_min; x_max, y_min; x_max, y_max; x_min, y_max; x_min, y_min];
vtk_manager.write_polyline_vtk(column_points, column_vtk_file);

%% 8. 运行模拟并输出VTK文件
fprintf('8. 运行模拟并输出VTK文件...\n');

% 配置模拟参数
sim_config.total_time = simulation.target_total_time;
sim_config.enable_hdf5_output = false; % 禁用HDF5保存（VTK输出为主）
sim_config.hdf5_save_interval = 0;     % HDF5保存间隔
sim_config.progress_interval = 50;     % 每50步输出一次进度
sim_config.plot_interval = 20;         % 每20步更新一次云图
sim_config.cfl_output_interval = 0;    % 禁用CFL信息输出
sim_config.enable_realtime_animation = false; % 禁用实时动画（VTK输出）
sim_config.enable_vtk_output = true;   % 启用VTK输出
sim_config.vtk_save_interval = 100;    % 每100步输出一次VTK文件
sim_config.vtk_output_format = 'xml';  % 使用XML格式VTK输出（与.pvd文件兼容）
sim_config.output_dir = vtk_dir;       % 设置输出目录为VTK目录

% 使用MPM_Simulation的solve方法运行模拟
[simulation, Grid, Particle] = simulation.solve(Grid, Particle, sim_config);

%% 9. 模拟完成
fprintf('9. 模拟完成:\n');

fprintf('\n=== 颗粒柱坍塌模拟完成 ===\n');
fprintf('VTK文件已保存到: %s\n', vtk_dir);
fprintf('总模拟时间: %.3f s \n', simulation.target_total_time);
fprintf('总时间步数: %d 步\n', simulation.current_step);

end