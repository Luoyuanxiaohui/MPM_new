% 边坡稳定性分析案例验证
% 基于Griffiths和Lane的边坡稳定性问题
% 实现强度折减法（SRF）计算安全系数
% 与LEM方法进行对比验证
%
% 边坡几何形状：逆时针方向（0，0），（60，0），（60，5），（40，5），（20，15），（0，15）
% 材料参数：重度20 kN/m³，杨氏模量100,000 kPa，泊松比0.3，内摩擦角20°，粘聚力10 kPa
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月10日
% ================================================================

function Test_Slope_Stability()
%% # 边坡稳定性分析测试
clear; clc;

% 设置路径
current_dir = fileparts(mfilename('fullpath'));
parent_dir = fileparts(current_dir);
addpath(parent_dir);
setup_paths();

% 设置分析选项
run_srf_analysis = true;    % 运行强度折减法分析
run_lem_comparison = true;  % 运行LEM对比分析
show_plots = true;          % 显示图形
run_single_simulation = false; % 运行单次MPM模拟

fprintf('=== 边坡稳定性分析案例验证 ===\n\n');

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

% 创建Mohr-Coulomb材料（用于显示）
material = Material_Parameters.create_mohrcoulomb(material_params.E, material_params.nu, rho, ...
    material_params.phi, material_params.dia, material_params.coh);
material.display_info();

%% 3. 强度折减法分析
if run_srf_analysis
    fprintf('\n3. 运行强度折减法分析...\n');
    
    % 运行SRF分析
    [FOS, srf_results] = SlopeAnalysis.SRF_Analysis.strength_reduction_analysis(...
        slope_points, material_params, ...
        'SRF_range', [1.0, 2.0], ...  % 缩小范围以加快计算
        'SRF_steps', 10, ...          % 减少步数以加快计算
        'grid_size', [1.0, 1.0], ...
        'particles_per_cell', 4, ...   % 减少质点数：从36减少到4
        'output_dir', DirectoryManager.get_case_output_dir(DirectoryManager.CASE_SRF));
    
    % 存储MPM结果
    mpm_results.FOS = FOS;
    mpm_results.results = srf_results;
    
    % 绘制SRF分析结果
    if show_plots
        SlopeAnalysis.SRF_Analysis.plot_srf_results(srf_results, FOS);
    end
else
    fprintf('\n3. 跳过强度折减法分析\n');
    mpm_results = [];
end

%% 4. LEM对比分析
if run_lem_comparison && run_srf_analysis
    fprintf('\n4. 运行LEM对比分析...\n');
    
    % 获取LEM参考结果
    lem_results = SlopeAnalysis.LEM_Comparison.get_lem_reference_results();
    
    % 对比MPM与LEM结果
    comparison_results = SlopeAnalysis.LEM_Comparison.compare_mpm_lem(mpm_results, lem_results);
    
    % 绘制对比图
    if show_plots
        SlopeAnalysis.LEM_Comparison.plot_comparison(mpm_results, lem_results, comparison_results);
    end
    
    % 生成验证报告
    SlopeAnalysis.LEM_Comparison.generate_validation_report(mpm_results, lem_results, comparison_results, './output_srf');
    
elseif run_lem_comparison && ~run_srf_analysis
    fprintf('\n4. 无法进行LEM对比分析：需要先运行SRF分析\n');
else
    fprintf('\n4. 跳过LEM对比分析\n');
end

%% 5. 单次MPM模拟（可选）
fprintf('\n5. 运行单次MPM模拟...\n');
run_single_simulation = false;  % 设置为true运行完整模拟

