% 实时动画管理器类
% 专门负责MPM模拟过程中的实时动画显示
% 与Visualizer类配合，实现模拟过程中的动态可视化
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月
% ================================================================
classdef RealtimeAnimationManager
    %% # 实时动画管理器类 - 专门负责实时动画显示

    properties
        h_fig = [];         % 图窗句柄
        h_ax = [];          % 坐标轴句柄
        h_scatter = [];     % 散点图句柄
        h_initial = [];     % 初始区域句柄
        h_boundary = [];    % 边界条件句柄
        is_initialized = false; % 是否已初始化
        particle_region = [];   % 初始质点区域
        grid_limits = [];       % 网格范围
    end

    methods
        %% # 构造函数
        function obj = RealtimeAnimationManager()
            % RealtimeAnimationManager - 实时动画管理器构造函数
            %
            % 语法:
            %   anim_manager = RealtimeAnimationManager()
            %
            % 输出参数:
            %   anim_manager - RealtimeAnimationManager对象
        end

        %% # 初始化动画
        function obj = initialize_animation(obj, Grid, Particle, particle_region, h_fig, h_ax)
            % initialize_animation - 初始化实时动画
            %
            % 语法:
            %   obj = obj.initialize_animation(Grid, Particle)
            %   obj = obj.initialize_animation(Grid, Particle, particle_region)
            %   obj = obj.initialize_animation(Grid, Particle, particle_region, h_fig, h_ax)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   particle_region - 初始质点区域 [xmin, xmax, ymin, ymax] (可选)
            %   h_fig - 图窗句柄 (可选)
            %   h_ax - 坐标轴句柄 (可选)
            %
            % 输出参数:
            %   obj - 更新后的RealtimeAnimationManager对象

            % 保存网格范围和初始区域
            obj.grid_limits = Grid.grid_limits;
            if nargin >= 4
                obj.particle_region = particle_region;
            end

            % 使用现有图窗或创建新图窗
            if nargin >= 6 && ~isempty(h_fig) && ~isempty(h_ax)
                obj.h_fig = h_fig;
                obj.h_ax = h_ax;
                figure(obj.h_fig); % 激活现有图窗
            else
                % 创建新图窗
                [obj.h_fig, obj.h_ax] = PlotConfig.create_figure();
            end

            % 清除现有内容并重新绘制
            cla(obj.h_ax);
            hold(obj.h_ax, 'on');

            % 绘制背景网格
            Grid.show_grid();

            % 绘制边界条件
            obj.h_boundary = Grid.show_boundary();

            % 绘制初始区域虚线（如果提供）
            if ~isempty(obj.particle_region)
                x_min = obj.particle_region(1);
                x_max = obj.particle_region(2);
                y_min = obj.particle_region(3);
                y_max = obj.particle_region(4);
                x_rect = [x_min, x_max, x_max, x_min, x_min];
                y_rect = [y_min, y_min, y_max, y_max, y_min];
                obj.h_initial = plot(obj.h_ax, x_rect, y_rect, 'k--', 'LineWidth', 1.5, ...
                    'Color', 'k', 'DisplayName', 'Initial Region');
            end

            % 创建初始散点图
            current_stress = Particle.particle_stress(:,1);
            obj.h_scatter = scatter(obj.h_ax, Particle.particles_coord(:,1), Particle.particles_coord(:,2), ...
                20, current_stress, 'filled', 'DisplayName', 'Particles');

            % 设置坐标轴和颜色映射
            axis(obj.h_ax, 'equal');
            xlim(obj.h_ax, obj.grid_limits(1:2));
            ylim(obj.h_ax, obj.grid_limits(3:4));
            PlotConfig.apply_colormap(obj.h_ax);
            colorbar(obj.h_ax);
            box(obj.h_ax, 'on');

            % 添加完整图例
            obj = obj.update_legend();

            obj.is_initialized = true;
        end

        %% # 更新动画
        function obj = update_animation(obj, Grid, Particle, title_text)
            % update_animation - 更新实时动画
            %
            % 语法:
            %   obj = obj.update_animation(Grid, Particle, title_text)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   title_text - 标题文本
            %
            % 输出参数:
            %   obj - 更新后的RealtimeAnimationManager对象

            if ~obj.is_initialized
                warning('动画管理器未初始化，请先调用initialize_animation方法');
                return;
            end

            % 更新散点图数据
            current_stress = Particle.particle_stress(:,1);
            if isempty(obj.h_scatter) || ~isvalid(obj.h_scatter)
                % 重新创建散点图
                obj.h_scatter = scatter(Particle.particles_coord(:,1), Particle.particles_coord(:,2), ...
                    20, current_stress, 'filled', 'DisplayName', 'Particles');
            else
                % 更新现有散点图
                obj.h_scatter.XData = Particle.particles_coord(:,1);
                obj.h_scatter.YData = Particle.particles_coord(:,2);
                obj.h_scatter.CData = current_stress;
            end

            % 更新标题
            title(obj.h_ax, title_text, 'FontSize', 14);

            % 强制刷新显示
            drawnow;
        end

        %% # 更新图例
        function obj = update_legend(obj)
            % update_legend - 更新图例显示
            %
            % 语法:
            %   obj = obj.update_legend()
            %
            % 输出参数:
            %   obj - 更新后的RealtimeAnimationManager对象

            legend_entries = {};
            legend_handles = [];

            % 添加边界条件图例
            if ~isempty(obj.h_boundary)
                for i = 1:length(obj.h_boundary)
                    if isvalid(obj.h_boundary(i))
                        legend_handles(end+1) = obj.h_boundary(i);
                        switch obj.h_boundary(i).DisplayName
                            case 'Fixed XY'
                                legend_entries{end+1} = 'Fixed XY';
                            case 'Fixed X'
                                legend_entries{end+1} = 'Fixed X';
                            case 'Fixed Y'
                                legend_entries{end+1} = 'Fixed Y';
                            otherwise
                                legend_entries{end+1} = 'Boundary';
                        end
                    end
                end
            end

            % 添加质点图例
            if ~isempty(obj.h_scatter) && isvalid(obj.h_scatter)
                legend_handles(end+1) = obj.h_scatter;
                legend_entries{end+1} = 'Particles';
            end

            % 添加初始区域图例
            if ~isempty(obj.h_initial) && isvalid(obj.h_initial)
                legend_handles(end+1) = obj.h_initial;
                legend_entries{end+1} = 'Initial Region';
            end

            % 添加图例
            if ~isempty(legend_handles)
                legend(legend_handles, legend_entries, 'Location', 'best', 'AutoUpdate', 'off');
            end
        end

        %% # 关闭动画
        function obj = close_animation(obj)
            % close_animation - 关闭动画显示
            %
            % 语法:
            %   obj = obj.close_animation()
            %
            % 输出参数:
            %   obj - 更新后的RealtimeAnimationManager对象

            if ~isempty(obj.h_fig) && isvalid(obj.h_fig)
                close(obj.h_fig);
            end

            % 重置所有句柄
            obj.h_fig = [];
            obj.h_ax = [];
            obj.h_scatter = [];
            obj.h_initial = [];
            obj.h_boundary = [];
            obj.is_initialized = false;
        end

        %% # 检查动画状态
        function status = check_animation_status(obj)
            % check_animation_status - 检查动画状态
            %
            % 语法:
            %   status = obj.check_animation_status()
            %
            % 输出参数:
            %   status - 状态结构体，包含以下字段:
            %       is_initialized - 是否已初始化
            %       is_valid - 图窗是否有效
            %       has_scatter - 是否有散点图
            %       has_boundary - 是否有边界条件
            %       has_initial_region - 是否有初始区域

            status.is_initialized = obj.is_initialized;
            status.is_valid = ~isempty(obj.h_fig) && isvalid(obj.h_fig);
            status.has_scatter = ~isempty(obj.h_scatter) && isvalid(obj.h_scatter);
            status.has_boundary = ~isempty(obj.h_boundary) && all(arrayfun(@(x) isvalid(x), obj.h_boundary));
            status.has_initial_region = ~isempty(obj.h_initial) && isvalid(obj.h_initial);
        end
    end
end