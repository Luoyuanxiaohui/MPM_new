% FEM与MPM结果对比程序
% 读取FEM结果并与MPM结果进行对比
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月5日
% ================================================================

function Compare_FEM_MPM()
%% # FEM与MPM结果对比程序
% 读取FEM结果并与MPM结果进行对比
clc
clear
fprintf('=== FEM与MPM结果对比分析 ===\n\n');

%% 1. 设置路径
fprintf('1. 设置路径...\n');
setup_project();

% 添加FEM代码路径
fem_base_dir = 'D:/MPM_2D_1014/Matlab_FEM_2D2/Matlab_FEM_2D';
addpath(fem_base_dir);
addpath(fullfile(fem_base_dir, 'Basic_Class'));
addpath(fullfile(fem_base_dir, 'Function'));
fprintf('   FEM路径已添加\n');

%% 2. 读取FEM结果
fprintf('2. 读取FEM结果...\n');
fem_dir = 'D:/MPM_2D_1014/Matlab_FEM_2D2/Matlab_FEM_2D/Example/Beam_Bending_FEM';
fem_file = fullfile(fem_dir, 'FEM_results.mat');

if ~exist(fem_file, 'file')
    error('FEM结果文件不存在: %s', fem_file);
end

% 加载FEM结果
try
    fem_data = load(fem_file);
    fprintf('   FEM结果文件加载成功\n');
    
    % 检查FEM数据结构
    fem_fields = fieldnames(fem_data);
    fprintf('   FEM数据字段: %s\n', strjoin(fem_fields, ', '));
    
    % 尝试获取FEM位移和应力
    if isfield(fem_data, 'FEM')
        FEM = fem_data.FEM;
        fprintf('   FEM结构体加载成功\n');
        
        % 显示FEM结构体字段
        fem_struct_fields = fieldnames(FEM);
        fprintf('   FEM结构体字段: %s\n', strjoin(fem_struct_fields, ', '));
    else
        fprintf('   警告: 未找到FEM结构体，尝试直接读取变量\n');
        FEM = fem_data;
    end
    
    % 保存原始FEM数据
    fem_original_data = FEM;
    
    % 检查是否有Results矩阵（中性轴位移）
    if isfield(fem_data, 'Resutls')  % 注意：FEM代码中是Resutls（拼写错误）
        Results = fem_data.Resutls;
        % 移除零行
        Results = Results(any(Results, 2), :);
        fprintf('   Resutls矩阵加载成功，尺寸: %s\n', mat2str(size(Results)));
        fprintf('   Resutls矩阵内容预览:\n');
        disp(Results(1:min(5, size(Results,1)), :));
    else
        fprintf('   警告: 未找到Resutls矩阵\n');
        Results = [];
    end
    
catch ME
    error('无法加载FEM结果文件: %s', ME.message);
end

%% 3. 读取MPM结果
fprintf('3. 读取MPM结果...\n');
mpm_dir = './output';
mpm_file = fullfile(mpm_dir, 'mpm_simulation.h5');

if ~exist(mpm_file, 'file')
    error('MPM结果文件不存在: %s', mpm_file);
end

% 获取MPM最终时间步
% 创建HDF5输出管理器来获取保存的时间步
hdf5_config = struct();
hdf5_config.output_dir = mpm_dir;
hdf5_manager = HDF5OutputManager(hdf5_config);
saved_steps = hdf5_manager.get_saved_timesteps();
if isempty(saved_steps)
    error('没有找到MPM保存的时间步数据');
end

final_step = max(saved_steps);
fprintf('   使用MPM最终时间步: %d\n', final_step);

% 加载MPM最终时间步数据
% 创建HDF5输出管理器来加载数据
hdf5_config = struct();
hdf5_config.output_dir = mpm_dir;
hdf5_manager = HDF5OutputManager(hdf5_config);
mpm_data = hdf5_manager.load_timestep_data(final_step);
if isempty(mpm_data)
    error('无法加载MPM最终时间步数据');
end

fprintf('   MPM数据加载成功\n');
fprintf('   质点数量: %d\n', size(mpm_data.particles_coord, 1));
fprintf('   时间: %.4f s\n', mpm_data.time);

%% 4. 对比分析
fprintf('4. 进行对比分析...\n');

% 4.1 对比位移
fprintf('   a) 位移对比...\n');
% 计算MPM质点的位移
mpm_initial_coords = h5read(mpm_file, '/initial/particles_coord');
if size(mpm_initial_coords, 1) == 2 && size(mpm_initial_coords, 2) > 2
    mpm_initial_coords = mpm_initial_coords';
end

