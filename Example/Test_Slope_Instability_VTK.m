% 边坡失稳模拟案例 - VTK输出版本
% 基于Test_Slope_Stability()的参数条件，让边坡在自重应力下失稳
% 直接输出VTK文件用于ParaView可视化，使用单时间步简单结构
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月
% ================================================================

function Test_Slope_Instability_VTK()
%% # 边坡失稳模拟测试 - VTK输出版本
clear; clc;

% 设置路径
current_dir = fileparts(mfilename('fullpath'));
parent_dir = fileparts(current_dir);
addpath(parent_dir);
setup_paths();

% 静默清理输出目录
DirectoryManager.clean_output_dir(DirectoryManager.CASE_SLOPE_INSTABILITY, 'keep_structure', true, 'recursive', true);

fprintf('=== 边坡失稳模拟案例 - VTK输出版本 ===\n\n');

%% 1. 边坡几何参数
fprintf('1. 设置边坡几何参数...\n');
% 边坡几何形状（逆时针方向）
slope_points = [0, 0;    % 左下角
                60, 0;   % 右下角
                60, 5;   % 右下平台
                40, 5;   % 坡脚
                20, 15;  % 坡顶
                0, 15];  % 左上角

% 边坡高度
H = 10;  % 边坡高度10m
fprintf('   边坡高度 H = %.1f m\n', H);
fprintf('   边坡几何形状: 6个控制点\n');

%% 2. 材料参数
fprintf('2. 设置材料参数...\n');
% 基本材料参数
unit_weight = 20;          % 重度 [kN/m³]
E = 100000;                % 杨氏模量 [kPa] 
nu = 0.3;                  % 泊松比
phi = 20;                  % 内摩擦角 [°]
coh = 10;                  % 粘聚力 [kPa]
dia = 0;                   % 剪胀角 [°] (假设为0，完全塑性)

% 单位转换和计算
E = E * 1000;              % kPa → Pa
coh = coh * 1000;          % kPa → Pa
g = 10;                   % 重力加速度 [m/s²]
rho = unit_weight * 1000 / g;  % 单位重量 → 密度 [kg/m³]

fprintf('   材料参数:\n');
fprintf('     重度 γ = %.1f kN/m³\n', unit_weight);
fprintf('     杨氏模量 E = %.0f kPa (转换后: %.0f Pa)\n', E/1000, E);
fprintf('     泊松比 ν = %.1f\n', nu);
fprintf('     内摩擦角 φ = %.1f°\n', phi);
fprintf('     粘聚力 c = %.1f kPa (转换后: %.0f Pa)\n', coh/1000, coh);
fprintf('     剪胀角 ψ = %.1f°\n', dia);
fprintf('     密度 ρ = %.1f kg/m³\n', rho);

% 创建Mohr-Coulomb材料
material = Material_Parameters.create_mohrcoulomb(E, nu, rho, phi, dia, coh);
material.display_info();

%% 3. 创建网格
fprintf('3. 创建网格...\n');
grid_size = [1.0, 1.0];  % 网格尺寸1m x 1m
grid_limits = [-5, 65, -5, 20];  % 网格范围，包含边坡和边界
Grid = Grid_2D(grid_size, grid_limits);
fprintf('   网格创建完成: %d x %d 网格节点\n', Grid.gridnum_x+1, Grid.gridnum_y+1);

%% 4. 生成边坡质点
fprintf('4. 生成边坡质点...\n');
particles_per_cell = 4;  % 每单元4个质点
Particle = Particle_2D();
Particle = Particle.generate_particles_in_polygon(slope_points, grid_size, particles_per_cell);

% 设置材料参数
Particle = Particle.set_material_parameters(material);
fprintf('   质点创建完成: %d 个质点\n', Particle.particles_num);

%% 5. 创建模拟控制器
fprintf('5. 创建模拟控制器...\n');
simulation = MPM_Simulation();
simulation.dtime = 1e-4;               % 时间步长
simulation.target_total_time = 20;     % 目标总时间（足够长以观察失稳）
simulation.gravity = [0, -g];          % 重力加速度
simulation.boundary_type = 'fixed';    % 边界类型（固定边界）
simulation.solver_type = 'explicit';   % 求解器类型
simulation.mapping_type = 'apic';      % 映射策略类型
simulation.enable_CFL = true;          % 启用CFL条件
simulation.CFL_number = 0.1;           % CFL数
simulation.shape_function_type = 'gimp'; % GIMP形状函数

Grid.damping_coefficient = 0.9;        % 人工阻尼系数

fprintf('   模拟控制器创建完成\n');

%% 6. 设置边界条件
fprintf('6. 设置边界条件...\n');
Grid = Boundary_Conditions.precompute_boundary_indices(Grid, 3);

