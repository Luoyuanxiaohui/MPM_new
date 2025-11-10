% 绘图配置类
% 实现MPM方法中的图形、字体、颜色和可视化参数管理
% 提供统一的绘图样式和配置管理
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================

classdef PlotConfig
    %% # 绘图配置类 - 图形、字体、颜色和可视化参数管理

    properties (Constant)
        % 图窗配置
        Figure = struct(...
            'Units', 'centimeters', ...
            'Width', 16, ...
            'Height', 16, ...
            'Position', [5, 5, 16, 16], ...
            'BackgroundColor', [1, 1, 1] ...
            );

        % 字体配置
        Font = struct(...
            'Name', 'Times New Roman', ...
            'TitleSize', 12, ...
            'AxisSize', 10, ...
            'LegendSize', 9, ...
            'LabelSize', 10, ...
            'TextSize', 8 ...
            );

        % 颜色配置
        Color = struct(...
            'Colormap', 'jet', ...
            'ColormapLevels', 20, ...
            'Grid', [0.00, 0.45, 0.74], ...
            'Particle', 'r', ...
            'ParticleEdge', [0.64, 0.08, 0.18], ...
            'ValueEdge', [0.3, 0.3, 0.3], ...
            'ValueEdgeAlpha', 0.5, ...
            'InitialRegion', [0.8, 0.8, 0.8] ...  % 浅灰色初始构型填充
            );

        % 线型配置
        Line = struct(...
            'GridWidth', 0.3, ...
            'GridAlpha', 0.5, ...
            'BoundaryWidth', 1.5, ...
            'BoundaryStyle', '--', ...
            'BoundaryColor', [0.5, 0.5, 0.5, 0.7], ...
            'PlotWidth', 2, ...
            'PlotStyle', '-' ...
            );

        % 标记配置
        Marker = struct(...
            'ParticleSize', 2, ...
            'ValueSize', 20, ...
            'BoundarySize', 4, ...
            'BoundaryLineWidth', 0.5 ...
            );

        % 动画配置
        Animation = struct(...
            'FrameRate', 10, ...
            'UpdateInterval', 100, ...
            'SaveInterval', 1000 ...
            );

        % 云图配置
        Cloud = struct(...
            'FigureSize', [200, 200, 500, 250], ...
            'Colormap', 'parula', ...
            'MarkerSize', 22, ...
            'DelayTime', 0.2, ...
            'LoopCount', inf ...
            );
    end

    methods (Static)
        %% # 创建标准图窗方法
        function [h_fig, h_ax] = create_figure()
            % 创建标准图窗 - 使用通用设置
            config = PlotConfig.Figure;

            % 创建图窗
            h_fig = figure;
            set(h_fig, 'Units', config.Units, ...
                'Position', config.Position);

            % 创建坐标轴
            h_ax = gca;
            set(h_ax, 'FontSize', PlotConfig.Font.AxisSize, ...
                'FontName', PlotConfig.Font.Name);
            hold(h_ax, 'on');

            % 设置背景颜色
            set(h_fig, 'Color', config.BackgroundColor);

            % 立即刷新图形
            drawnow;
        end

        %% # 应用标准字体配置方法
        function apply_font_config(h_ax)
            % 应用标准字体配置到坐标轴
            set(h_ax, 'FontSize', PlotConfig.Font.AxisSize, ...
                'FontName', PlotConfig.Font.Name);
        end

        %% # 添加标准标题方法
        function add_title(title_text)
            % 添加标准标题
            title(title_text, 'FontSize', PlotConfig.Font.TitleSize, ...
                'FontName', PlotConfig.Font.Name);
        end

        %% # 添加标准标签方法
        function add_labels(xlabel_text, ylabel_text)
            % 添加标准坐标轴标签
            if nargin >= 1
                xlabel(xlabel_text, 'FontSize', PlotConfig.Font.LabelSize, ...
                    'FontName', PlotConfig.Font.Name);
            end
            if nargin >= 2
                ylabel(ylabel_text, 'FontSize', PlotConfig.Font.LabelSize, ...
                    'FontName', PlotConfig.Font.Name);
            end
        end

        %% # 应用标准颜色映射方法
        function apply_colormap(h_ax)
            % 应用标准颜色映射
            % 输入参数:
            %   h_ax - 坐标轴句柄 (可选，默认为当前坐标轴)
            if nargin < 1 || isempty(h_ax)
                h_ax = gca;
            end
            colormap(h_ax, PlotConfig.Color.Colormap);
        end

        %% # 通用配置获取方法 - 简化冗余的getter方法
        function value = get_config_value(config_type, field_name)
            % 通用配置获取方法 - 替代多个重复的getter方法
            % 输入:
            %   config_type - 配置类型 ('Figure', 'Font', 'Color', 'Line', 'Marker', 'Animation')
            %   field_name - 字段名称
            switch config_type
                case 'Figure'
                    value = PlotConfig.Figure.(field_name);
                case 'Font'
                    value = PlotConfig.Font.(field_name);
                case 'Color'
                    value = PlotConfig.Color.(field_name);
                case 'Line'
                    value = PlotConfig.Line.(field_name);
                case 'Marker'
                    value = PlotConfig.Marker.(field_name);
                case 'Animation'
                    value = PlotConfig.Animation.(field_name);
                otherwise
                    error('不支持的配置类型: %s', config_type);
            end
        end

        %% # 获取网格颜色方法
        function color = get_grid_color()
            color = PlotConfig.get_config_value('Color', 'Grid');
        end

        %% # 获取质点颜色方法
        function color = get_particle_color()
            color = PlotConfig.get_config_value('Color', 'Particle');
        end

        %% # 获取质点边缘颜色方法
        function color = get_particle_edge_color()
            color = PlotConfig.get_config_value('Color', 'ParticleEdge');
        end

        %% # 获取云图边缘颜色方法
        function color = get_value_edge_color()
            color = PlotConfig.get_config_value('Color', 'ValueEdge');
        end

        %% # 获取云图边缘透明度方法
        function alpha = get_value_edge_alpha()
            alpha = PlotConfig.get_config_value('Color', 'ValueEdgeAlpha');
        end

        %% # 获取初始构型颜色方法
        function color = get_initial_region_color()
            color = PlotConfig.get_config_value('Color', 'InitialRegion');
        end

        %% # 获取网格线宽方法
        function line_width = get_grid_line_width()
            line_width = PlotConfig.get_config_value('Line', 'GridWidth');
        end

        %% # 获取网格透明度方法
        function alpha = get_grid_alpha()
            alpha = PlotConfig.get_config_value('Line', 'GridAlpha');
        end

        %% # 获取边界线宽方法
        function line_width = get_boundary_line_width()
            line_width = PlotConfig.get_config_value('Line', 'BoundaryWidth');
        end

        %% # 获取边界线型方法
        function line_style = get_boundary_line_style()
            line_style = PlotConfig.get_config_value('Line', 'BoundaryStyle');
        end

        %% # 获取边界颜色方法
        function color = get_boundary_color()
            color = PlotConfig.get_config_value('Line', 'BoundaryColor');
        end

        %% # 获取绘图线宽方法
        function line_width = get_plot_line_width()
            line_width = PlotConfig.get_config_value('Line', 'PlotWidth');
        end

        %% # 获取质点大小方法
        function size = get_particle_size()
            size = PlotConfig.get_config_value('Marker', 'ParticleSize');
        end

        %% # 获取云图标记大小方法
        function size = get_value_size()
            size = PlotConfig.get_config_value('Marker', 'ValueSize');
        end

        %% # 获取边界标记大小方法
        function size = get_boundary_marker_size()
            size = PlotConfig.get_config_value('Marker', 'BoundarySize');
        end

        %% # 获取边界标记线宽方法
        function line_width = get_boundary_marker_line_width()
            line_width = PlotConfig.get_config_value('Marker', 'BoundaryLineWidth');
        end

        %% # 获取动画帧率方法
        function fps = get_animation_fps()
            fps = PlotConfig.get_config_value('Animation', 'FrameRate');
        end

        %% # 获取动画更新间隔方法
        function interval = get_animation_update_interval()
            interval = PlotConfig.get_config_value('Animation', 'UpdateInterval');
        end

        %% # 获取数据保存间隔方法
        function interval = get_save_interval()
            interval = PlotConfig.get_config_value('Animation', 'SaveInterval');
        end

        %% # 导出配置到结构体方法
        function config_struct = export_config()
            % 导出所有配置到结构体，便于保存和加载
            config_struct = struct(...
                'Figure', PlotConfig.Figure, ...
                'Font', PlotConfig.Font, ...
                'Color', PlotConfig.Color, ...
                'Line', PlotConfig.Line, ...
                'Marker', PlotConfig.Marker, ...
                'Animation', PlotConfig.Animation ...
                );
        end

        %% # 获取物理量标题方法
        function title_text = get_field_title(field_name)
            % 获取指定物理量的标题文本
            switch field_name
                case 'stress_xx'
                    title_text = 'Stress XX Contour';
                case 'stress_yy'
                    title_text = 'Stress YY Contour';
                case 'stress_xy'
                    title_text = 'Shear Stress Contour';
                case 'velocity_x'
                    title_text = 'Velocity X Contour';
                case 'velocity_y'
                    title_text = 'Velocity Y Contour';
                case 'strain_xx'
                    title_text = 'Strain XX Contour';
                case 'strain_yy'
                    title_text = 'Strain YY Contour';
                case 'strain_xy'
                    title_text = 'Shear Strain Contour';
                otherwise
                    title_text = 'Stress Contour';
            end
        end

        %% # 获取物理量值方法
        function [value, color_label] = get_field_value(Particle, field_name)
            % 获取指定物理量的值和颜色标签 - 消除重复的switch-case逻辑
            % 支持Particle对象和从HDF5加载的数据结构

            % 定义物理量配置
            field_config = struct(...
                'stress_xx', struct('field', 'particle_stress', 'index', 1, 'unit', 'Stress (Pa)'), ...
                'stress_yy', struct('field', 'particle_stress', 'index', 2, 'unit', 'Stress (Pa)'), ...
                'stress_z', struct('field', 'particle_stress', 'index', 3, 'unit', 'Stress (Pa)'), ...
                'stress_xy', struct('field', 'particle_stress', 'index', 4, 'unit', 'Stress (Pa)'), ...
                'velocity_x', struct('field', 'particle_velocity', 'index', 1, 'unit', 'Velocity (m/s)'), ...
                'velocity_y', struct('field', 'particle_velocity', 'index', 2, 'unit', 'Velocity (m/s)'), ...
                'strain_xx', struct('field', 'particle_strain', 'index', 1, 'unit', 'Strain'), ...
                'strain_yy', struct('field', 'particle_strain', 'index', 2, 'unit', 'Strain'), ...
                'strain_xy', struct('field', 'particle_strain', 'index', 3, 'unit', 'Strain') ...
                );

            % 检查字段是否存在
            if isfield(field_config, field_name)
                config = field_config.(field_name);
                if isfield(Particle, config.field)
                    data_field = Particle.(config.field);
                    value = data_field(:, config.index);
                    color_label = config.unit;
                else
                    % 如果字段不存在，使用默认值
                    value = Particle.particle_stress(:, 1);
                    color_label = 'Stress (Pa)';
                end
            else
                % 默认情况
                value = Particle.particle_stress(:, 1);
                color_label = 'Stress (Pa)';
            end
        end

        %% # 统一云图绘制方法
        function h = plot_contour(h_ax, Particle, field_name, title_text, grid_limits)
            % 统一云图绘制方法 - 消除重复代码
            % 输入:
            %   h_ax: 坐标轴句柄
            %   Particle: 质点对象或包含particles_coord和物理量的结构体
            %   field_name: 物理量名称
            %   title_text: 标题文本
            %   grid_limits: 网格范围 [xmin, xmax, ymin, ymax] (可选)

            % 根据选择的物理量显示相应的云图
            [value, color_label] = PlotConfig.get_field_value(Particle, field_name);

            % 使用统一配置的标记参数
            value_size = PlotConfig.get_value_size();
            value_edge_color = PlotConfig.get_value_edge_color();
            value_edge_alpha = PlotConfig.get_value_edge_alpha();

            % 显示云图 - 兼容Particle对象和从HDF5加载的数据结构
            h = scatter(h_ax, Particle.particles_coord(:,1), Particle.particles_coord(:,2), ...
                value_size, value, 'filled');
            h.MarkerEdgeColor = value_edge_color;
            h.MarkerEdgeAlpha = value_edge_alpha;

            % 使用配置的颜色映射
            colormap(h_ax, PlotConfig.Color.Colormap);
            c = colorbar(h_ax);
            ylabel(c, color_label, 'FontSize', PlotConfig.Font.LabelSize);
            PlotConfig.add_title(title_text);

            % 设置坐标轴范围（如果提供）
            if nargin >= 5 && ~isempty(grid_limits)
                xlim(h_ax, grid_limits(1:2));
                ylim(h_ax, grid_limits(3:4));
            else
                % 自动调整坐标轴范围
                axis(h_ax, 'tight');
            end

            % 通用标签
            xlabel(h_ax, 'X', 'FontSize', PlotConfig.Font.LabelSize);
            ylabel(h_ax, 'Y', 'FontSize', PlotConfig.Font.LabelSize);
            grid(h_ax, 'on');
        end

        %% # 添加专业框线方法
        function add_professional_box(h_ax)
            % 添加专业框线 - 参考代码风格，添加顶部和右侧框线
            % 输入: h_ax - 坐标轴句柄

            % 移除默认框线
            box(h_ax, 'off');

            % 添加顶部和右侧框线
            ax2 = axes('Position', get(h_ax, 'Position'), ...
                'XAxisLocation', 'top', ...
                'YAxisLocation', 'right', ...
                'Color', 'none', ...
                'XColor', 'k', 'YColor', 'k');
            set(ax2, 'YTick', []);
            set(ax2, 'XTick', []);
            box(ax2, 'on');
        end

        %% # 专业图例管理方法
        function hl = create_professional_legend(legend_entries, location)
            % 创建专业图例 - 参考代码风格
            % 输入:
            %   legend_entries - 图例条目数组
            %   location - 图例位置 (可选，默认为'best')

            if nargin < 2
                location = 'best';
            end

            % 创建图例
            hl = legend(legend_entries, 'Location', location);

            % 设置图例样式
            set(hl, 'Box', 'off', ...
                'FontSize', PlotConfig.Font.LegendSize, ...
                'FontName', PlotConfig.Font.Name);
        end

        %% # 专业线图绘制方法
        function apply_professional_line_style(h_ax)
            % 应用专业线图样式 - 通用线图样式
            % 输入: h_ax - 坐标轴句柄

            % 设置字体
            set(h_ax, 'FontSize', PlotConfig.Font.AxisSize, ...
                'FontName', PlotConfig.Font.Name);

            % 设置线宽
            set(findobj(get(h_ax, 'Children'), 'LineWidth', 0.5), 'LineWidth', 1.5);

            % 添加网格
            grid(h_ax, 'on');
        end

        %% # 添加时间文本方法（用于动画）
        function add_time_text(h_ax, time_value, position)
            % 添加时间文本 - 参考代码风格
            % 输入:
            %   h_ax - 坐标轴句柄
            %   time_value - 时间值
            %   position - 文本位置 [x, y]

            if nargin < 3
                position = [0.3, 2.2];
            end

            str = sprintf('\\fontname{Times New Roman}Time = %.2f s', time_value);
            text(h_ax, position(1), position(2), str, ...
                'FontName', PlotConfig.Font.Name, ...
                'FontSize', PlotConfig.Font.TextSize, ...
                'FontAngle', 'italic');
        end

    end
end