mpm_displacement = mpm_data.particles_coord - mpm_initial_coords;
fprintf('      MPM位移矩阵尺寸: %s\n', mat2str(size(mpm_displacement)));

% 计算MPM位移统计
mpm_displacement_magnitude = sqrt(sum(mpm_displacement.^2, 2));
fprintf('      MPM最大位移: %.6f m\n', max(mpm_displacement_magnitude));

% 尝试从FEM结构体获取位移
fem_displacement = [];
if isfield(fem_data, 'U') && ~isempty(fem_data.U)
    % 直接使用保存的位移数据
    fem_displacement = fem_data.U;
    fprintf('      FEM位移向量尺寸: %s\n', mat2str(size(fem_displacement)));
    
    % 计算FEM位移统计
    fem_displacement_magnitude = sqrt(sum(fem_displacement.^2, 2));
    fprintf('      FEM最大位移: %.6f m\n', max(fem_displacement_magnitude));
elseif isfield(fem_data, 'FEM') && isfield(fem_data.FEM, 'Points') && isfield(fem_data.FEM, 'P0')
    % 计算FEM位移
    fem_displacement = fem_data.FEM.Points - fem_data.FEM.P0;
    fprintf('      FEM位移向量尺寸: %s\n', mat2str(size(fem_displacement)));
    
    % 计算FEM位移统计
    fem_displacement_magnitude = sqrt(sum(fem_displacement.^2, 2));
    fprintf('      FEM最大位移: %.6f m\n', max(fem_displacement_magnitude));
else
    fprintf('      警告: 无法获取FEM位移数据\n');
end

% 4.2 对比应力
fprintf('   b) 应力对比...\n');
% 尝试从不同字段获取FEM应力
fem_stress = [];
if isfield(fem_data, 'NodeSigma') && ~isempty(fem_data.NodeSigma)
    fem_stress = fem_data.NodeSigma;
    fprintf('      FEM应力 (NodeSigma) 尺寸: %s\n', mat2str(size(fem_stress)));
elseif isfield(fem_data, 'FEM') && isfield(fem_data.FEM, 'Stress') && ~isempty(fem_data.FEM.Stress)
    fem_stress = fem_data.FEM.Stress;
    fprintf('      FEM应力 (Stress) 尺寸: %s\n', mat2str(size(fem_stress)));
else
    fprintf('      警告: 无法获取FEM应力数据\n');
end

mpm_stress = mpm_data.particle_stress;
fprintf('      MPM应力矩阵尺寸: %s\n', mat2str(size(mpm_stress)));

% 计算应力统计
if ~isempty(fem_stress)
    if size(fem_stress, 2) >= 3
        fem_stress_xx = fem_stress(:, 1);
        fprintf('      FEM最大应力XX: %.6f Pa\n', max(abs(fem_stress_xx)));
    elseif size(fem_stress, 2) >= 1
        fem_stress_xx = fem_stress(:, 1);
        fprintf('      FEM最大应力: %.6f Pa\n', max(abs(fem_stress_xx)));
    end
end

mpm_stress_xx = mpm_stress(:, 1);
fprintf('      MPM最大应力XX: %.6f Pa\n', max(abs(mpm_stress_xx)));

% 4.3 对比中性轴位移
fprintf('   c) 中性轴位移对比...\n');
if ~isempty(Results)
    % 计算MPM中性轴位移
    Grid = Grid_2D(h5read(mpm_file, '/metadata/grid_size'), ...
                   h5read(mpm_file, '/metadata/grid_limits'));
    Particle = Particle_2D();
    
    % 使用分析可视化管理器计算中性轴变形
    analysis_visualizer = AnalysisVisualizer();
    mpm_neutral_axis = analysis_visualizer.calculate_neutral_axis_deformation(...
        Grid, Particle, mpm_dir, final_step);
    
    if ~isempty(mpm_neutral_axis) && ~isempty(mpm_neutral_axis{1})
        mpm_na_data = mpm_neutral_axis{1};
    end
end

%% 5. 可视化对比
fprintf('5. 生成对比可视化...\n');

