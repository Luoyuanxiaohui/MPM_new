% 二维网格类
% 实现二维网格节点管理和边界条件处理
% 基于MPM方法的网格节点物理量管理
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================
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
        grid_displacement = [];      % 网格节点位移增量


        % 网格物理量
        grid_mass = [];            % 网格节点质量
        grid_acceleration = [];    % 网格节点加速度
        grid_velocity = [];        % 网格节点速度
        grid_momentum = [];        % 网格节点动量
        grid_force = [];           % 网格节点力

        % 网格力分量（分别存储）
        grid_internal_force = [];      % 网格节点内力（来自应力）
        grid_external_force = [];      % 网格节点外力（重力、边界力等）


        % 边界条件
        Fixed_Vx = [];         % x方向固定边界 [节点索引, 固定值]
        Fixed_Vy = [];         % y方向固定边界 [节点索引, 固定值]
        Velocity_Vx = [];      % x方向速度边界 [节点索引, 速度值]
        Velocity_Vy = [];      % y方向速度边界 [节点索引, 速度值]
        boundary_node_indices = []; % 边界节点索引

        % 人工阻尼参数
        damping_coefficient = 0.0;    % 人工阻尼系数

    end

    methods
        %% # 构造函数
        function obj = Grid_2D(grid_size, grid_limits)
            % Grid_2D - 二维网格类构造函数
            %
            % 语法:
            %   grid = Grid_2D()
            %   grid = Grid_2D(grid_size, grid_limits)
            %
            % 输入参数:
            %   grid_size - 网格尺寸 [dx, dy] (可选)
            %   grid_limits - 网格区域 [xmin, xmax, ymin, ymax] (可选)
            %
            % 输出参数:
            %   grid - Grid_2D对象
            %
            % 说明:
            %   创建二维网格对象，初始化网格几何和物理量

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
            % initial_grid - 初始化网格几何和物理量
            %
            % 语法:
            %   obj = obj.initial_grid()
            %
            % 输出参数:
            %   obj - 更新后的Grid_2D对象
            %
            % 说明:
            %   计算网格节点坐标，初始化所有物理量数组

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
            obj.grid_acceleration = zeros(obj.grid_node_num, 2, 'double');

            obj.grid_momentum = zeros(obj.grid_node_num, 2, 'double');
            obj.grid_force = zeros(obj.grid_node_num, 2, 'double');

            obj.grid_internal_force = zeros(obj.grid_node_num, 2, 'double');
            obj.grid_external_force = zeros(obj.grid_node_num, 2, 'double');

            obj.grid_displacement = zeros(obj.grid_node_num, 2, 'double');

            % 边界节点索引将在需要时由Boundary_Conditions类预计算
            obj.boundary_node_indices = [];
        end




        %% # 显示网格方法
        function h = show_grid(obj, grid_type, color, line_width)
            % show_grid - 显示网格
            %
            % 语法:
            %   h = obj.show_grid()
            %   h = obj.show_grid(grid_type)
            %   h = obj.show_grid(grid_type, color, line_width)
            %
            % 输入参数:
            %   grid_type - 网格类型 ('background' 或 'projection') (可选)
            %   color - 网格颜色 (可选)
            %   line_width - 线宽 (可选)
            %
            % 输出参数:
            %   h - 图形句柄
            %
            % 说明:
            %   使用统一配置显示网格线，支持背景网格和投影网格

            if nargin < 2
                grid_type = 'background';
            end
            if nargin < 3
                if strcmp(grid_type, 'projection')
                    color = [0.8, 0.2, 0.2];  % 投影网格使用深红色
                else
                    color = PlotConfig.get_grid_color();  % 背景网格使用默认颜色
                end
            end
            if nargin < 4
                if strcmp(grid_type, 'projection')
                    line_width = 1.5;  % 投影网格稍粗
                else
                    line_width = PlotConfig.get_grid_line_width();  % 背景网格使用默认线宽
                end
            end

            hold on;
            xmin = obj.grid_limits(1);
            ymin = obj.grid_limits(3);

            % 绘制所有垂直线 - 禁用legend显示
            x_lines = zeros(2, obj.gridnum_x + 1);
            y_lines = zeros(2, obj.gridnum_x + 1);
            for i = 0:obj.gridnum_x
                x = xmin + i * obj.grid_size(1);
                x_lines(:, i+1) = [x; x];
                y_lines(:, i+1) = [ymin; ymin+obj.gridnum_y*obj.grid_size(2)];
            end
            h1 = plot(x_lines, y_lines, '-', ...
                'Color', color, 'LineWidth', line_width, ...
                'HandleVisibility', 'off'); % 禁用legend显示

            % 绘制所有水平线 - 禁用legend显示
            x_lines_h = zeros(2, obj.gridnum_y + 1);
            y_lines_h = zeros(2, obj.gridnum_y + 1);
            for j = 0:obj.gridnum_y
                y = ymin + j * obj.grid_size(2);
                x_lines_h(:, j+1) = [xmin; xmin+obj.gridnum_x*obj.grid_size(1)];
                y_lines_h(:, j+1) = [y; y];
            end
            h2 = plot(x_lines_h, y_lines_h, '-', ...
                'Color', color, 'LineWidth', line_width, ...
                'HandleVisibility', 'off'); % 禁用legend显示

            axis equal;
            xlim(obj.grid_limits(1:2));
            ylim(obj.grid_limits(3:4));
            set(h1, 'LineWidth', line_width * 2.5); % 稍微加粗显示
            set(h2, 'LineWidth', line_width * 2.5); % 稍微加粗显示
            box on;  % 添加边框

            % 使用统一配置的标签
            PlotConfig.add_labels('X', 'Y');
            
            % 返回第一个句柄
            h = h1;
        end

        %% # 显示边界条件方法
        function h = show_boundary(obj)
            % show_boundary - 显示边界条件
            %
            % 语法:
            %   h = obj.show_boundary()
            %
            % 输出参数:
            %   h - 边界标记句柄数组
            %
            % 说明:
            %   使用统一配置显示边界条件标记，包括固定边界和速度边界
            hold on;

            % 使用统一配置的边界标记参数
            boundary_marker_size = PlotConfig.get_boundary_marker_size();
            boundary_marker_line_width = PlotConfig.get_boundary_marker_line_width();

            % 获取所有边界节点 - 包括固定边界和速度边界
            fixed_nodes = [];
            if ~isempty(obj.Fixed_Vx)
                fixed_nodes = [fixed_nodes; obj.Fixed_Vx(:,1)];
            end
            if ~isempty(obj.Fixed_Vy)
                fixed_nodes = [fixed_nodes; obj.Fixed_Vy(:,1)];
            end
            
            velocity_nodes = [];
            if ~isempty(obj.Velocity_Vx)
                velocity_nodes = [velocity_nodes; obj.Velocity_Vx(:,1)];
            end
            if ~isempty(obj.Velocity_Vy)
                velocity_nodes = [velocity_nodes; obj.Velocity_Vy(:,1)];
            end
            
            all_boundary_nodes = unique([fixed_nodes; velocity_nodes]);

            % 使用单个图形对象绘制所有边界标记
            xy_fixed_x = []; xy_fixed_y = [];
            x_fixed_x = []; x_fixed_y = [];
            y_fixed_x = []; y_fixed_y = [];
            xy_velocity_x = []; xy_velocity_y = [];
            x_velocity_x = []; x_velocity_y = [];
            y_velocity_x = []; y_velocity_y = [];

            for i = 1:length(all_boundary_nodes)
                node_idx = all_boundary_nodes(i);
                x = obj.grid_nodes(node_idx, 1);
                y = obj.grid_nodes(node_idx, 2);

                % 检查该节点在哪些方向被固定
                is_fixed_x = ~isempty(obj.Fixed_Vx) && ismember(node_idx, obj.Fixed_Vx(:,1));
                is_fixed_y = ~isempty(obj.Fixed_Vy) && ismember(node_idx, obj.Fixed_Vy(:,1));
                
                % 检查该节点在哪些方向有速度边界
                is_velocity_x = ~isempty(obj.Velocity_Vx) && ismember(node_idx, obj.Velocity_Vx(:,1));
                is_velocity_y = ~isempty(obj.Velocity_Vy) && ismember(node_idx, obj.Velocity_Vy(:,1));

                % 优先显示速度边界（如果存在）
                if is_velocity_x && is_velocity_y
                    % 两个方向都有速度边界 - 使用红色菱形
                    xy_velocity_x(end+1) = x;
                    xy_velocity_y(end+1) = y;
                elseif is_velocity_x
                    % 只有x方向速度边界 - 使用红色右箭头
                    x_velocity_x(end+1) = x;
                    x_velocity_y(end+1) = y;
                elseif is_velocity_y
                    % 只有y方向速度边界 - 使用红色上箭头
                    y_velocity_x(end+1) = x;
                    y_velocity_y(end+1) = y;
                elseif is_fixed_x && is_fixed_y
                    % 两个方向都固定 - 使用黑色方块
                    xy_fixed_x(end+1) = x;
                    xy_fixed_y(end+1) = y;
                elseif is_fixed_x
                    % 只固定x方向 - 使用蓝色右箭头
                    x_fixed_x(end+1) = x;
                    x_fixed_y(end+1) = y;
                elseif is_fixed_y
                    % 只固定y方向 - 使用绿色上箭头
                    y_fixed_x(end+1) = x;
                    y_fixed_y(end+1) = y;
                end
            end

            % 初始化句柄数组
            h = gobjects(0);

            % 绘制所有速度XY的节点
            if ~isempty(xy_velocity_x)
                h_xy_vel = plot(xy_velocity_x, xy_velocity_y, 'rd', 'MarkerSize', boundary_marker_size, ...
                    'MarkerFaceColor', 'none', 'LineWidth', boundary_marker_line_width, ...
                    'DisplayName', 'Velocity XY');
                h = [h, h_xy_vel];
            end

            % 绘制所有只速度X的节点
            if ~isempty(x_velocity_x)
                h_x_vel = plot(x_velocity_x, x_velocity_y, 'r>', 'MarkerSize', boundary_marker_size, ...
                    'MarkerFaceColor', 'none', 'LineWidth', boundary_marker_line_width, ...
                    'DisplayName', 'Velocity X');
                h = [h, h_x_vel];
            end

            % 绘制所有只速度Y的节点
            if ~isempty(y_velocity_x)
                h_y_vel = plot(y_velocity_x, y_velocity_y, 'r^', 'MarkerSize', boundary_marker_size, ...
                    'MarkerFaceColor', 'none', 'LineWidth', boundary_marker_line_width, ...
                    'DisplayName', 'Velocity Y');
                h = [h, h_y_vel];
            end

            % 绘制所有固定XY的节点
            if ~isempty(xy_fixed_x)
                h_xy = plot(xy_fixed_x, xy_fixed_y, 'ks', 'MarkerSize', boundary_marker_size, ...
                    'MarkerFaceColor', 'none', 'LineWidth', boundary_marker_line_width, ...
                    'DisplayName', 'Fixed XY');
                h = [h, h_xy];
            end

            % 绘制所有只固定X的节点
            if ~isempty(x_fixed_x)
                h_x = plot(x_fixed_x, x_fixed_y, 'b>', 'MarkerSize', boundary_marker_size, ...
                    'MarkerFaceColor', 'none', 'LineWidth', boundary_marker_line_width, ...
                    'DisplayName', 'Fixed X');
                h = [h, h_x];
            end

            % 绘制所有只固定Y的节点
            if ~isempty(y_fixed_x)
                h_y = plot(y_fixed_x, y_fixed_y, 'g^', 'MarkerSize', boundary_marker_size, ...
                    'MarkerFaceColor', 'none', 'LineWidth', boundary_marker_line_width, ...
                    'DisplayName', 'Fixed Y');
                h = [h, h_y];
            end
        end


        %% # 重置网格质量、动量和力方法
        function obj = reset_grid_mass_momentum_force(obj)
            % reset_grid_mass_momentum_force - 重置网格节点的质量、动量和力
            %
            % 语法:
            %   obj = obj.reset_grid_mass_momentum_force()
            %
            % 输出参数:
            %   obj - 更新后的Grid_2D对象
            %
            % 说明:
            %   将网格节点的质量、速度、加速度、动量、力等物理量重置为零
            obj.grid_mass(:) = 0;
            obj.grid_velocity(:) = 0;
            obj.grid_acceleration(:) = 0;

            obj.grid_momentum(:) = 0;
            obj.grid_force(:) = 0;

            obj.grid_internal_force(:) = 0;
            obj.grid_external_force(:) = 0;

            obj.grid_displacement(:) = 0;
        end

        function obj = set_damping(obj, damping_value)
            % set_damping - 设置人工阻尼系数
            %
            % 语法:
            %   obj = obj.set_damping(damping_value)
            %
            % 输入参数:
            %   damping_value - 阻尼系数 (0.0-1.0)
            %
            % 输出参数:
            %   obj - 更新后的Grid_2D对象
            %
            % 说明:
            %   设置网格的人工阻尼系数，用于数值稳定性
            if damping_value < 0 || damping_value > 1
                error('阻尼系数必须在0.0到1.0之间');
            end
            obj.damping_coefficient = damping_value;
        end

        %% # JSON输出方法
        function print_json(obj, json_path, json_name)
            % print_json - 输出网格数据到JSON文件
            %
            % 语法:
            %   obj.print_json()
            %   obj.print_json(json_path)
            %   obj.print_json(json_path, json_name)
            %
            % 输入参数:
            %   json_path - JSON文件路径 (可选，默认为当前目录)
            %   json_name - JSON文件名 (可选，默认为'Grid_2D.json')
            %
            % 说明:
            %   将网格的基本参数输出到JSON文件，用于数据交换和后处理
            if nargin < 2
                json_path = '.\';
            end
            if nargin < 3
                json_name = 'Grid_2D.json';
            end
            
            % 确保路径以分隔符结尾
            if ~isempty(json_path) && json_path(end) ~= filesep
                json_path = [json_path, filesep];
            end
            
            json_file = fullfile(json_path, json_name);
            
            % 创建JSON数据结构
            data = struct();
            data.total_time = 0;  % 总时间（参考代码格式）
            data.dtime = 1e-4;    % 时间步长（参考代码格式）
            data.gravity = [0, -10];  % 重力（参考代码格式）
            data.damping = obj.damping_coefficient;
            data.region = obj.grid_limits;
            data.dxy = obj.grid_size;
            data.Kernel_Type = 'Bspline2';  % 默认核函数类型
            data.Trans_Type = 'APIC';       % 默认传输类型
            data.Fixed_Vx = [-1, -1, -1];   % 固定边界（参考代码格式）
            data.Fixed_Vy = [-1, -1, -1];   % 固定边界（参考代码格式）
            data.dx_ratio = 2;              % 网格比例（参考代码格式）
            
            % 将数据编码为JSON字符串
            json_str = jsonencode(data);
            
            % 写入文件
            fid = fopen(json_file, 'w+');
            if fid == -1
                error('无法创建JSON文件: %s', json_file);
            end
            fwrite(fid, json_str, 'char');
            fclose(fid);
            
            fprintf('网格数据已输出到: %s\n', json_file);
        end

    end
end
