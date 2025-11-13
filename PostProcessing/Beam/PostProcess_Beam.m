% 梁模型后处理脚本
% 实现MPM梁模型的后处理和可视化功能
% 与实时动画保持一致，简化输出，只保留关键物理量
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================

function PostProcess_Beam()
%% # 梁模型后处理脚本 - 优化版本
% 与Test_Beam_New()实时动画保持一致，简化输出
% 只保留应力、应变、速度的最终云图和应力动画
clc
clear
% 开始计时
tic;
fprintf('=== 梁模型后处理 (优化版本) ===\n\n');

%% 1. 设置路径
fprintf('1. 设置路径...\n');
setup_project();

%% 2. 检查输出目录
input_dir = './output';
if ~exist(input_dir, 'dir')
    error('输出目录不存在，请先运行模拟。目录: %s', input_dir);
end

fprintf('   使用输入目录: %s\n', input_dir);

%% 3. 创建后处理输出目录结构
after_processing_dir = sprintf('%s/after_processing', input_dir);
if ~exist(after_processing_dir, 'dir')
    mkdir(after_processing_dir);
end

% 创建图片文件夹
images_dir = sprintf('%s/images', after_processing_dir);
if ~exist(images_dir, 'dir')
    mkdir(images_dir);
end

% 创建动画文件夹
animations_dir = sprintf('%s/animations', after_processing_dir);
if ~exist(animations_dir, 'dir')
    mkdir(animations_dir);
end

fprintf('   后处理结果将保存到: %s\n', after_processing_dir);
fprintf('   图片保存到: %s\n', images_dir);
fprintf('   动画保存到: %s\n', animations_dir);

%% 4. 检查HDF5文件
h5_file = sprintf('%s/mpm_simulation.h5', input_dir);
if ~exist(h5_file, 'file')
    error('HDF5文件不存在，请先运行模拟。文件路径: %s', h5_file);
end

% 复制HDF5文件到后处理目录
h5_file_dest = sprintf('%s/mpm_simulation.h5', after_processing_dir);
if ~strcmp(h5_file, h5_file_dest)
    copyfile(h5_file, h5_file_dest);
    fprintf('   已复制HDF5文件到: %s\n', h5_file_dest);
end

%% 5. 从HDF5文件读取网格信息
fprintf('2. 读取网格信息...\n');
try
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

%% 6. 获取保存的时间步信息
fprintf('3. 检测保存的时间步...\n');
% 创建HDF5输出管理器来获取保存的时间步
hdf5_config = struct();
hdf5_config.output_dir = input_dir;
hdf5_manager = HDF5OutputManager(hdf5_config);
saved_steps = hdf5_manager.get_saved_timesteps();
if isempty(saved_steps)
    error('没有找到保存的时间步数据，请检查模拟是否成功运行');
end
save_interval = hdf5_manager.get_save_interval();
fprintf('   保存间隔: %d 步\n', save_interval);
fprintf('   保存的时间步: %d 个\n', length(saved_steps));
fprintf('   时间步范围: %d - %d\n', min(saved_steps), max(saved_steps));

%% 7. 批量绘制物理量云图
fprintf('4. 批量绘制物理量云图...\n');
try
    final_step = max(saved_steps);

    % 先加载最终时间步数据
    % 创建HDF5输出管理器来加载数据
    hdf5_config = struct();
    hdf5_config.output_dir = input_dir;
    hdf5_manager = HDF5OutputManager(hdf5_config);
    final_data = hdf5_manager.load_timestep_data(final_step);
    if isempty(final_data)
        fprintf('   警告: 无法加载最终时间步 %d 的数据\n', final_step);
    else
        % 定义要绘制的物理量列表 - 与实时动画保持一致
        field_list = {
            'stress_xx', 'Stress XX';
            'stress_yy', 'Stress YY';
            'strain_xx', 'Strain XX';
            'strain_yy', 'Strain YY';
            'velocity_x', 'Velocity X';
            'velocity_y', 'Velocity Y'
            };

        % 批量绘制云图 - 使用已加载的数据
        for i = 1:size(field_list, 1)
            field_name = field_list{i, 1};
            field_desc = field_list{i, 2};

            try
                % 使用静态可视化管理器绘制云图
                static_visualizer = StaticVisualizer();
                static_visualizer.plot_timestep_cloud(final_step, field_name, Grid, input_dir);
                fprintf('   %s云图绘制完成\n', field_desc);
            catch ME
                fprintf('   警告: %s云图绘制失败: %s\n', field_desc, ME.message);
            end
        end
        fprintf('   批量云图绘制完成\n');
    end
catch ME
    fprintf('   警告: 批量绘制云图失败: %s\n', ME.message);
end

%% 8. 批量生成动画
fprintf('5. 批量生成动画...\n');
try
    % 定义要生成动画的物理量列表 - 与实时动画保持一致
    animation_fields = {
            'stress_xx', 'Stress XX';
            'stress_yy', 'Stress YY';
            'strain_xx', 'Strain XX';
            'strain_yy', 'Strain YY';
            'velocity_x', 'Velocity X';
            'velocity_y', 'Velocity Y'
            };

    % 批量生成动画
    for i = 1:size(animation_fields, 1)
        field_name = animation_fields{i, 1};
        field_desc = animation_fields{i, 2};

        try
            fprintf('   正在生成%s动画...\n', field_desc);
            % 使用动画生成管理器生成动画
            animation_generator = AnimationGenerator();
            animation_generator.generate_animation(field_name, Grid, input_dir, 10);
            fprintf('   %s动画生成完成\n', field_desc);
        catch ME
            fprintf('   警告: %s动画生成失败: %s\n', field_desc, ME.message);
        end
    end
    fprintf('   批量动画生成完成\n');
catch ME
    fprintf('   警告: 批量生成动画失败: %s\n', ME.message);
end

%% 9. 绘制中性轴变形曲线
fprintf('6. 绘制中性轴变形曲线...\n');
try
    % 创建一个空的Particle对象用于中性轴变形计算
    Particle = Particle_2D();

    % 选择间隔时间步：每100个时间步选择一个
    if ~isempty(saved_steps)
        % 选择间隔时间步：初始、每100步、最终
        step_interval = 100;
        selected_steps = saved_steps(1:step_interval:end);
        % 确保包含最终时间步
        if selected_steps(end) ~= saved_steps(end)
            selected_steps(end+1) = saved_steps(end);
        end
        % 限制最多显示10条曲线
        if length(selected_steps) > 10
            selected_steps = selected_steps(1:10);
        end
        fprintf('   使用间隔时间步: %s\n', mat2str(selected_steps));
    else
        selected_steps = [];
    end

    % 使用分析可视化管理器绘制中性轴变形曲线
    analysis_visualizer = AnalysisVisualizer();
    analysis_visualizer.plot_neutral_axis_deformation(Grid, Particle, input_dir, selected_steps);
    fprintf('   中性轴变形曲线绘制完成\n');
catch ME
    fprintf('   警告: 无法绘制中性轴变形曲线: %s\n', ME.message);
end

fprintf('\n=== 后处理完成 ===\n');
fprintf('所有后处理结果已保存到 %s 目录中\n', after_processing_dir);
fprintf('生成的文件包括:\n');
fprintf('  - 应力、应变、速度云图\n');
fprintf('  - 应力动画\n');
fprintf('  - 中性轴变形曲线\n');

close all
end
