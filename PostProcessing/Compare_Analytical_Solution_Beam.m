% 解析解与MPM结果对比脚本
% 实现MPM梁模型结果与理论解析解的对比分析
% 包括中性轴变形对比、误差分析和专业可视化
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================

function Compare_Analytical_Solution_Beam(input_dir)
%% # 对比解析解与MPM结果
clear; clc;

fprintf('=== 对比解析解与MPM结果 ===\n\n');

%% 1. 设置路径
fprintf('1. 设置路径...\n');
setup_paths();

%% 2. 检查输出目录
if nargin < 1
    % 如果没有指定输入目录，使用根目录的output文件夹
    input_dir = './output';
    if ~exist(input_dir, 'dir')
        error('输出目录不存在，请先运行模拟。目录: %s', input_dir);
    end
else
    % 使用指定的输入目录
    if ~exist(input_dir, 'dir')
        error('指定的输入目录不存在: %s', input_dir);
    end
end

fprintf('   使用输入目录: %s\n', input_dir);

%% 3. 创建后处理输出目录
after_processing_dir = sprintf('%s/after_processing', input_dir);
if ~exist(after_processing_dir, 'dir')
    mkdir(after_processing_dir);
end
fprintf('   对比结果将保存到: %s\n', after_processing_dir);

%% 4. 从HDF5文件读取网格信息
fprintf('2. 读取网格信息...\n');
try
    h5_file = sprintf('%s/mpm_simulation.h5', input_dir);
    grid_limits = h5read(h5_file, '/metadata/grid_limits');
    grid_size = h5read(h5_file, '/metadata/grid_size');
    particles_num = h5read(h5_file, '/metadata/particles_num');
    total_steps = h5read(h5_file, '/metadata/total_steps');

    % 创建网格对象用于绘图
    Grid = Grid_2D(grid_size, grid_limits);
    fprintf('   网格信息读取成功: %d x %d 网格节点\n', Grid.gridnum_x+1, Grid.gridnum_y+1);
    fprintf('   质点数量: %d\n', particles_num);
    fprintf('   总步数: %d\n', total_steps);
catch ME
    error('无法读取HDF5文件中的网格信息: %s', ME.message);
end

%% 5. 计算解析解
fprintf('3. 计算解析解...\n');
% MPM案例参数
L = 18;         % 梁长度 (m)
h = 4;          % 梁高度 (m)
E = 1e7;        % 弹性模量 (Pa)
nu = 0.3;       % 泊松比
rho = 1000;     % 密度 (kg/m³)
g = 9.8;        % 重力加速度 (m/s²)

% 计算重力均布荷载
q = rho * g * h;  % 单位长度重力 (N/m)
I = h^3 / 12;     % 截面惯性矩 (m⁴)

% 解析解挠度方程
x_analytical = linspace(0, L, 100);
w_analytical = (q ./ (24 * E * I)) .* (x_analytical.^4 - 4*L*x_analytical.^3 + 6*L^2*x_analytical.^2);

% 最大挠度
w_max_analytical = (q * L^4) / (8 * E * I);

fprintf('   解析解计算完成:\n');
fprintf('   - 最大挠度: %.3f m\n', w_max_analytical);
fprintf('   - 单位长度重力: %.0f N/m\n', q);
fprintf('   - 截面惯性矩: %.3f m⁴\n', I);

%% 6. 获取MPM结果
fprintf('4. 获取MPM结果...\n');
try
    % 获取最终时间步数据
    data = DataManager.load_timestep_data(total_steps, input_dir);
    if isempty(data)
        error('无法加载最终时间步数据');
    end
    
    % 获取初始坐标
    initial_coords = [];
    try
        first_step = 1;
        step_group = sprintf('/timestep_%06d', first_step);
        initial_coords = h5read(h5_file, [step_group '/particles_coord'])';
    catch
        warning('无法读取初始质点坐标');
        return;
    end
    
    % 计算中性轴位置
    beam_height = max(initial_coords(:,2)) - min(initial_coords(:,2));
    neutral_axis_y = min(initial_coords(:,2)) + beam_height / 2;
    neutral_axis_tolerance = beam_height * 0.1;
    neutral_particles = abs(initial_coords(:,2) - neutral_axis_y) < neutral_axis_tolerance;
    
    % 计算MPM中性轴竖向变形
    current_coords = data.particles_coord;
    vertical_displacement = current_coords(neutral_particles, 2) - initial_coords(neutral_particles, 2);
    x_coords = initial_coords(neutral_particles, 1);
    
    % 按x坐标排序
    [sorted_x, sort_idx] = sort(x_coords);
    sorted_displacement = vertical_displacement(sort_idx);
    
    fprintf('   MPM结果获取完成\n');
    
