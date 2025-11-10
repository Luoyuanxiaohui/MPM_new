% 边坡失稳模拟案例
% 基于Test_Slope_Stability()的参数条件，让边坡在自重应力下失稳
% 绘制塑性应变云图，观察边坡失稳过程
%
% 边坡几何形状：逆时针方向（0，0），（60，0），（60，5），（40，5），（20，15），（0，15）
% 材料参数：重度20 kN/m³，杨氏模量100,000 kPa，泊松比0.3，内摩擦角20°，粘聚力10 kPa
% 无SRF，让边坡在自重应力下失稳，绘制塑性应变云图
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月10日
% ================================================================

function Test_Slope_Instability()
%% # 边坡失稳模拟测试
clear; clc;

% 设置路径
current_dir = fileparts(mfilename('fullpath'));
parent_dir = fileparts(current_dir);
addpath(parent_dir);
setup_paths();

fprintf('=== 边坡失稳模拟案例 ===\n\n');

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
material_params.gamma = 20;          % 重度 [kN/m³]
material_params.E = 100000;          % 杨氏模量 [kPa]
material_params.nu = 0.3;            % 泊松比
material_params.phi = 20;            % 内摩擦角 [°]
material_params.coh = 10;            % 粘聚力 [kPa]
material_params.dia = 0;             % 剪胀角 [°] (假设为0，完全塑性)

% 计算密度 (rho = gamma / g)
g = 9.8;             % 重力加速度 [m/s²]
rho = material_params.gamma * 1000 / g;  % 转换为kg/m³

fprintf('   材料参数:\n');
fprintf('     重度 γ = %.1f kN/m³\n', material_params.gamma);
fprintf('     杨氏模量 E = %.0f kPa\n', material_params.E);
fprintf('     泊松比 ν = %.1f\n', material_params.nu);
fprintf('     内摩擦角 φ = %.1f°\n', material_params.phi);
fprintf('     粘聚力 c = %.1f kPa\n', material_params.coh);
fprintf('     剪胀角 ψ = %.1f°\n', material_params.dia);
fprintf('     密度 ρ = %.1f kg/m³\n', rho);

% 创建Mohr-Coulomb材料
material = Material_Parameters.create_mohrcoulomb(material_params.E, material_params.nu, rho, ...
    material_params.phi, material_params.dia, material_params.coh);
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
simulation.target_total_time = 50;     % 目标总时间（足够长以观察失稳）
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
Grid = Boundary_Conditions.set_boundary(Grid, 'bottom', [1, 1], [0, 0], bottom_coords);

% 左侧滚动边界 - 设置在边坡左侧
left_coords = [slope_min_x, slope_min_x, slope_min_y, slope_max_y];
Grid = Boundary_Conditions.set_boundary(Grid, 'left', [1, 0], [0, 0], left_coords);

% 右侧滚动边界 - 设置在边坡右侧
right_coords = [slope_max_x, slope_max_x, slope_min_y, slope_max_y];
Grid = Boundary_Conditions.set_boundary(Grid, 'right', [1, 0], [0, 0], right_coords);


fprintf('   边界条件设置完成\n');

%% 7. 应用K0地应力平衡
fprintf('7. 应用K0地应力平衡...\n');
% 对于Mohr-Coulomb材料，使用Jaky公式计算K0: K0 = 1 - sin(φ)
phi_rad = material_params.phi * pi / 180;
K0 = 1 - sin(phi_rad);
fprintf('   根据Jaky公式计算K0: K0 = 1 - sin(%.1f°) = %.3f\n', material_params.phi, K0);

% 使用K0地应力平衡方法施加初始应力
Particle = Geostatic_Equilibrium.apply_K0_geostatic_stress(...
    Particle, simulation.gravity, material, 'K0', K0);

fprintf('   地应力平衡完成\n');

%% 8. 显示初始状态
fprintf('8. 显示初始状态...\n');
[h_fig, h_ax] = Visualizer.show_initial_state(Grid, Particle);
hold on;

% 绘制边坡轮廓
plot(slope_points(:,1), slope_points(:,2), 'r-', 'LineWidth', 2);
plot([slope_points(end,1), slope_points(1,1)], [slope_points(end,2), slope_points(1,2)], 'r-', 'LineWidth', 2);

% 显示初始塑性应变云图
plastic_strain_eq = sqrt(2/3 * (Particle.particle_plastic_strain(:,1).^2 + ...
                               Particle.particle_plastic_strain(:,2).^2 + ...
                               Particle.particle_plastic_strain(:,3).^2 + ...
                               Particle.particle_plastic_strain(:,4).^2));