% 计算质点范围
min_x = min(Particle.particles_coord(:,1));
max_x = max(Particle.particles_coord(:,1));
min_y = min(Particle.particles_coord(:,2));
max_y = max(Particle.particles_coord(:,2));

fprintf('   质点范围: x=[%.1f, %.1f], y=[%.1f, %.1f]\n', min_x, max_x, min_y, max_y);

% 使用边坡范围设置边界条件，确保覆盖整个边坡区域
slope_min_x = min(slope_points(:,1));
slope_max_x = max(slope_points(:,1));
slope_min_y = min(slope_points(:,2));
slope_max_y = max(slope_points(:,2));

% 底部固定边界 - 设置在边坡底部
bottom_coords = [slope_min_x, slope_max_x, slope_min_y, slope_min_y];
Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'bottom', [1, 1], [0, 0], bottom_coords);

% 左侧滚动边界 - 设置在边坡左侧
left_coords = [slope_min_x, slope_min_x, slope_min_y, slope_max_y];
Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'left', [1, 0], [0, 0], left_coords);

% 右侧滚动边界 - 设置在边坡右侧
right_coords = [slope_max_x, slope_max_x, slope_min_y, slope_max_y];
Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'right', [1, 0], [0, 0], right_coords);

fprintf('   边界条件设置完成\n');

%% 7. 应用K0地应力平衡
fprintf('7. 应用K0地应力平衡...\n');
% 对于Mohr-Coulomb材料，使用Jaky公式计算K0: K0 = 1 - sin(φ)
phi_rad = phi * pi / 180;
K0 = 1 - sin(phi_rad);
fprintf('   根据Jaky公式计算K0: K0 = 1 - sin(%.1f°) = %.3f\n', phi, K0);

% 使用K0地应力平衡方法施加初始应力
Particle = Geostatic_Equilibrium.apply_K0_geostatic_stress(...
    Particle, simulation.gravity, material, 'K0', K0);

fprintf('   地应力平衡完成\n');

%% 8. 输出初始数据到JSON格式
fprintf('8. 输出初始数据到JSON格式...\n');
% 使用DirectoryManager获取JSON输出目录
json_dir = DirectoryManager.get_json_output_dir(DirectoryManager.CASE_SLOPE_INSTABILITY);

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

% 边坡轮廓信息
initial_data.slope_points = slope_points;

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
vtk_dir = DirectoryManager.get_vtk_output_dir(DirectoryManager.CASE_SLOPE_INSTABILITY);

% 输出网格VTK文件（静默生成）
grid_vtk_file = fullfile(vtk_dir, 'background_grid.vtk');
% 创建VTK输出管理器来保存结构化网格
vtk_config = struct();
vtk_config.output_dir = vtk_dir;
vtk_config.save_interval = 500;  % 设置保存间隔
vtk_config.case_type = DirectoryManager.CASE_SLOPE_INSTABILITY;  % 设置案例类型
vtk_manager = VTKOutputManager(vtk_config);
vtk_manager.write_structured_grid_vtk(Grid, grid_vtk_file);

% 输出边界轮廓线VTK文件（使用网格边界框，静默生成）
boundary_vtk_file = fullfile(vtk_dir, 'grid_boundary_box.vtk');
% 创建VTK输出管理器来保存边界框
vtk_manager.write_grid_boundary_box_vtk(Grid, boundary_vtk_file);

% 输出边坡轮廓线VTK文件
slope_vtk_file = fullfile(vtk_dir, 'slope_boundary.vtk');
vtk_manager.write_polyline_vtk(slope_points, slope_vtk_file);

%% 10. 运行模拟并输出VTK文件
fprintf('10. 运行模拟并输出VTK文件...\n');

% 配置模拟参数
sim_config.total_time = simulation.target_total_time;
sim_config.enable_hdf5_output = false; % 禁用HDF5保存（VTK输出为主）
sim_config.hdf5_save_interval = 0;     % HDF5保存间隔
sim_config.progress_interval = 100;    % 每100步输出一次进度
sim_config.plot_interval = 200;        % 每200步更新一次云图
sim_config.cfl_output_interval = 200;  % 每200步输出一次CFL信息
sim_config.enable_realtime_animation = false; % 禁用实时动画（VTK输出）
sim_config.enable_vtk_output = true;   % 启用VTK输出
sim_config.vtk_save_interval = 500;    % 每500步输出一次VTK文件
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

fprintf('\n=== 边坡失稳模拟完成 ===\n');
fprintf('VTK文件已保存到: %s\n', vtk_dir);
fprintf('总模拟时间: %.3f s \n', simulation.target_total_time);
fprintf('总时间步数: %d 步\n', simulation.current_step);

end