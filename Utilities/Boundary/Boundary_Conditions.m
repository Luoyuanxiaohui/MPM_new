% 边界条件类
% 实现MPM方法中的各种边界条件处理
% 包括固定边界、反弹边界、固定速度边界等
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月10日
% ================================================================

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

        %% # 设置位移增量边界条件方法
        function Grid = set_displacement_boundary(Grid, boundary_type, fixed_dof, values, boundary_coords)
            % set_displacement_boundary - 设置位移增量边界条件
            %
            % 语法:
            %   Grid = Boundary_Conditions.set_displacement_boundary(Grid, boundary_type, fixed_dof, values, boundary_coords)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   boundary_type - 边界类型 ('left', 'right', 'top', 'bottom')
            %   fixed_dof - 固定自由度 [fix_x, fix_y]
            %   values - 位移增量值 [dx_value, dy_value]
            %   boundary_coords - 边界应用区域 [xmin, xmax, ymin, ymax]
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %
            % 说明:
            %   在指定边界区域设置固定位移增量边界条件，使用精确的网格节点索引

            tolerance = Grid.grid_size(1) * 0.5;  % 增加容差，确保找到边界节点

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
            fprintf('设置边界条件: %s, 找到 %d 个节点\n', boundary_type, length(nodes));


            % 应用边界条件 - 向量化优化
            if fixed_dof(1)
                % 向量化添加x方向固定边界条件
                new_fixed_vx = [nodes, repmat(values(1), length(nodes), 1)];
                if isempty(Grid.Fixed_Vx)
                    Grid.Fixed_Vx = new_fixed_vx;
                else
                    Grid.Fixed_Vx = [Grid.Fixed_Vx; new_fixed_vx];
                end
            end

            if fixed_dof(2)
                % 向量化添加y方向固定边界条件
                new_fixed_vy = [nodes, repmat(values(2), length(nodes), 1)];
                if isempty(Grid.Fixed_Vy)
                    Grid.Fixed_Vy = new_fixed_vy;
                else
                    Grid.Fixed_Vy = [Grid.Fixed_Vy; new_fixed_vy];
                end
            end
        end

        %% # 设置速度边界条件方法
        function Grid = set_velocity_boundary(Grid, boundary_type, velocity_dof, velocity_values, boundary_coords)
            % set_velocity_boundary - 设置速度边界条件
            %
            % 语法:
            %   Grid = Boundary_Conditions.set_velocity_boundary(Grid, boundary_type, velocity_dof, velocity_values, boundary_coords)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   boundary_type - 边界类型 ('left', 'right', 'top', 'bottom')
            %   velocity_dof - 速度自由度 [vx_enabled, vy_enabled]
            %   velocity_values - 速度值 [vx_value, vy_value]
            %   boundary_coords - 边界应用区域 [xmin, xmax, ymin, ymax]
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %
            % 说明:
            %   在指定边界区域设置固定速度边界条件，使用精确的网格节点索引

            tolerance = Grid.grid_size(1) * 0.5;  % 增加容差，确保找到边界节点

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
            fprintf('设置速度边界条件: %s, 找到 %d 个节点\n', boundary_type, length(nodes));

            % 应用速度边界条件 - 向量化优化
            if velocity_dof(1)
                % 向量化添加x方向速度边界条件
                new_velocity_vx = [nodes, repmat(velocity_values(1), length(nodes), 1)];
                if isempty(Grid.Velocity_Vx)
                    Grid.Velocity_Vx = new_velocity_vx;
                else
                    Grid.Velocity_Vx = [Grid.Velocity_Vx; new_velocity_vx];
                end
            end

            if velocity_dof(2)
                % 向量化添加y方向速度边界条件
                new_velocity_vy = [nodes, repmat(velocity_values(2), length(nodes), 1)];
                if isempty(Grid.Velocity_Vy)
                    Grid.Velocity_Vy = new_velocity_vy;
                else
                    Grid.Velocity_Vy = [Grid.Velocity_Vy; new_velocity_vy];
                end
            end
        end

        %% # 应用位移增量边界条件（向量化优化版本）
        function Grid = apply_displacement_boundary(Grid, dtime)
            % apply_displacement_boundary - 应用位移增量边界条件（向量化优化）
            %
            % 语法:
            %   Grid = Boundary_Conditions.apply_displacement_boundary(Grid)
            %   Grid = Boundary_Conditions.apply_displacement_boundary(Grid, dtime)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   dtime - 时间步长（可选，默认1e-4）
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %
            % 说明:
            %   应用Grid中设置的位移增量边界条件，使用向量化优化

            if nargin < 2
                dtime = 1e-4; % 默认时间步长
            end

            % x方向固定边界 - 向量化优化
            if ~isempty(Grid.Fixed_Vx) && size(Grid.Fixed_Vx, 1) > 1
                valid_indices = Grid.Fixed_Vx(:,1) <= Grid.grid_node_num;
                if any(valid_indices)
                    valid_nodes = Grid.Fixed_Vx(valid_indices, 1);
                    fixed_values = Grid.Fixed_Vx(valid_indices, 2) * dtime;
                    Grid.grid_displacement(valid_nodes, 1) = fixed_values;
                end
            end

            % y方向固定边界 - 向量化优化
            if ~isempty(Grid.Fixed_Vy) && size(Grid.Fixed_Vy, 1) > 1
                valid_indices = Grid.Fixed_Vy(:,1) <= Grid.grid_node_num;
                if any(valid_indices)
                    valid_nodes = Grid.Fixed_Vy(valid_indices, 1);
                    fixed_values = Grid.Fixed_Vy(valid_indices, 2) * dtime;
                    Grid.grid_displacement(valid_nodes, 2) = fixed_values;
                end
            end
        end

        %% # 应用速度边界条件（向量化优化版本）
        function Grid = apply_velocity_boundary(Grid)
            % apply_velocity_boundary - 应用速度边界条件（向量化优化）
            %
            % 语法:
            %   Grid = Boundary_Conditions.apply_velocity_boundary(Grid)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %
            % 说明:
            %   应用Grid中设置的速度边界条件，使用向量化优化

            % x方向速度边界 - 向量化优化
            if ~isempty(Grid.Velocity_Vx) && size(Grid.Velocity_Vx, 1) > 1
                valid_indices = Grid.Velocity_Vx(:,1) <= Grid.grid_node_num;
                if any(valid_indices)
                    valid_nodes = Grid.Velocity_Vx(valid_indices, 1);
                    velocity_values = Grid.Velocity_Vx(valid_indices, 2);
                    Grid.grid_velocity(valid_nodes, 1) = velocity_values;
                    Grid.grid_momentum(valid_nodes, 1) = Grid.grid_mass(valid_nodes) .* velocity_values;
                end
            end

            % y方向速度边界 - 向量化优化
            if ~isempty(Grid.Velocity_Vy) && size(Grid.Velocity_Vy, 1) > 1
                valid_indices = Grid.Velocity_Vy(:,1) <= Grid.grid_node_num;
                if any(valid_indices)
                    valid_nodes = Grid.Velocity_Vy(valid_indices, 1);
                    velocity_values = Grid.Velocity_Vy(valid_indices, 2);
                    Grid.grid_velocity(valid_nodes, 2) = velocity_values;
                    Grid.grid_momentum(valid_nodes, 2) = Grid.grid_mass(valid_nodes) .* velocity_values;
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