catch ME
    error('无法获取MPM结果: %s', ME.message);
end

%% 7. 绘制对比图
fprintf('5. 绘制对比图...\n');
% 使用统一配置创建图窗
[h_fig, h_ax] = PlotConfig.create_figure();

% 使用专业绘图风格
plot(x_analytical, w_analytical, 'k-', 'linewidth', PlotConfig.get_plot_line_width())
hold on
plot(sorted_x, sorted_displacement, 'bo:', 'MarkerSize', 2, 'MarkerFaceColor', 'b', ...
     'MarkerIndices', 1:10:length(sorted_x), 'linewidth', 1)

% 使用统一配置设置专业绘图样式
PlotConfig.add_professional_labels('X Coordinate (m)', 'Vertical Displacement (m)');
PlotConfig.add_title('Comparison: Analytical Solution vs MPM Results');
PlotConfig.apply_professional_line_style(h_ax);

% 设置刻度
xticks(0:2:18)

% 创建专业图例
hl = PlotConfig.create_professional_legend({'Analytical Solution', 'MPM Solution'}, 'SouthEast');

% 添加专业框线
PlotConfig.add_professional_box(h_ax);

% 添加网格
grid on

%% 8. 保存对比图
saveas(gcf, sprintf('%s/comparison_analytical_vs_mpm.png', after_processing_dir));
fprintf('   对比图已保存: %s/comparison_analytical_vs_mpm.png\n', after_processing_dir);

%% 9. 计算误差分析
fprintf('6. 计算误差分析...\n');
% 在相同x位置插值比较
x_common = linspace(0, L, 50);
w_analytical_interp = interp1(x_analytical, w_analytical, x_common, 'linear', 'extrap');
w_mpm_interp = interp1(sorted_x, sorted_displacement, x_common, 'linear', 'extrap');

% 计算相对误差
valid_indices = ~isnan(w_mpm_interp) & ~isnan(w_analytical_interp);
if sum(valid_indices) > 0
    relative_error = abs(w_mpm_interp(valid_indices) - w_analytical_interp(valid_indices)) ./ abs(w_analytical_interp(valid_indices));
    max_error = max(relative_error) * 100;
    mean_error = mean(relative_error) * 100;
    
    fprintf('   误差分析结果:\n');
    fprintf('   - 最大相对误差: %.2f%%\n', max_error);
    fprintf('   - 平均相对误差: %.2f%%\n', mean_error);
    
    % 绘制误差图
    figure('Position', [200, 200, 600, 400]);
    plot(x_common(valid_indices), relative_error * 100, 'r-', 'linewidth', 2);
    xlabel(['\rm\fontname{宋体}','\fontname{Times New Roman}X Coordinate\fontname{Times New Roman} (m)'], 'FontSize', 12);
    ylabel(['\rm\fontname{宋体}','\fontname{Times New Roman}Relative Error\fontname{Times New Roman} (%)'], 'FontSize', 12);
    title('Relative Error: MPM vs Analytical Solution', 'FontSize', 14, 'FontWeight', 'bold');
    grid on;
    set(gca, 'FontSize', 12, 'FontName', 'Times New Roman');
    
    saveas(gcf, sprintf('%s/relative_error_analysis.png', after_processing_dir));
    fprintf('   误差分析图已保存: %s/relative_error_analysis.png\n', after_processing_dir);
else
    fprintf('   无法进行误差分析：数据点不足\n');
end

fprintf('\n=== 对比分析完成 ===\n');
fprintf('所有对比结果已保存到 %s 目录中\n', after_processing_dir);

end