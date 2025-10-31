classdef Grid_2D
    %% # 二维网格类 - 网格节点管理和边界条件处理
    properties (SetAccess = public, GetAccess = public)
        % 基本几何信息
        grid_size = [];        % 网格尺寸 [dx, dy]
        grid_limits = [];      % 网格区域 [xmin, xmax, ymin, ymax]
        gridnum_x = [];        % x方向网格数量
        gridnum_y = [];        % y方向网格数量
        grid_node_num = [];    % 总网格节点数
        grid_nodes = [];       % 网格节点坐标

        % 网格物理量
        grid_mass = [];        % 网格节点质量
        grid_velocity = [];    % 网格节点速度
        grid_momentum = [];    % 网格节点动量
        grid_force = [];       % 网格节点力

        % 网格力分量（分别存储）
        grid_internal_force = [];      % 网格节点内力（来自应力）
        grid_external_force = [];      % 网格节点外力（重力、边界力等）


        % 边界条件
        Fixed_Vx = [];         % x方向固定边界 [节点索引, 固定值]
        Fixed_Vy = [];         % y方向固定边界 [节点索引, 固定值]
        boundary_node_indices = []; % 边界节点索引

        % 人工阻尼参数
        damping_coefficient = 0.0;    % 人工阻尼系数

    end

    methods
        %% # 构造函数
        function obj = Grid_2D(grid_size, grid_limits)
            % 独立构造函数 - 基于网格尺寸和区域
            % 输入:
            %   grid_size: [dx, dy] 网格尺寸
            %   grid_limits: [xmin, xmax, ymin, ymax] 网格区域

            if nargin == 0
                % 默认参数
                grid_size = [0.5, 0.5];
                grid_limits = [0, 10, 0, 10];
            end

            % 设置网格参数
            obj.grid_size = grid_size;
            obj.grid_limits = grid_limits;

            % 设置阻尼参数
            obj.damping_coefficient = 0.0;  % 默认无阻尼

            % 初始化网格
            obj = obj.initial_grid();
        end

        %% # 初始化网格方法
        function obj = initial_grid(obj)
            % 初始化网格几何和物理量

            % 计算网格数量
            obj.gridnum_x = floor((obj.grid_limits(2)-obj.grid_limits(1))/obj.grid_size(1));
            obj.gridnum_y = floor((obj.grid_limits(4)-obj.grid_limits(3))/obj.grid_size(2));

            % 总网格节点数
            obj.grid_node_num = (obj.gridnum_x+1)*(obj.gridnum_y+1);

            % 生成网格节点坐标
            [X,Y] = meshgrid(obj.grid_limits(1):obj.grid_size(1):obj.grid_limits(1)+obj.grid_size(1)*obj.gridnum_x, ...
                obj.grid_limits(3):obj.grid_size(2):obj.grid_limits(3)+obj.grid_size(2)*obj.gridnum_y);
            obj.grid_nodes = [X(:), Y(:)];

            % 初始化网格物理量
            obj.grid_mass = zeros(obj.grid_node_num, 1, 'double');
            obj.grid_velocity = zeros(obj.grid_node_num, 2, 'double');
            obj.grid_momentum = zeros(obj.grid_node_num, 2, 'double');
            obj.grid_force = zeros(obj.grid_node_num, 2, 'double');

            obj.grid_internal_force = zeros(obj.grid_node_num, 2, 'double');
            obj.grid_external_force = zeros(obj.grid_node_num, 2, 'double');

            % 边界节点索引将在需要时由Boundary_Conditions类预计算
            obj.boundary_node_indices = [];
        end




        %% # 显示网格方法
        function h = show_grid(obj)
            % 显示网格 - 使用统一配置

            hold on;
            xmin = obj.grid_limits(1);
            ymin = obj.grid_limits(3);

            % 使用统一配置的网格参数
            grid_color = PlotConfig.get_grid_color();
            grid_line_width = PlotConfig.get_grid_line_width();
            grid_alpha = PlotConfig.get_grid_alpha();

            for i = 0:obj.gridnum_x
                x = xmin + i * obj.grid_size(1);
                h=plot([x, x], [ymin, ymin+obj.gridnum_y*obj.grid_size(2)], '-', ...
                    'Color', grid_color, 'LineWidth', grid_line_width);
                alpha(grid_alpha);
            end
            for j = 0:obj.gridnum_y
                y = ymin + j * obj.grid_size(2);
                h=plot([xmin, xmin+obj.gridnum_x*obj.grid_size(1)], [y, y], '-', ...
                    'Color', grid_color, 'LineWidth', grid_line_width);
                alpha(grid_alpha);
            end

            axis equal;
            xlim(obj.grid_limits(1:2));
            ylim(obj.grid_limits(3:4));
            h.LineWidth = grid_line_width * 2.5; % 稍微加粗显示
            box on;  % 添加边框

            % 使用统一配置的标签
            PlotConfig.add_labels('X', 'Y');
        end

        %% # 显示边界条件方法
        function show_boundary(obj)
            % 显示边界条件 - 使用统一配置
            hold on;

            % 使用统一配置的边界标记参数
            boundary_marker_size = PlotConfig.get_boundary_marker_size();
            boundary_marker_line_width = PlotConfig.get_boundary_marker_line_width();

            % 获取所有边界节点 - 修复空数组问题
            if isempty(obj.Fixed_Vx) && isempty(obj.Fixed_Vy)
                all_boundary_nodes = [];
            elseif isempty(obj.Fixed_Vx)
                all_boundary_nodes = obj.Fixed_Vy(:,1);
            elseif isempty(obj.Fixed_Vy)
                all_boundary_nodes = obj.Fixed_Vx(:,1);
            else
                all_boundary_nodes = unique([obj.Fixed_Vx(:,1); obj.Fixed_Vy(:,1)]);
            end

            for i = 1:length(all_boundary_nodes)
                node_idx = all_boundary_nodes(i);
                x = obj.grid_nodes(node_idx, 1);
                y = obj.grid_nodes(node_idx, 2);

                % 检查该节点在哪些方向被固定
                is_fixed_x = ~isempty(obj.Fixed_Vx) && ismember(node_idx, obj.Fixed_Vx(:,1));
                is_fixed_y = ~isempty(obj.Fixed_Vy) && ismember(node_idx, obj.Fixed_Vy(:,1));

                if is_fixed_x && is_fixed_y
                    % 两个方向都固定 - 使用黑色方块
                    plot(x, y, 'ks', 'MarkerSize', boundary_marker_size, ...
                        'MarkerFaceColor', 'none', 'LineWidth', boundary_marker_line_width);
                elseif is_fixed_x
                    % 只固定x方向 - 使用蓝色右箭头
                    plot(x, y, 'b>', 'MarkerSize', boundary_marker_size, ...
                        'MarkerFaceColor', 'none', 'LineWidth', boundary_marker_line_width);
                elseif is_fixed_y
                    % 只固定y方向 - 使用绿色上箭头
                    plot(x, y, 'g^', 'MarkerSize', boundary_marker_size, ...
                        'MarkerFaceColor', 'none', 'LineWidth', boundary_marker_line_width);
                end
            end

            % 添加图例
            legend_items = [];
            legend_labels = {};

            if ~isempty(all_boundary_nodes)
                % 检查是否有固定XY的节点
                if ~isempty(obj.Fixed_Vx) && ~isempty(obj.Fixed_Vy)
                    xy_fixed = ismember(all_boundary_nodes, obj.Fixed_Vx(:,1)) & ismember(all_boundary_nodes, obj.Fixed_Vy(:,1));
                    if any(xy_fixed)
                        h1 = plot(NaN, NaN, 'ks', 'MarkerSize', boundary_marker_size, ...
                            'MarkerFaceColor', 'none', 'LineWidth', boundary_marker_line_width);
                        legend_items = [legend_items, h1];
                        legend_labels{end+1} = 'Fixed XY';
                    end
                end

                % 检查是否有只固定X的节点
                if ~isempty(obj.Fixed_Vx)
                    x_only_fixed = ismember(all_boundary_nodes, obj.Fixed_Vx(:,1));
                    if ~isempty(obj.Fixed_Vy)
                        x_only_fixed = x_only_fixed & ~ismember(all_boundary_nodes, obj.Fixed_Vy(:,1));
                    end
                    if any(x_only_fixed)
                        h2 = plot(NaN, NaN, 'b>', 'MarkerSize', boundary_marker_size, ...
                            'MarkerFaceColor', 'none', 'LineWidth', boundary_marker_line_width);
                        legend_items = [legend_items, h2];
                        legend_labels{end+1} = 'Fixed X';
                    end
                end

                % 检查是否有只固定Y的节点
                if ~isempty(obj.Fixed_Vy)
                    y_only_fixed = ismember(all_boundary_nodes, obj.Fixed_Vy(:,1));
                    if ~isempty(obj.Fixed_Vx)
                        y_only_fixed = y_only_fixed & ~ismember(all_boundary_nodes, obj.Fixed_Vx(:,1));
                    end
                    if any(y_only_fixed)
                        h3 = plot(NaN, NaN, 'g^', 'MarkerSize', boundary_marker_size, ...
                            'MarkerFaceColor', 'none', 'LineWidth', boundary_marker_line_width);
                        legend_items = [legend_items, h3];
                        legend_labels{end+1} = 'Fixed Y';
                    end
                end

                if ~isempty(legend_items)
                    legend(legend_items, legend_labels, 'Location', 'best', ...
                        'FontSize', PlotConfig.Font.LegendSize, 'Box', 'on');
                end
            end
        end


        %% # 重置网格质量、动量和力方法
        function obj = reset_grid_mass_momentum_force(obj)
            % 重置网格节点的质量、动量和力
            obj.grid_mass(:) = 0;
            obj.grid_velocity(:) = 0;
            obj.grid_momentum(:) = 0;
            obj.grid_force(:) = 0;

            obj.grid_internal_force(:) = 0;
            obj.grid_external_force(:) = 0;
        end

        %% # 应用外力方法
        function obj = apply_external_force(obj, gravity)
            % 应用外力（重力）到网格节点的外部力分量
            for i = 1:obj.grid_node_num
                if obj.grid_mass(i) > 1e-16
                    obj.grid_external_force(i, :) = obj.grid_external_force(i, :) + obj.grid_mass(i) * gravity;
                end
            end
        end


        %% # 更新网格节点速度方法
        function obj = update_grid_velocity(obj, dtime)
            % 动量方程: m_{iI} \ddot{u}_{iI} = f_{iI}^{ext} + f_{iI}^{int} + f_{iI}^{damp}
            % 阻尼力公式: f_{iI}^{damp} = ζ * sign(\dot{u}_{iI}) * |f_{iI}^{ext} + f_{iI}^{int}|
            % 注意: 内力 grid_internal_force 已经包含负号

            for i = 1:obj.grid_node_num
                if obj.grid_mass(i) > 1e-16
                    % 计算净力（外力 + 内力）
                    net_force_x = obj.grid_external_force(i, 1) + obj.grid_internal_force(i, 1);
                    net_force_y = obj.grid_external_force(i, 2) + obj.grid_internal_force(i, 2);

                    % 如果阻尼系数大于0，计算阻尼力
                    if obj.damping_coefficient > 0
                        % 计算阻尼力分量（方向与速度相反）
                        damping_force_x = -obj.damping_coefficient * abs(net_force_x) * sign(obj.grid_velocity(i, 1));
                        damping_force_y = -obj.damping_coefficient * abs(net_force_y) * sign(obj.grid_velocity(i, 2));

                        % 总力 = 净力 + 阻尼力
                        total_force_x = net_force_x + damping_force_x;
                        total_force_y = net_force_y + damping_force_y;
                    else
                        % 无阻尼情况
                        total_force_x = net_force_x;
                        total_force_y = net_force_y;
                    end

                    % 更新总力属性
                    obj.grid_force(i, 1) = total_force_x;
                    obj.grid_force(i, 2) = total_force_y;

                    % 更新速度
                    obj.grid_velocity(i, 1) = obj.grid_momentum(i, 1) / obj.grid_mass(i) + ...
                        total_force_x / obj.grid_mass(i) * dtime;
                    obj.grid_velocity(i, 2) = obj.grid_momentum(i, 2) / obj.grid_mass(i) + ...
                        total_force_y / obj.grid_mass(i) * dtime;
                end
            end
        end

        function obj = set_damping(obj, damping_value)
            % 设置人工阻尼系数
            % 输入: damping_value - 阻尼系数 (0.0-1.0)
            if damping_value < 0 || damping_value > 1
                error('阻尼系数必须在0.0到1.0之间');
            end
            obj.damping_coefficient = damping_value;
        end

    end
end