% 5.1 位移云图对比
try
    % FEM位移云图
    [h_fig1, h_ax1] = PlotConfig.create_figure();
    if isfield(fem_data, 'FEM')
        try
            % 创建FEM_2D对象
            FEM_obj = FEM_2D(fem_data.FEM.Points, fem_data.FEM.Elements, 1, [0, 20, -10, 6]);
            
            % 使用FEM_2D对象进行可视化
            fem_displacement = fem_data.FEM.Points - fem_data.FEM.P0;
            fem_u_magnitude = sqrt(sum(fem_displacement.^2, 2));
            
            h1 = FEM_obj.show_value(fem_u_magnitude);
            title('FEM Displacement');
            colormap(jet(40));
            colorbar;
            axis equal;
            axis([-0, 20, -10, 6]);
            fprintf('   FEM位移云图已生成\n');
        catch ME
            fprintf('   警告: FEM位移可视化失败: %s\n', ME.message);
            text(0.5, 0.5, sprintf('FEM位移可视化失败: %s', ME.message), 'HorizontalAlignment', 'center');
        end
    else
        text(0.5, 0.5, 'FEM位移数据不可用', 'HorizontalAlignment', 'center');
    end
    
    % MPM位移云图 - 单独图窗，保持与FEM云图一致的范围和颜色轴
    [h_fig1b, h_ax1b] = PlotConfig.create_figure();
    mpm_u_magnitude = sqrt(sum(mpm_displacement.^2, 2));
    
    % 使用FEM的位移范围作为统一的颜色轴范围
    if exist('fem_u_magnitude', 'var')
        c_limits = [min(fem_u_magnitude), max(fem_u_magnitude)];
    else
        c_limits = [min(mpm_u_magnitude), max(mpm_u_magnitude)];
    end
    
    scatter(mpm_data.particles_coord(:,1), mpm_data.particles_coord(:,2), 20, mpm_u_magnitude, 'filled');
    title('MPM Displacement');
    colormap(jet(40));
    colorbar;
    caxis(c_limits);
    axis equal;
    axis([-0, 20, -10, 6]);
    fprintf('   MPM位移云图已生成\n');
    
catch ME
    fprintf('   警告: 位移云图对比失败: %s\n', ME.message);
end

% 5.2 应力云图对比
try
    % FEM应力云图
    [h_fig2, h_ax2] = PlotConfig.create_figure();
    if ~isempty(fem_stress) && isfield(fem_data, 'FEM')
        try
            % 创建FEM_2D对象
            FEM_obj = FEM_2D(fem_data.FEM.Points, fem_data.FEM.Elements, 1, [0, 20, -10, 6]);
            
            % 使用FEM_2D对象进行可视化
            if size(fem_stress, 2) >= 3
                fem_stress_xx = fem_stress(:, 1);
                h1 = FEM_obj.show_value(fem_stress_xx);
                title('FEM Stress XX');
                colormap(jet(40));
                colorbar;
                axis equal;
                axis([-0, 20, -10, 6]);
            elseif size(fem_stress, 2) >= 1
                fem_stress_xx = fem_stress(:, 1);
                h1 = FEM_obj.show_value(fem_stress_xx);
                title('FEM Stress');
                colormap(jet(40));
                colorbar;
                axis equal;
                axis([-0, 20, -10, 6]);
            else
                text(0.5, 0.5, 'FEM应力数据格式不支持', 'HorizontalAlignment', 'center');
            end
            fprintf('   FEM应力云图已生成\n');
        catch ME
            fprintf('   警告: FEM应力可视化失败: %s\n', ME.message);
            text(0.5, 0.5, sprintf('FEM应力可视化失败: %s', ME.message), 'HorizontalAlignment', 'center');
        end
    else
        text(0.5, 0.5, 'FEM应力数据不可用', 'HorizontalAlignment', 'center');
    end
    
    % MPM应力云图 - 单独图窗，保持与FEM云图一致的范围，但颜色范围稍大
    [h_fig2b, h_ax2b] = PlotConfig.create_figure();
    
    % 使用FEM的应力范围作为基础，但稍微扩大范围
    % if exist('fem_stress_xx', 'var')
    %     fem_range = max(fem_stress_xx) - min(fem_stress_xx);
    %     c_limits = [min(fem_stress_xx) - 1.3*fem_range, max(fem_stress_xx) + 1.3*fem_range];
    % else
        c_limits = [min(mpm_stress_xx), max(mpm_stress_xx)];
    % end
    
    scatter(mpm_data.particles_coord(:,1), mpm_data.particles_coord(:,2), 20, mpm_stress_xx, 'filled');
    title('MPM Stress XX');
    colormap(jet(40));
    colorbar;
    caxis(c_limits);
    axis equal;
    axis([-0, 20, -10, 6]);
    fprintf('   MPM应力云图已生成\n');
    
catch ME
    fprintf('   警告: 应力云图对比失败: %s\n', ME.message);
end

