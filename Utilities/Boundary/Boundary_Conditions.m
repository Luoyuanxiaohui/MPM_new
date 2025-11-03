classdef Boundary_Conditions
    %% # 边界条件类 - 处理各种边界条件
    methods (Static)
        %% # 预计算边界节点索引方法
        function Grid = precompute_boundary_indices(Grid, bound_thickness)
            % precompute_boundary_indices - 预计算边界节点索引
            %
            % 语法:
            %   Grid = Boundary_Conditions.precompute_boundary_indices(Grid)
            %   Grid = Boundary_Conditions.precompute_boundary_indices(Grid, bound_thickness)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   bound_thickness - 边界厚度（网格单元数，默认3）(可选)
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %
            % 说明:
            %   预计算左、右、上、下边界的节点索引，用于高效边界条件处理
            
            if nargin < 2
                bound_thickness = 3;  % 默认边界厚度
            end
            
            Grid.boundary_node_indices = struct();
            
            % 左边界
            left_indices = find(Grid.grid_nodes(:,1) <= Grid.grid_limits(1) + bound_thickness * Grid.grid_size(1));
            Grid.boundary_node_indices.left = left_indices;
            
            % 右边界
            right_indices = find(Grid.grid_nodes(:,1) >= Grid.grid_limits(2) - bound_thickness * Grid.grid_size(1));
            Grid.boundary_node_indices.right = right_indices;
            
            % 下边界
            bottom_indices = find(Grid.grid_nodes(:,2) <= Grid.grid_limits(3) + bound_thickness * Grid.grid_size(2));
            Grid.boundary_node_indices.bottom = bottom_indices;
            
            % 上边界
            top_indices = find(Grid.grid_nodes(:,2) >= Grid.grid_limits(4) - bound_thickness * Grid.grid_size(2));
            Grid.boundary_node_indices.top = top_indices;
            
            fprintf('预计算边界节点完成: 左边界 %d 节点, 右边界 %d 节点, 下边界 %d 节点, 上边界 %d 节点\n', ...
                length(left_indices), length(right_indices), length(bottom_indices), length(top_indices));
        end

        %% # 设置边界条件方法
        function Grid = set_boundary(Grid, boundary_type, fixed_dof, values, boundary_coords)
            % set_boundary - 设置边界条件
            %
            % 语法:
            %   Grid = Boundary_Conditions.set_boundary(Grid, boundary_type, fixed_dof, values, boundary_coords)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   boundary_type - 边界类型 ('left', 'right', 'top', 'bottom')
            %   fixed_dof - 固定自由度 [fix_x, fix_y]
            %   values - 固定值 [vx_value, vy_value]
            %   boundary_coords - 边界应用区域 [xmin, xmax, ymin, ymax]
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %
            % 说明:
            %   在指定边界区域设置固定速度边界条件，使用精确的网格节点索引

            tolerance = Grid.grid_size(1) * 0.01;  % 减小容差，更精确地找到边界节点

            switch boundary_type
                case 'left'
                    target_x = boundary_coords(1);
                    nodes = find(abs(Grid.grid_nodes(:,1) - target_x) < tolerance & ...
                        Grid.grid_nodes(:,2) >= boundary_coords(3) & ...
                        Grid.grid_nodes(:,2) <= boundary_coords(4));

                case 'right'
                    target_x = boundary_coords(2);
                    nodes = find(abs(Grid.grid_nodes(:,1) - target_x) < tolerance & ...
                        Grid.grid_nodes(:,2) >= boundary_coords(3) & ...
                        Grid.grid_nodes(:,2) <= boundary_coords(4));

                case 'top'
                    target_y = boundary_coords(4);
                    nodes = find(abs(Grid.grid_nodes(:,2) - target_y) < tolerance & ...
                        Grid.grid_nodes(:,1) >= boundary_coords(1) & ...
                        Grid.grid_nodes(:,1) <= boundary_coords(2));

                case 'bottom'
                    target_y = boundary_coords(3);
                    nodes = find(abs(Grid.grid_nodes(:,2) - target_y) < tolerance & ...
                        Grid.grid_nodes(:,1) >= boundary_coords(1) & ...
                        Grid.grid_nodes(:,1) <= boundary_coords(2));
            end
            
            % 输出调试信息
            fprintf('设置边界条件: %s, 找到 %d 个节点 (目标区域: [%.1f,%.1f,%.1f,%.1f])\n', ...
                boundary_type, length(nodes), boundary_coords(1), boundary_coords(2), ...
                boundary_coords(3), boundary_coords(4));

            % 应用边界条件 - 参考代码格式
            if fixed_dof(1)
                % 直接存储节点索引和固定值 [节点索引, 固定值]
                for k = 1:length(nodes)
                    node_idx = nodes(k);
                    Grid.Fixed_Vx = [Grid.Fixed_Vx; node_idx, values(1)];
                end
            end

            if fixed_dof(2)
                % 直接存储节点索引和固定值 [节点索引, 固定值]
                for k = 1:length(nodes)
                    node_idx = nodes(k);
                    Grid.Fixed_Vy = [Grid.Fixed_Vy; node_idx, values(2)];
                end
            end
        end

        %% # 应用边界条件方法
        function Grid = apply_boundary_conditions(Grid, boundary_type)
            % apply_boundary_conditions - 应用边界条件到网格节点
            %
            % 语法:
            %   Grid = Boundary_Conditions.apply_boundary_conditions(Grid, boundary_type)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   boundary_type - 边界类型 ('bounce' - 反弹边界, 'fixed' - 固定边界)
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %
            % 说明:
            %   应用指定的边界条件类型到网格节点

            % 首先应用Grid中设置的固定边界条件
            Grid = Boundary_Conditions.apply_fixed_velocity_boundary(Grid);
            
            % 然后应用指定的边界类型
            switch boundary_type
                case 'bounce'
                    Grid = Boundary_Conditions.apply_bounce_boundary(Grid);
                case 'fixed'
                    Grid = Boundary_Conditions.apply_fixed_boundary(Grid);
                otherwise
                    warning('未知边界类型: %s，使用默认反弹边界', boundary_type);
                    Grid = Boundary_Conditions.apply_bounce_boundary(Grid);
            end
        end

        %% # 应用反弹边界条件
        function Grid = apply_bounce_boundary(Grid)
            % apply_bounce_boundary - 应用反弹边界条件
            %
            % 语法:
            %   Grid = Boundary_Conditions.apply_bounce_boundary(Grid)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %
            % 说明:
            %   使用Grid预计算的边界节点索引应用反弹边界条件

            % 检查边界节点索引是否已计算
            if isempty(Grid.boundary_node_indices) || ~isfield(Grid.boundary_node_indices, 'left')
                % 如果没有预计算边界索引，使用传统方法
                Grid = Boundary_Conditions.apply_bounce_boundary_legacy(Grid);
                return;
            end

            % 使用预计算的边界节点索引应用反弹边界条件
            % 左边界 - 防止向左运动
            left_vel_negative = Grid.grid_velocity(Grid.boundary_node_indices.left, 1) < 0;
            Grid.grid_velocity(Grid.boundary_node_indices.left(left_vel_negative), 1) = 0;
            Grid.grid_momentum(Grid.boundary_node_indices.left(left_vel_negative), 1) = 0;

            % 右边界 - 防止向右运动
            right_vel_positive = Grid.grid_velocity(Grid.boundary_node_indices.right, 1) > 0;
            Grid.grid_velocity(Grid.boundary_node_indices.right(right_vel_positive), 1) = 0;
            Grid.grid_momentum(Grid.boundary_node_indices.right(right_vel_positive), 1) = 0;

            % 下边界 - 防止向下运动
            bottom_vel_negative = Grid.grid_velocity(Grid.boundary_node_indices.bottom, 2) < 0;
            Grid.grid_velocity(Grid.boundary_node_indices.bottom(bottom_vel_negative), 2) = 0;
            Grid.grid_momentum(Grid.boundary_node_indices.bottom(bottom_vel_negative), 2) = 0;

            % 上边界 - 防止向上运动
            top_vel_positive = Grid.grid_velocity(Grid.boundary_node_indices.top, 2) > 0;
            Grid.grid_velocity(Grid.boundary_node_indices.top(top_vel_positive), 2) = 0;
            Grid.grid_momentum(Grid.boundary_node_indices.top(top_vel_positive), 2) = 0;
        end

        %% # 传统反弹边界条件方法（兼容性）
        function Grid = apply_bounce_boundary_legacy(Grid)
            % apply_bounce_boundary_legacy - 传统反弹边界条件方法
            %
            % 语法:
            %   Grid = Boundary_Conditions.apply_bounce_boundary_legacy(Grid)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %
            % 说明:
            %   当预计算边界索引不可用时使用的传统反弹边界条件方法

            % 获取网格参数
            gridnum_x = Grid.gridnum_x;
            gridnum_y = Grid.gridnum_y;
            grid_node_num = Grid.grid_node_num;

            % 处理左边界 (x = 0)
            for j = 0:gridnum_y
                node_idx = j + 1; % x=0, y=j
                if node_idx <= grid_node_num
                    if Grid.grid_velocity(node_idx, 1) < 0
                        Grid.grid_velocity(node_idx, 1) = 0;
                    end
                end
            end

            % 处理右边界 (x = gridnum_x)
            for j = 0:gridnum_y
                node_idx = gridnum_x * (gridnum_y + 1) + j + 1;
                if node_idx <= grid_node_num
                    if Grid.grid_velocity(node_idx, 1) > 0
                        Grid.grid_velocity(node_idx, 1) = 0;
                    end
                end
            end

            % 处理下边界 (y = 0)
            for i = 0:gridnum_x
                node_idx = i * (gridnum_y + 1) + 1;
                if node_idx <= grid_node_num
                    if Grid.grid_velocity(node_idx, 2) < 0
                        Grid.grid_velocity(node_idx, 2) = 0;
                    end
                end
            end

            % 处理上边界 (y = gridnum_y)
            for i = 0:gridnum_x
                node_idx = i * (gridnum_y + 1) + gridnum_y + 1;
                if node_idx <= grid_node_num
                    if Grid.grid_velocity(node_idx, 2) > 0
                        Grid.grid_velocity(node_idx, 2) = 0;
                    end
                end
            end
        end

        %% # 应用固定边界条件
        function Grid = apply_fixed_boundary(Grid)
            % apply_fixed_boundary - 应用固定边界条件
            %
            % 语法:
            %   Grid = Boundary_Conditions.apply_fixed_boundary(Grid)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %
            % 说明:
            %   使用Grid预计算的边界节点索引应用固定边界条件

            % 检查边界节点索引是否已计算
            if isempty(Grid.boundary_node_indices) || ~isfield(Grid.boundary_node_indices, 'left')
                % 如果没有预计算边界索引，使用传统方法
                Grid = Boundary_Conditions.apply_fixed_boundary_legacy(Grid);
                return;
            end

            % 使用预计算的边界节点索引应用固定边界条件
            % 将所有边界节点的速度固定为零
            all_boundary_nodes = unique([Grid.boundary_node_indices.left;
                                        Grid.boundary_node_indices.right;
                                        Grid.boundary_node_indices.bottom;
                                        Grid.boundary_node_indices.top]);
            
            Grid.grid_velocity(all_boundary_nodes, :) = 0;
            Grid.grid_momentum(all_boundary_nodes, :) = 0;
        end

        %% # 传统固定边界条件方法（兼容性）
        function Grid = apply_fixed_boundary_legacy(Grid)
            % apply_fixed_boundary_legacy - 传统固定边界条件方法
            %
            % 语法:
            %   Grid = Boundary_Conditions.apply_fixed_boundary_legacy(Grid)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %
            % 说明:
            %   当预计算边界索引不可用时使用的传统固定边界条件方法

            % 获取网格参数
            gridnum_x = Grid.gridnum_x;
            gridnum_y = Grid.gridnum_y;
            grid_node_num = Grid.grid_node_num;

            % 处理左边界 (x = 0)
            for j = 0:gridnum_y
                node_idx = j + 1; % x=0, y=j
                if node_idx <= grid_node_num
                    Grid.grid_velocity(node_idx, :) = [0, 0];
                end
            end

            % 处理右边界 (x = gridnum_x)
            for j = 0:gridnum_y
                node_idx = gridnum_x * (gridnum_y + 1) + j + 1;
                if node_idx <= grid_node_num
                    Grid.grid_velocity(node_idx, :) = [0, 0];
                end
            end

            % 处理下边界 (y = 0)
            for i = 0:gridnum_x
                node_idx = i * (gridnum_y + 1) + 1;
                if node_idx <= grid_node_num
                    Grid.grid_velocity(node_idx, :) = [0, 0];
                end
            end

            % 处理上边界 (y = gridnum_y)
            for i = 0:gridnum_x
                node_idx = i * (gridnum_y + 1) + gridnum_y + 1;
                if node_idx <= grid_node_num
                    Grid.grid_velocity(node_idx, :) = [0, 0];
                end
            end
        end
        
        %% # 在P2G阶段应用固定边界条件
        function Grid = apply_fixed_boundary_P2G(Grid, dtime)
            % apply_fixed_boundary_P2G - 在P2G阶段应用固定边界条件
            %
            % 语法:
            %   Grid = Boundary_Conditions.apply_fixed_boundary_P2G(Grid, dtime)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   dtime - 时间步长
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %
            % 说明:
            %   在P2G映射阶段应用固定边界条件，直接设置位移增量（参考代码做法）

            % x方向固定边界
            if ~isempty(Grid.Fixed_Vx) && size(Grid.Fixed_Vx, 1) > 1
                for k = 1:size(Grid.Fixed_Vx, 1)
                    node_idx = Grid.Fixed_Vx(k, 1);
                    fixed_value = Grid.Fixed_Vx(k, 2);
                    if node_idx <= Grid.grid_node_num
                        % 设置位移增量而不是速度 - 参考代码做法
                        Grid.grid_displacement(node_idx, 1) = fixed_value * dtime;
                    end
                end
            end

            % y方向固定边界
            if ~isempty(Grid.Fixed_Vy) && size(Grid.Fixed_Vy, 1) > 1
                for k = 1:size(Grid.Fixed_Vy, 1)
                    node_idx = Grid.Fixed_Vy(k, 1);
                    fixed_value = Grid.Fixed_Vy(k, 2);
                    if node_idx <= Grid.grid_node_num
                        % 设置位移增量而不是速度 - 参考代码做法
                        Grid.grid_displacement(node_idx, 2) = fixed_value * dtime;
                    end
                end
            end
        end
        
        %% # 应用固定速度边界条件
        function Grid = apply_fixed_velocity_boundary(Grid)
            % apply_fixed_velocity_boundary - 应用固定速度边界条件
            %
            % 语法:
            %   Grid = Boundary_Conditions.apply_fixed_velocity_boundary(Grid)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %
            % 说明:
            %   应用Grid中设置的固定速度边界条件
            
            % 应用x方向固定边界
            if ~isempty(Grid.Fixed_Vx) && size(Grid.Fixed_Vx, 1) > 1
                for k = 1:size(Grid.Fixed_Vx, 1)
                    node_idx = Grid.Fixed_Vx(k, 1);
                    fixed_value = Grid.Fixed_Vx(k, 2);
                    if node_idx <= Grid.grid_node_num
                        Grid.grid_velocity(node_idx, 1) = fixed_value;
                        Grid.grid_momentum(node_idx, 1) = Grid.grid_mass(node_idx) * fixed_value;
                    end
                end
            end
            
            % 应用y方向固定边界
            if ~isempty(Grid.Fixed_Vy) && size(Grid.Fixed_Vy, 1) > 1
                for k = 1:size(Grid.Fixed_Vy, 1)
                    node_idx = Grid.Fixed_Vy(k, 1);
                    fixed_value = Grid.Fixed_Vy(k, 2);
                    if node_idx <= Grid.grid_node_num
                        Grid.grid_velocity(node_idx, 2) = fixed_value;
                        Grid.grid_momentum(node_idx, 2) = Grid.grid_mass(node_idx) * fixed_value;
                    end
                end
            end
        end

        %% # 检查边界节点
        function is_boundary = is_boundary_node(Grid, node_idx)
            % is_boundary_node - 检查节点是否为边界节点
            %
            % 语法:
            %   is_boundary = Boundary_Conditions.is_boundary_node(Grid, node_idx)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   node_idx - 节点索引
            %
            % 输出参数:
            %   is_boundary - 是否为边界节点 (true/false)
            %
            % 说明:
            %   检查指定节点是否为边界节点

            gridnum_x = Grid.gridnum_x;
            gridnum_y = Grid.gridnum_y;

            % 计算节点的x,y坐标
            y = mod(node_idx - 1, gridnum_y + 1);
            x = floor((node_idx - 1) / (gridnum_y + 1));

            % 检查是否为边界节点
            is_boundary = (x == 0) || (x == gridnum_x) || (y == 0) || (y == gridnum_y);
        end

        %% # 获取边界节点索引
        function boundary_indices = get_boundary_indices(Grid)
            % get_boundary_indices - 获取所有边界节点的索引
            %
            % 语法:
            %   boundary_indices = Boundary_Conditions.get_boundary_indices(Grid)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %
            % 输出参数:
            %   boundary_indices - 边界节点索引数组
            %
            % 说明:
            %   获取所有边界节点的索引

            gridnum_x = Grid.gridnum_x;
            gridnum_y = Grid.gridnum_y;
            grid_node_num = Grid.grid_node_num;

            boundary_indices = [];

            % 左边界 (x = 0)
            for j = 0:gridnum_y
                node_idx = j + 1;
                if node_idx <= grid_node_num
                    boundary_indices = [boundary_indices, node_idx];
                end
            end

            % 右边界 (x = gridnum_x)
            for j = 0:gridnum_y
                node_idx = gridnum_x * (gridnum_y + 1) + j + 1;
                if node_idx <= grid_node_num
                    boundary_indices = [boundary_indices, node_idx];
                end
            end

            % 下边界 (y = 0)
            for i = 1:gridnum_x-1
                node_idx = i * (gridnum_y + 1) + 1;
                if node_idx <= grid_node_num
                    boundary_indices = [boundary_indices, node_idx];
                end
            end

            % 上边界 (y = gridnum_y)
            for i = 1:gridnum_x-1
                node_idx = i * (gridnum_y + 1) + gridnum_y + 1;
                if node_idx <= grid_node_num
                    boundary_indices = [boundary_indices, node_idx];
                end
            end

            % 去重并排序
            boundary_indices = unique(boundary_indices);
        end
    end
end