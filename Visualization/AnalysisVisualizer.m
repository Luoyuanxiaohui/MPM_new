% 分析可视化管理器类
% 负责分析可视化功能，如中性轴变形分析、曲线分析等
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月
% ================================================================
classdef AnalysisVisualizer
    %% # 分析可视化管理器类 - 负责分析可视化功能
    
    methods
        %% # 构造函数
        function obj = AnalysisVisualizer()
            % AnalysisVisualizer - 分析可视化管理器构造函数
            %
            % 语法:
            %   analysis_visualizer = AnalysisVisualizer()
            %
            % 输出参数:
            %   analysis_visualizer - AnalysisVisualizer对象
        end
        
        %% # 初始化
        function obj = initialize(obj, config)
            % initialize - 初始化分析可视化管理器
            %
            % 语法:
            %   obj = obj.initialize(config)
            %
            % 输入参数:
            %   config - 配置结构体
            %
            % 输出参数:
            %   obj - 更新后的AnalysisVisualizer对象
            % 配置参数目前未使用，为未来扩展预留
        end
        
        %% # 计算中性轴竖向变形
        function [neutral_axis_data] = calculate_neutral_axis_deformation(obj, Grid, Particle, data_dir, selected_steps)
            % calculate_neutral_axis_deformation - 计算中性轴竖向变形
            %
            % 语法:
            %   neutral_axis_data = obj.calculate_neutral_axis_deformation(Grid, Particle)
            %   neutral_axis_data = obj.calculate_neutral_axis_deformation(Grid, Particle, data_dir)
            %   neutral_axis_data = obj.calculate_neutral_axis_deformation(Grid, Particle, data_dir, selected_steps)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   data_dir - 数据目录 (可选，默认为'./output')
            %   selected_steps - 选择的时间步数组 (可选，默认为所有保存的时间步)
            %
            % 输出参数:
            %   neutral_axis_data - 中性轴变形数据 [时间, x坐标, 竖向位移]
            if nargin < 4
                data_dir = './output';
            end
            if nargin < 5
                % 如果没有指定时间步，使用所有保存的时间步
                hdf5_config = struct();
                hdf5_config.output_dir = data_dir;
                hdf5_manager = HDF5OutputManager(hdf5_config);
                selected_steps = hdf5_manager.get_saved_timesteps();
            end
            
            if isempty(selected_steps)
                neutral_axis_data = [];
                fprintf('没有找到保存的时间步数据\n');
                return;
            end
            
            fprintf('计算中性轴竖向变形，共 %d 个时间步...\n', length(selected_steps));
            
            % 从HDF5文件读取初始质点坐标 - 优先使用initial组的数据
            h5_file = sprintf('%s/mpm_simulation.h5', data_dir);
            initial_coords = [];
            try
                % 尝试从initial组读取初始坐标
                initial_coords = h5read(h5_file, '/initial/particles_coord')';
                fprintf('   从initial组读取初始坐标\n');
            catch ME1
                try
                    % 尝试读取第一个保存的时间步
                    first_step = selected_steps(1);
                    step_group = sprintf('/timestep_%06d', first_step);
                    initial_coords = h5read(h5_file, [step_group '/particles_coord'])';
                    fprintf('   从时间步 %d 读取初始坐标\n', first_step);
                catch ME2
                    try
                        % 尝试读取时间步000001
                        initial_coords = h5read(h5_file, '/timestep_000001/particles_coord')';
                        fprintf('   从时间步000001读取初始坐标\n');
                    catch ME3
                        try
                            % 尝试从metadata读取初始区域并生成近似坐标
                            particles_region = h5read(h5_file, '/metadata/particles_region');
                            particles_num = h5read(h5_file, '/metadata/particles_num');
                            % 生成均匀分布的初始坐标
                            x_range = linspace(particles_region(1), particles_region(2), ceil(sqrt(particles_num)));
                            y_range = linspace(particles_region(3), particles_region(4), ceil(sqrt(particles_num)));
                            [X, Y] = meshgrid(x_range, y_range);
                            initial_coords = [X(:), Y(:)];
                            initial_coords = initial_coords(1:particles_num, :); % 截取到实际质点数量
                            fprintf('   使用近似初始坐标\n');
                        catch ME4
                            warning('无法读取任何初始质点坐标信息，使用零坐标');
                            particles_num = h5read(h5_file, '/metadata/particles_num');
                            initial_coords = zeros(particles_num, 2);
                        end
                    end
                end
            end
            
            % 计算中性轴位置（梁高度的一半）
            if isempty(initial_coords) || all(initial_coords(:) == 0)
                warning('初始坐标无效，无法计算中性轴');
                neutral_axis_data = [];
                return;
            end
            
            beam_height = max(initial_coords(:,2)) - min(initial_coords(:,2));
            if beam_height <= 0
                warning('梁高度无效，无法计算中性轴');
                neutral_axis_data = [];
                return;
            end
            
            neutral_axis_y = min(initial_coords(:,2)) + beam_height / 2;
            
            % 找到初始位置在中性轴附近的质点索引
            neutral_axis_tolerance = beam_height * 0.05; % 5% 容差，更精确
            neutral_particle_indices = find(abs(initial_coords(:,2) - neutral_axis_y) < neutral_axis_tolerance);
            
            if isempty(neutral_particle_indices)
                warning('未找到初始位置在中性轴附近的质点，尝试扩大容差范围');
                neutral_axis_tolerance = beam_height * 0.1; % 扩大容差到10%
                neutral_particle_indices = find(abs(initial_coords(:,2) - neutral_axis_y) < neutral_axis_tolerance);
                
                if isempty(neutral_particle_indices)
                    warning('仍然未找到初始位置在中性轴附近的质点');
                    neutral_axis_data = [];
                    return;
                end
            end
            
            fprintf('   找到 %d 个初始位置在中性轴附近的质点\n', length(neutral_particle_indices));
            
            % 为每个时间步存储中性轴变形数据
            neutral_axis_data = cell(length(selected_steps), 1);
            valid_steps = 0;
            
            for i = 1:length(selected_steps)
                % 创建HDF5输出管理器来加载数据
                hdf5_config = struct();
                hdf5_config.output_dir = data_dir;
                hdf5_manager = HDF5OutputManager(hdf5_config);
                data = hdf5_manager.load_timestep_data(selected_steps(i));
                if isempty(data)
                    continue;
                end
                
                % 计算中性轴质点的竖向位移 - 基于质点索引跟踪
                current_coords = data.particles_coord;
                if size(current_coords, 1) ~= size(initial_coords, 1)
                    warning('时间步 %d 的质点数量不匹配，跳过', selected_steps(i));
                    continue;
                end
                
                % 计算竖向位移 - 使用相同的质点索引
                vertical_displacement = current_coords(neutral_particle_indices, 2) - initial_coords(neutral_particle_indices, 2);
                x_coords = initial_coords(neutral_particle_indices, 1); % 使用初始x坐标
                
                % 按x坐标排序
                [sorted_x, sort_idx] = sort(x_coords);
                sorted_displacement = vertical_displacement(sort_idx);
                
                neutral_axis_data{i} = [data.time * ones(size(sorted_x)), sorted_x, sorted_displacement];
                valid_steps = valid_steps + 1;
            end
            
            if valid_steps == 0
                neutral_axis_data = [];
                warning('没有有效的时间步数据可用于中性轴变形计算');
            else
                fprintf('中性轴竖向变形计算完成，处理了 %d/%d 个有效时间步\n', valid_steps, length(selected_steps));
            end
        end
        
        %% # 绘制中性轴竖向变形曲线
        function plot_neutral_axis_deformation(obj, Grid, Particle, output_dir, selected_steps)
            % plot_neutral_axis_deformation - 绘制中性轴竖向变形曲线
            %
            % 语法:
            %   obj.plot_neutral_axis_deformation(Grid, Particle)
            %   obj.plot_neutral_axis_deformation(Grid, Particle, output_dir)
            %   obj.plot_neutral_axis_deformation(Grid, Particle, output_dir, selected_steps)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   output_dir - 输出目录 (可选，默认为'./output')
            %   selected_steps - 选择的时间步数组 (可选，默认为关键时间步)
            if nargin < 4
                output_dir = './output';
            end
            if nargin < 5
                % 如果没有指定时间步，使用间隔时间步：每10个时间步选择一个
                hdf5_config = struct();
                hdf5_config.output_dir = output_dir;
                hdf5_manager = HDF5OutputManager(hdf5_config);
                saved_steps = hdf5_manager.get_saved_timesteps();
                if ~isempty(saved_steps)
                    % 选择间隔时间步：初始、每10步、最终
                    step_interval = 10;
                    selected_steps = saved_steps(1:step_interval:end);
                    % 确保包含最终时间步
                    if selected_steps(end) ~= saved_steps(end)
                        selected_steps(end+1) = saved_steps(end);
                    end
                    % 限制最多显示10条曲线
                    if length(selected_steps) > 10
                        selected_steps = selected_steps(1:10);
                    end
                else
                    selected_steps = [];
                end
            end
            
            % 如果Particle为空，创建一个空的Particle对象
            if isempty(Particle)
                Particle = Particle_2D();
            end
            
            neutral_axis_data = obj.calculate_neutral_axis_deformation(Grid, Particle, output_dir, selected_steps);
            if isempty(neutral_axis_data)
                warning('无法计算中性轴变形数据');
                return;
            end
            
            [h_fig, h_ax] = PlotConfig.create_figure();
            
            % 绘制所有有效时间步的中性轴变形
            total_steps = length(neutral_axis_data);
            valid_steps = 0;
            
            % 定义丰富的颜色、线型和标记组合
            colors = {'b', 'r', 'g', 'm', 'c', 'k', [0.5 0.5 0.5], [0.8 0.2 0.2], [0.2 0.8 0.2], [0.2 0.2 0.8]};
            line_styles = {'-', '--', ':', '-.'};
            markers = {'o', 's', '^', 'd', 'v', '>', '<', 'p', 'h', '*'};
            
            legend_entries = {};
            plot_handles = [];
            
            % 绘制所有有效的时间步
            for step_idx = 1:total_steps
                if ~isempty(neutral_axis_data{step_idx})
                    data = neutral_axis_data{step_idx};
                    valid_steps = valid_steps + 1;
                    
                    % 为每个时间步选择不同的样式组合
                    color_idx = mod(valid_steps-1, length(colors)) + 1;
                    line_idx = mod(valid_steps-1, length(line_styles)) + 1;
                    marker_idx = mod(valid_steps-1, length(markers)) + 1;
                    
                    % 绘制曲线并保存句柄
                    h = plot(data(:,2), data(:,3), ...
                         [colors{color_idx} line_styles{line_idx}], ...
                         'LineWidth', PlotConfig.get_plot_line_width(), ...
                         'Marker', markers{marker_idx}, ...
                         'MarkerSize', 4, ...
                         'MarkerFaceColor', colors{color_idx}, ...
                         'MarkerEdgeColor', colors{color_idx});
                    
                    plot_handles(end+1) = h;
                    
                    time_value = data(1,1);
                    if time_value == 0
                        legend_entries{end+1} = 'Initial State';
                    elseif step_idx == total_steps
                        legend_entries{end+1} = sprintf('Final State (t=%.2fs)', time_value);
                    else
                        legend_entries{end+1} = sprintf('t=%.2fs', time_value);
                    end
                    hold on;
                end
            end
            
            % 使用统一配置设置专业绘图样式
            xlabel('Beam Length (m)', 'FontSize', PlotConfig.Font.LabelSize, 'FontName', PlotConfig.Font.Name);
            ylabel('Neutral Axis Vertical Displacement (m)', 'FontSize', PlotConfig.Font.LabelSize, 'FontName', PlotConfig.Font.Name);
            title('Neutral Axis Vertical Deformation', 'FontSize', PlotConfig.Font.TitleSize, 'FontName', PlotConfig.Font.Name);
            grid on;
            
            % 添加专业框线（上框线和右框线）
            PlotConfig.add_professional_box(h_ax);
            
            % 简化图例处理 - 只显示关键时间步
            if valid_steps > 0
                % 选择关键时间步：初始、1/4、1/2、3/4、最终
                key_indices = [1, max(1, floor(valid_steps/4)), floor(valid_steps/2), ...
                              min(valid_steps, floor(3*valid_steps/4)), valid_steps];
                key_indices = unique(key_indices); % 确保不重复
                key_indices = key_indices(key_indices <= valid_steps); % 确保不超出范围
                
                % 创建关键时间步的图例句柄和标签
                key_handles = plot_handles(key_indices);
                key_legend = legend_entries(key_indices);
                
                % 添加图例 - 确保句柄和标签数量匹配
                if ~isempty(key_legend) && length(key_handles) == length(key_legend)
                    legend(key_handles, key_legend, 'Location', 'best');
                else
                    % 如果数量不匹配，使用所有有效步数
                    legend(plot_handles, legend_entries, 'Location', 'best');
                end
            end
            
            % 保存图片
            saveas(gcf, sprintf('%s/neutral_axis_deformation.png', output_dir));
            fprintf('中性轴竖向变形曲线已保存: %s/neutral_axis_deformation.png\n', output_dir);
            
            % 添加暂停确保图形显示
            pause(0.2);
        end
    end
end