% 5.3 中性轴位移曲线对比
try
    if ~isempty(Results) && exist('mpm_na_data', 'var') && isfield(fem_data, 'FEM')
        [h_fig3, h_ax3] = PlotConfig.create_figure();
        
        % 计算FEM中性轴位移 - 找到初始位置在中性轴附近的节点
        % 获取初始节点坐标
        fem_initial_coords = fem_data.FEM.P0;
        fem_final_coords = fem_data.FEM.Points;
        
        % 计算中性轴位置（梁高度的一半）
        beam_height = max(fem_initial_coords(:,2)) - min(fem_initial_coords(:,2));
        neutral_axis_y = min(fem_initial_coords(:,2)) + beam_height / 2;
        
        % 找到初始位置在中性轴附近的节点索引
        neutral_axis_tolerance = beam_height * 0.05; % 5% 容差
        neutral_node_indices = find(abs(fem_initial_coords(:,2) - neutral_axis_y) < neutral_axis_tolerance);
        
        if ~isempty(neutral_node_indices)
            % 计算中性轴节点的竖向位移
            fem_na_displacement = fem_final_coords(neutral_node_indices, 2) - fem_initial_coords(neutral_node_indices, 2);
            fem_na_x_coords = fem_initial_coords(neutral_node_indices, 1);
            
            % 按x坐标排序
            [sorted_x, sort_idx] = sort(fem_na_x_coords);
            sorted_displacement = fem_na_displacement(sort_idx);
            
            % 绘制FEM中性轴位移
            plot(sorted_x, sorted_displacement, 'b-', 'LineWidth', 2, 'DisplayName', 'FEM');
            hold on;
        else
            % 如果没有找到中性轴节点，使用原来的Results数据
            if size(Results, 2) >= 2
                plot(Results(:,1), Results(:,2), 'b-', 'LineWidth', 2, 'DisplayName', 'FEM');
                hold on;
            end
        end
        
        % 绘制MPM中性轴位移
        if ~isempty(mpm_na_data)
            plot(mpm_na_data(:,2), mpm_na_data(:,3), 'r--', 'LineWidth', 2, 'DisplayName', 'MPM');
        end
        
        xlabel('Beam Length (m)');
        ylabel('Neutral Axis Vertical Displacement (m)');
        title('Neutral Axis Displacement Comparison');
        legend('Location', 'best');
        grid on;
        
    end
catch ME
    fprintf('   警告: 中性轴位移曲线对比失败: %s\n', ME.message);
end

%% 6. 保存对比结果
fprintf('6. 保存对比结果...\n');
comparison_dir = './output/comparison_results';
if ~exist(comparison_dir, 'dir')
    mkdir(comparison_dir);
end

% 保存对比图片
if exist('h_fig1', 'var')
    saveas(h_fig1, fullfile(comparison_dir, 'fem_displacement.png'));
end
if exist('h_fig1b', 'var')
    saveas(h_fig1b, fullfile(comparison_dir, 'mpm_displacement.png'));
end
if exist('h_fig2', 'var')
    saveas(h_fig2, fullfile(comparison_dir, 'fem_stress.png'));
end
if exist('h_fig2b', 'var')
    saveas(h_fig2b, fullfile(comparison_dir, 'mpm_stress.png'));
end
if exist('h_fig3', 'var')
    saveas(h_fig3, fullfile(comparison_dir, 'neutral_axis_comparison.png'));
end

% 保存对比数据
comparison_data = struct();
comparison_data.fem_file = fem_file;
comparison_data.mpm_file = mpm_file;
comparison_data.final_step = final_step;
comparison_data.timestamp = datetime('now');

if exist('fem_displacement_magnitude', 'var')
    comparison_data.fem_max_displacement = max(fem_displacement_magnitude);
end
if exist('mpm_displacement_magnitude', 'var')
    comparison_data.mpm_max_displacement = max(mpm_displacement_magnitude);
end
if exist('fem_stress_xx', 'var')
    comparison_data.fem_max_stress_xx = max(abs(fem_stress_xx));
end
if exist('mpm_stress_xx', 'var')
    comparison_data.mpm_max_stress_xx = max(abs(mpm_stress_xx));
end

save(fullfile(comparison_dir, 'comparison_data.mat'), 'comparison_data');

fprintf('\n=== 对比分析完成 ===\n');
fprintf('对比结果已保存到: %s\n', comparison_dir);
fprintf('生成的文件包括:\n');
fprintf('  - FEM位移云图 (fem_displacement.png)\n');
fprintf('  - MPM位移云图 (mpm_displacement.png)\n');
fprintf('  - FEM应力云图 (fem_stress.png)\n');
fprintf('  - MPM应力云图 (mpm_stress.png)\n');
fprintf('  - 中性轴位移曲线对比 (neutral_axis_comparison.png)\n');
fprintf('  - 对比数据文件 (comparison_data.mat)\n');
close all
end