if run_single_simulation
    fprintf('   运行完整MPM模拟...\n');
    
    % 创建网格
    grid_size = [1.0, 1.0];
    grid_limits = [-5, 65, -5, 20];
    Grid = Grid_2D(grid_size, grid_limits);
    
    % 生成边坡质点
    particles_per_cell = 4;  % 减少质点数：从36减少到4
    Particle = Particle_2D();
    Particle = Particle.generate_particles_in_polygon(slope_points, grid_size, particles_per_cell);
    
    % 设置材料参数
    Particle = Particle.set_material_parameters(material);
    
    % 创建模拟控制器
    simulation = MPM_Simulation();
    simulation.dtime = 1e-4;
    simulation.target_total_time = 10;
    simulation.gravity = [0, -g];
    simulation.boundary_type = 'fixed';
    simulation.solver_type = 'explicit';
    simulation.mapping_type = 'apic';
    simulation.enable_CFL = true;
    simulation.CFL_number = 0.1;
    simulation.shape_function_type = 'gimp';
    
    Grid.damping_coefficient = 0.9;
    
    % 设置边界条件
    Grid = Boundary_Conditions.precompute_boundary_indices(Grid, 3);
    
    % 计算质点范围
    min_x = min(Particle.particles_coord(:,1));
    max_x = max(Particle.particles_coord(:,1));
    min_y = min(Particle.particles_coord(:,2));
    max_y = max(Particle.particles_coord(:,2));
    
    fprintf('   质点范围: x=[%.1f, %.1f], y=[%.1f, %.1f]\n', min_x, max_x, min_y, max_y);
    
    % 底部固定边界 - 设置在质点底部
    bottom_coords = [min_x, max_x, min_y, min_y];
    Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'bottom', [1, 1], [0, 0], bottom_coords);
    
    % 左侧滚动边界 - 设置在质点左侧
    left_coords = [min_x, min_x, min_y, max_y];
    Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'left', [1, 0], [0, 0], left_coords);
    
    % 右侧滚动边界 - 设置在质点右侧
    right_coords = [max_x, max_x, min_y, max_y];
    Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'right', [1, 0], [0, 0], right_coords);
    
    % 应用K0地应力平衡
    K0 = 1 - sind(material_params.phi);
    Particle = Geostatic_Equilibrium.apply_K0_geostatic_stress(...
        Particle, simulation.gravity, material, 'K0', K0);
    
    % 显示初始状态
    % 使用新的静态可视化管理器
    static_visualizer = VisualizerFactory.create_visualizer('static');
    [h_fig, h_ax] = static_visualizer.show_initial_state(Grid, Particle);
    hold on;
    plot(slope_points(:,1), slope_points(:,2), 'r-', 'LineWidth', 2);
    plot([slope_points(end,1), slope_points(1,1)], [slope_points(end,2), slope_points(1,2)], 'r-', 'LineWidth', 2);
    h_particles = Particle.show_value(Particle.particle_stress(:, 2), Grid.grid_limits);
    Grid.show_grid();
    % 显示边界条件并获取图例句柄
    h_boundary = Grid.show_boundary();
    PlotConfig.apply_colormap(gca);
    colorbar;

    % 添加图例（包含边界条件）
    legend_handles = [h_particles];
    legend_labels = {'Vertical Stress'};

    % 添加边界条件图例
    if ~isempty(h_boundary)
        legend_handles = [legend_handles, h_boundary];
        for i = 1:length(h_boundary)
            legend_labels{end+1} = h_boundary(i).DisplayName;
        end
    end

    legend(legend_handles, legend_labels, ...
        'Location', 'best', 'FontSize', PlotConfig.Font.TextSize);
    title('边坡初始状态 - 垂直应力分布');
    drawnow;
    
    % 清理输出目录
    output_dir = DirectoryManager.get_case_output_dir(DirectoryManager.CASE_SLOPE);
    DirectoryManager.clean_output_dir(DirectoryManager.CASE_SLOPE, 'keep_structure', true);
    
    % 运行模拟
    sim_config.total_time = simulation.target_total_time;
    sim_config.save_interval = 500;
    sim_config.progress_interval = 100;
    sim_config.plot_interval = 200;
    sim_config.enable_realtime_animation = true;
    sim_config.h_fig = h_fig;
    sim_config.h_ax = h_ax;
    sim_config.output_dir = output_dir;
    sim_config.enable_vtk_output = true;
    sim_config.vtk_save_interval = 1000;
    
    [simulation, Grid, Particle] = simulation.solve(Grid, Particle, sim_config);
    
    fprintf('   单次MPM模拟完成\n');
else
    fprintf('   跳过单次MPM模拟 (run_single_simulation = false)\n');
end

%% 6. 分析完成
fprintf('\n=== 边坡稳定性分析完成 ===\n');

if run_srf_analysis && run_lem_comparison
    fprintf('分析结果:\n');
    fprintf('  MPM安全系数: %.3f\n', mpm_results.FOS);
    fprintf('  LEM安全系数: %.3f\n', lem_results.FOS);
    fprintf('  相对误差: %.2f%%\n', comparison_results.relative_error);
    fprintf('  验证状态: %s\n', comparison_results.agreement_level);
end

fprintf('\n输出文件:\n');
if run_srf_analysis
    fprintf('  SRF分析结果: ./output_srf/srf_analysis_results.mat\n');
end
if run_lem_comparison && run_srf_analysis
    fprintf('  验证报告: ./output_srf/validation_report.txt\n');
end
if run_single_simulation
    fprintf('  单次模拟结果: ./output_slope/\n');
end

fprintf('\n使用说明:\n');
fprintf('  要运行完整分析: Test_Slope_Stability()\n');
fprintf('  要修改分析选项，请编辑Test_Slope_Stability.m文件中的设置:\n');
fprintf('    run_srf_analysis = true/false  (强度折减法分析)\n');
fprintf('    run_lem_comparison = true/false (LEM对比分析)\n');
fprintf('    show_plots = true/false        (显示图形)\n');
fprintf('    run_single_simulation = true/false (单次MPM模拟)\n');

end