h_particles = Particle.show_value(plastic_strain_eq, Grid.grid_limits);
Grid.show_grid();
% 显示边界条件并获取图例句柄
h_boundary = Grid.show_boundary();
PlotConfig.apply_colormap(gca);
colorbar;

% 添加图例（包含边界条件）
legend_handles = [h_particles];
legend_labels = {'Plastic Strain'};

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

%% 9. 清理输出目录
fprintf('9. 清理输出目录...\n');
output_dir = './output_slope_instability';  % 使用专门的输出目录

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

%% 10. 运行模拟
fprintf('10. 运行模拟...\n');

% 保存模拟配置
DataManager.save_simulation_config(simulation, Grid, Particle, output_dir);

% 运行模拟配置
sim_config.total_time = simulation.target_total_time;
sim_config.save_interval = 500;       % 每500步保存一次结果
sim_config.progress_interval = 100;   % 每100步输出一次进度
sim_config.plot_interval = 200;       % 每200步更新一次云图
sim_config.enable_realtime_animation = true; % 启用实时动画
sim_config.h_fig = h_fig;
sim_config.h_ax = h_ax;
sim_config.output_dir = output_dir;
sim_config.enable_vtk_output = true;  % 启用VTK输出
sim_config.vtk_save_interval = 1000;  % VTK保存间隔

% 设置塑性应变云图显示
sim_config.field_to_plot = 'plastic_strain_equivalent'; % 显示等效塑性应变

[simulation, Grid, Particle] = simulation.solve(Grid, Particle, sim_config);

%% 11. 模拟完成
fprintf('11. 模拟完成:\n');

fprintf('\n=== 边坡失稳模拟完成 ===\n');
fprintf('模拟数据已保存到 ./output_slope_instability 目录中\n');
fprintf('总模拟时间: %.3f s \n', simulation.target_total_time);
fprintf('总时间步数: %d 步\n', simulation.current_step);

%% 12. 后处理 - 绘制最终塑性应变云图
fprintf('12. 绘制最终塑性应变云图...\n');

% 加载最终时间步数据
final_step = simulation.current_step;
data = DataManager.load_timestep_data(final_step, output_dir);

if ~isempty(data)
    % 计算等效塑性应变
    plastic_strain = data.particle_plastic_strain;
    plastic_strain_eq = sqrt(2/3 * (plastic_strain(:,1).^2 + plastic_strain(:,2).^2 + ...
                                   plastic_strain(:,3).^2 + plastic_strain(:,4).^2));
    
    % 绘制最终塑性应变云图
    [h_fig_final, h_ax_final] = PlotConfig.create_figure();
    
    % 显示网格和边界条件
    Grid.show_grid();
    Grid.show_boundary();
    hold on;
    
    % 绘制边坡轮廓
    plot(slope_points(:,1), slope_points(:,2), 'r-', 'LineWidth', 2);
    plot([slope_points(end,1), slope_points(1,1)], [slope_points(end,2), slope_points(1,2)], 'r-', 'LineWidth', 2);
    
    % 创建临时Particle对象用于显示云图
    temp_particle = Particle_2D();
    temp_particle.particles_coord = data.particles_coord;
    temp_particle.particle_plastic_strain = data.particle_plastic_strain;
    
    % 显示塑性应变云图
    h_particles = temp_particle.show_value(plastic_strain_eq, Grid.grid_limits);
    PlotConfig.apply_colormap(h_ax_final);
    colorbar;
    
    
    % 保存最终云图
    saveas(gcf, sprintf('%s/final_plastic_strain_cloud.png', output_dir));
    fprintf('   最终塑性应变云图已保存: %s/final_plastic_strain_cloud.png\n', output_dir);
end

%% 13. 生成塑性应变动画
fprintf('13. 生成塑性应变动画...\n');
Visualizer.generate_animation('plastic_strain_equivalent', Grid, output_dir, 10);

fprintf('\n=== 边坡失稳模拟分析完成 ===\n');
fprintf('输出文件:\n');
fprintf('  模拟数据: ./output_slope_instability/mpm_simulation.h5\n');
fprintf('  最终塑性应变云图: ./output_slope_instability/final_plastic_strain_cloud.png\n');
fprintf('  塑性应变动画: ./output_slope_instability/after_processing/animations/animation_plastic_strain_equivalent.gif\n');

end