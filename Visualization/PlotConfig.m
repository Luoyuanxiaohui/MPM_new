classdef PlotConfig
    %% # 绘图配置类 - 图形、字体、颜色和可视化参数管理

    properties (Constant)
        % 图窗配置
        Figure = struct(...
            'Units', 'centimeters', ...
            'Width', 16, ...
            'Height', 16, ...
            'Position', [5, 5, 16, 16], ...
            'AxesPosition', [0.15, 0.15, 0.8, 0.8], ...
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
            'ValueEdgeAlpha', 0.5 ...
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
    end

    methods (Static)
        %% # 创建标准图窗方法
        function [h_fig, h_ax] = create_figure()
            % 创建标准图窗 - 与MPM_2D保持一致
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

            % 设置坐标轴位置
            set(h_ax, 'Position', config.AxesPosition);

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
        function apply_colormap()
            % 应用标准颜色映射
            colormap(jet(PlotConfig.Color.ColormapLevels));
        end

        %% # 获取网格颜色方法
        function color = get_grid_color()
            % 获取网格颜色
            color = PlotConfig.Color.Grid;
        end

        %% # 获取质点颜色方法
        function color = get_particle_color()
            % 获取质点颜色
            color = PlotConfig.Color.Particle;
        end

        %% # 获取质点边缘颜色方法
        function color = get_particle_edge_color()
            % 获取质点边缘颜色
            color = PlotConfig.Color.ParticleEdge;
        end

        %% # 获取云图边缘颜色方法
        function color = get_value_edge_color()
            % 获取云图边缘颜色
            color = PlotConfig.Color.ValueEdge;
        end

        %% # 获取云图边缘透明度方法
        function alpha = get_value_edge_alpha()
            % 获取云图边缘透明度
            alpha = PlotConfig.Color.ValueEdgeAlpha;
        end

        %% # 获取网格线宽方法
        function line_width = get_grid_line_width()
            % 获取网格线宽
            line_width = PlotConfig.Line.GridWidth;
        end

        %% # 获取网格透明度方法
        function alpha = get_grid_alpha()
            % 获取网格透明度
            alpha = PlotConfig.Line.GridAlpha;
        end

        %% # 获取边界线宽方法
        function line_width = get_boundary_line_width()
            % 获取边界线宽
            line_width = PlotConfig.Line.BoundaryWidth;
        end

        %% # 获取边界线型方法
        function line_style = get_boundary_line_style()
            % 获取边界线型
            line_style = PlotConfig.Line.BoundaryStyle;
        end

        %% # 获取边界颜色方法
        function color = get_boundary_color()
            % 获取边界颜色
            color = PlotConfig.Line.BoundaryColor;
        end

        %% # 获取绘图线宽方法
        function line_width = get_plot_line_width()
            % 获取绘图线宽
            line_width = PlotConfig.Line.PlotWidth;
        end

        %% # 获取质点大小方法
        function size = get_particle_size()
            % 获取质点大小
            size = PlotConfig.Marker.ParticleSize;
        end

        %% # 获取云图标记大小方法
        function size = get_value_size()
            % 获取云图标记大小
            size = PlotConfig.Marker.ValueSize;
        end

        %% # 获取边界标记大小方法
        function size = get_boundary_marker_size()
            % 获取边界标记大小
            size = PlotConfig.Marker.BoundarySize;
        end

        %% # 获取边界标记线宽方法
        function line_width = get_boundary_marker_line_width()
            % 获取边界标记线宽
            line_width = PlotConfig.Marker.BoundaryLineWidth;
        end

        %% # 获取动画帧率方法
        function fps = get_animation_fps()
            % 获取动画帧率
            fps = PlotConfig.Animation.FrameRate;
        end

        %% # 获取动画更新间隔方法
        function interval = get_animation_update_interval()
            % 获取动画更新间隔
            interval = PlotConfig.Animation.UpdateInterval;
        end

        %% # 获取数据保存间隔方法
        function interval = get_save_interval()
            % 获取数据保存间隔
            interval = PlotConfig.Animation.SaveInterval;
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
                otherwise
                    title_text = 'Stress Contour';
            end
        end

        %% # 获取物理量值方法
        function [value, color_label] = get_field_value(Particle, field_name)
            % 获取指定物理量的值和颜色标签 - 消除重复的switch-case逻辑
            % 支持Particle对象和从HDF5加载的数据结构

            switch field_name
                case 'stress_xx'
                    if isfield(Particle, 'particle_stress')
                        value = Particle.particle_stress(:, 1);
                    else
                        value = Particle.particle_stress(:, 1);
                    end
                    color_label = 'Stress (Pa)';
                case 'stress_yy'
                    if isfield(Particle, 'particle_stress')
                        value = Particle.particle_stress(:, 2);
                    else
                        value = Particle.particle_stress(:, 2);
                    end
                    color_label = 'Stress (Pa)';
                case 'stress_xy'
                    if isfield(Particle, 'particle_stress')
                        value = Particle.particle_stress(:, 3);
                    else
                        value = Particle.particle_stress(:, 3);
                    end
                    color_label = 'Stress (Pa)';
                case 'velocity_x'
                    if isfield(Particle, 'particle_velocity')
                        value = Particle.particle_velocity(:, 1);
                    else
                        value = Particle.particle_velocity(:, 1);
                    end
                    color_label = 'Velocity (m/s)';
                case 'velocity_y'
                    if isfield(Particle, 'particle_velocity')
                        value = Particle.particle_velocity(:, 2);
                    else
                        value = Particle.particle_velocity(:, 2);
                    end
                    color_label = 'Velocity (m/s)';
                case 'strain_xx'
                    if isfield(Particle, 'particle_strain')
                        value = Particle.particle_strain(:, 1);
                    else
                        value = Particle.particle_strain(:, 1);
                    end
                    color_label = 'Strain';
                otherwise
                    if isfield(Particle, 'particle_stress')
                        value = Particle.particle_stress(:, 1);
                    else
                        value = Particle.particle_stress(:, 1);
                    end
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
            %   grid_limits: 网格范围 [xmin, xmax, ymin, ymax]

            % 根据选择的物理量显示相应的云图
            [value, color_label] = PlotConfig.get_field_value(Particle, field_name);

            % 使用统一配置的标记参数
            value_size = PlotConfig.get_value_size();
            value_edge_color = PlotConfig.get_value_edge_color();
            value_edge_alpha = PlotConfig.get_value_edge_alpha();

            % 显示云图
            h = scatter(h_ax, Particle.particles_coord(:,1), Particle.particles_coord(:,2), ...
                value_size, value, 'filled');
            h.MarkerEdgeColor = value_edge_color;
            h.MarkerEdgeAlpha = value_edge_alpha;

            % 颜色映射与MPM_2D保持一致 - jet(20)
            colormap(h_ax, jet(20));
            c = colorbar(h_ax);
            ylabel(c, color_label, 'FontSize', PlotConfig.Font.LabelSize);
            PlotConfig.add_title(title_text);
            axis(h_ax, 'equal');
            % 使用Grid对象的固定坐标轴范围，与MPM_2D保持一致
            xlim(h_ax, grid_limits(1:2));
            ylim(h_ax, grid_limits(3:4));
            xlabel(h_ax, 'X (m)', 'FontSize', PlotConfig.Font.LabelSize);
            ylabel(h_ax, 'Y (m)', 'FontSize', PlotConfig.Font.LabelSize);
            grid(h_ax, 'on');
        end
    end
end