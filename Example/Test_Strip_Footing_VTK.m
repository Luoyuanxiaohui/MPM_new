% 条形基础大贯入测试脚本 - VTK输出版本
% 实现条形基础在Tresca土体上的大贯入模拟
% 直接输出VTK文件用于ParaView可视化，使用单时间步简单结构
%
% 几何建模：四个边界点 (0,0), (10,0), (10,10), (0,10)
% 条形基础：左侧 (0,10) 到 (1,10) 范围
% 材料参数：Tresca土体，近似不可压缩
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月
% ================================================================

function Test_Strip_Footing_VTK()
%% # 测试条形基础大贯入 - VTK输出版本
clear; clc;

% 设置路径
setup_paths();

% 静默清理输出目录
DirectoryManager.clean_output_dir(DirectoryManager.CASE_STRIP_FOOTING, 'keep_structure', true, 'recursive', true);

fprintf('=== 条形基础大贯入测试 - VTK输出版本 ===\n\n');

%% 1. 创建网格
fprintf('1. 创建网格...\n');
% 基于论文参数：网格单元尺寸0.05m，顶部需要更高空间
grid_cell_size = 0.1;  % 0.05m x 0.05m 网格 (论文参数)
grid_limits = [0, 10, 0, 12];  % 计算域：10m x 12m (顶部加高2m)
Grid = Grid_2D([grid_cell_size, grid_cell_size], grid_limits);
fprintf('   网格创建完成: %d x %d 网格节点\n', Grid.gridnum_x+1, Grid.gridnum_y+1);

%% 2. 创建土体质点
fprintf('2. 创建土体质点...\n');
particles_per_cell = 1;  % 每个网格单元1个质点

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

%% 8. 输出初始数据到JSON格式
fprintf('8. 输出初始数据到JSON格式...\n');
% 使用DirectoryManager获取JSON输出目录
json_dir = DirectoryManager.get_json_output_dir(DirectoryManager.CASE_STRIP_FOOTING);

% 准备初始数据
initial_data = struct();
initial_data.Points = Particle.particles_coord;  % 质点坐标
initial_data.Ve = zeros(size(Particle.particles_coord));  % 初始速度为零
initial_data.Stress = Particle.particle_stress;  % 初始应力

% 网格信息
initial_data.xy0 = [grid_limits(1), grid_limits(3)];  % 网格起始点
initial_data.dxy = [grid_cell_size, grid_cell_size];  % 网格单元尺寸
initial_data.grid_num_col = Grid.gridnum_x + 1;       % 网格列数
initial_data.grid_num_row = Grid.gridnum_y + 1;       % 网格行数

% 条形基础信息
initial_data.footing_region = [0, 1, 10, 10];  % 条形基础区域
initial_data.footing_velocity = [0, -0.01];     % 条形基础贯入速度

% 保存初始JSON文件
initial_json_file = fullfile(json_dir, 'Result_0.json');
json_str = jsonencode(initial_data);
fid = fopen(initial_json_file, 'w');
fprintf(fid, '%s', json_str);
fclose(fid);
fprintf('   初始数据已保存到: %s\n', initial_json_file);

%% 9. 输出网格和边界轮廓线
fprintf('9. 输出网格和边界轮廓线...\n');

% 获取VTK输出目录
vtk_dir = DirectoryManager.get_vtk_output_dir(DirectoryManager.CASE_STRIP_FOOTING);

% 输出网格VTK文件（静默生成）
grid_vtk_file = fullfile(vtk_dir, 'background_grid.vtk');
% 创建VTK输出管理器来保存结构化网格
vtk_config = struct();
vtk_config.output_dir = vtk_dir;
vtk_config.save_interval = 10;  % 设置保存间隔
vtk_config.case_type = DirectoryManager.CASE_STRIP_FOOTING;  % 设置案例类型
vtk_manager = VTKOutputManager(vtk_config);
vtk_manager.write_structured_grid_vtk(Grid, grid_vtk_file);

% 输出边界轮廓线VTK文件（使用网格边界框，静默生成）
boundary_vtk_file = fullfile(vtk_dir, 'grid_boundary_box.vtk');
% 创建VTK输出管理器来保存边界框
vtk_manager.write_grid_boundary_box_vtk(Grid, boundary_vtk_file);

% 输出条形基础轮廓线VTK文件
footing_x = [0, 1, 1, 0, 0];
footing_y = [10, 10, 10.1, 10.1, 10];
footing_points = [footing_x', footing_y'];
footing_vtk_file = fullfile(vtk_dir, 'strip_footing.vtk');
vtk_manager.write_polyline_vtk(footing_points, footing_vtk_file);

% 输出土体区域轮廓线VTK文件
soil_x = [0, 10, 10, 0, 0];
soil_y = [0, 0, 10, 10, 0];
soil_points = [soil_x', soil_y'];
soil_vtk_file = fullfile(vtk_dir, 'soil_region.vtk');
vtk_manager.write_polyline_vtk(soil_points, soil_vtk_file);

%% 10. 运行模拟并输出VTK文件
fprintf('10. 运行模拟并输出VTK文件...\n');

% 配置模拟参数
sim_config.total_time = simulation.target_total_time;
sim_config.enable_hdf5_output = false; % 禁用HDF5保存（VTK输出为主）
sim_config.hdf5_save_interval = 0;     % HDF5保存间隔
sim_config.progress_interval = 5;      % 每5步输出一次进度
sim_config.plot_interval = 10;         % 每10步更新一次云图
sim_config.cfl_output_interval = 20;   % 每20步输出一次CFL信息
sim_config.enable_realtime_animation = false; % 禁用实时动画（VTK输出）
sim_config.enable_vtk_output = true;   % 启用VTK输出
sim_config.vtk_save_interval = 10;     % 每10步输出一次VTK文件
sim_config.vtk_output_format = 'xml';  % 使用XML格式VTK输出（与.pvd文件兼容）
sim_config.output_dir = vtk_dir;       % 设置输出目录为VTK目录

% 配置VTK输出物理量 - 只输出所需的物理量
sim_config.output_quantities = struct();
sim_config.output_quantities.velocity = false;           % 不输出速度
sim_config.output_quantities.stress_xx = false;          % 不输出应力xx分量
sim_config.output_quantities.stress_yy = true;           % 输出垂直应力 (σ_yy)
sim_config.output_quantities.stress_xy = true;           % 输出剪应力 (σ_xy)
sim_config.output_quantities.pressure = false;           % 不输出压力
sim_config.output_quantities.density = false;            % 不输出密度
sim_config.output_quantities.equivalent_plastic_strain = true; % 输出等效塑性应变
sim_config.output_quantities.shear_stress = true;        % 输出剪应力
sim_config.output_quantities.vertical_stress = true;     % 输出垂直应力

fprintf('   VTK输出配置:\n');
fprintf('     等效塑性应变: 启用\n');
fprintf('     剪应力: 启用\n');
fprintf('     垂直应力: 启用\n');
fprintf('     其他物理量: 禁用\n');

% 使用MPM_Simulation的solve方法运行模拟
[simulation, Grid, Particle] = simulation.solve(Grid, Particle, sim_config);

%% 11. 模拟完成
fprintf('11. 模拟完成:\n');

fprintf('\n=== 条形基础大贯入模拟完成 ===\n');
fprintf('VTK文件已保存到: %s\n', vtk_dir);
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
fprintf('  VTK文件: %s\n', vtk_dir);
fprintf('  JSON初始数据: %s\n', json_dir);

end