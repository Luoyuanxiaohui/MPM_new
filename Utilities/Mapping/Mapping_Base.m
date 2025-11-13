% 映射策略基类
% 提供映射策略的统一接口和基础功能
% 消除重复的边界检查代码
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================

classdef (Abstract) Mapping_Base
    %% # 映射策略基类 - 提供统一的映射接口

    methods (Static)
        %% # 检查节点索引是否有效 (统一实现)
        function [is_valid, index_whole] = check_node_validity(Grid, base, offset)
            % check_node_validity - 检查节点索引是否在有效范围内
            %
            % 语法:
            %   [is_valid, index_whole] = Mapping_Base.check_node_validity(Grid, base, offset)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   base - 基节点索引 [i, j]
            %   offset - 偏移量 [di, dj]
            %
            % 输出参数:
            %   is_valid - 是否有效 (true/false)
            %   index_whole - 全局节点索引
            %
            % 说明:
            %   消除重复的边界检查代码，提高代码复用性

            index = base + offset;

            % 检查边界条件
            if all(index >= 0) && index(1) <= Grid.gridnum_x && index(2) <= Grid.gridnum_y
                index_whole = index(1) * (Grid.gridnum_y + 1) + index(2) + 1;
                if index_whole <= Grid.grid_node_num
                    is_valid = true;
                    return;
                end
            end

            is_valid = false;
            index_whole = 0;
        end

        %% # 获取映射策略信息 (默认实现)
        function info = get_mapping_info()
            % get_mapping_info - 获取映射策略信息
            %
            % 语法:
            %   info = Mapping_Base.get_mapping_info()
            %
            % 输出参数:
            %   info - 映射策略信息结构体

            info = struct();
            info.type_name = 'base';
            info.description = '映射策略基类';
            info.algorithm = '未指定';
            info.accuracy = '未指定';
            info.stability = '未指定';
            info.implementation = '抽象类';
        end

        %% # 验证映射参数
        function is_valid = validate_mapping_parameters(Grid, Particle, weight_table, weight_gradient_table)
            % validate_mapping_parameters - 验证映射参数是否有效
            %
            % 语法:
            %   is_valid = Mapping_Base.validate_mapping_parameters(Grid, Particle, weight_table, weight_gradient_table)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   weight_table - 形函数权重表
            %   weight_gradient_table - 形函数梯度表
            %
            % 输出参数:
            %   is_valid - 是否有效 (true/false)

            is_valid = true;

            % 验证Grid对象
            if isempty(Grid) || ~isa(Grid, 'Grid_2D')
                warning('Grid对象无效');
                is_valid = false;
            end

            % 验证Particle对象
            if isempty(Particle) || ~isa(Particle, 'Particle_2D')
                warning('Particle对象无效');
                is_valid = false;
            end

            % 验证权重表
            if isempty(weight_table) || ~ismatrix(weight_table)
                warning('权重表无效');
                is_valid = false;
            end

            % 验证梯度表
            if isempty(weight_gradient_table) || ndims(weight_gradient_table) ~= 3
                warning('梯度表无效');
                is_valid = false;
            end
        end

        %% # 预计算形状函数偏移范围
        function offset_range = precompute_offset_range(shape_func)
            % precompute_offset_range - 预计算形状函数偏移范围
            %
            % 语法:
            %   offset_range = Mapping_Base.precompute_offset_range(shape_func)
            %
            % 输入参数:
            %   shape_func - 形状函数对象
            %
            % 输出参数:
            %   offset_range - 偏移范围

            [offset_start, offset_end] = shape_func.get_offset_range();
            offset_range = offset_start:offset_end;
        end
        
        %% # 预计算有效节点方法
        function [actual_indices, actual_weights, actual_gradients, valid_count] = precompute_valid_nodes(Grid, base, weight_table, weight_gradient_table, max_support_nodes, offset_range, p)
            % precompute_valid_nodes - 预计算有效节点索引、权重和梯度
            %
            % 语法:
            %   [actual_indices, actual_weights, actual_gradients, valid_count] = Mapping_Base.precompute_valid_nodes(Grid, base, weight_table, weight_gradient_table, max_support_nodes, offset_range, p)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   base - 基节点坐标
            %   weight_table - 形函数权重表
            %   weight_gradient_table - 形函数梯度表
            %   max_support_nodes - 最大支持节点数
            %   offset_range - 偏移范围
            %   p - 质点索引
            %
            % 输出参数:
            %   actual_indices - 实际有效节点索引
            %   actual_weights - 实际有效节点权重
            %   actual_gradients - 实际有效节点梯度
            %   valid_count - 有效节点数量
            
            % 预分配固定大小数组，避免动态增长
            valid_indices = zeros(max_support_nodes, 1);
            valid_weights = zeros(max_support_nodes, 1);
            valid_gradients = zeros(max_support_nodes, 2);
            valid_count = 0;

            idx = 1;
            for i = offset_range
                for j = offset_range
                    offset = [i, j] - 1;  % 根据存档版本，偏移需要减1
                    weight = weight_table(p, idx);
                    % 最优直接索引方式：直接访问梯度分量
                    grad_x = weight_gradient_table(p, idx, 1);  % 直接访问x分量
                    grad_y = weight_gradient_table(p, idx, 2);  % 直接访问y分量
                    grad_weight = [grad_x, grad_y];             % 构建梯度向量

                    % 使用基类方法检查节点有效性
                    [is_valid, index_whole] = Mapping_Base.check_node_validity(Grid, base, offset);

                    if is_valid
                        valid_count = valid_count + 1;
                        valid_indices(valid_count) = index_whole;
                        valid_weights(valid_count) = weight;
                        valid_gradients(valid_count, :) = grad_weight;
                    end
                    idx = idx + 1;
                end
            end

            % 提取实际有效的节点数据
            if valid_count > 0
                actual_indices = valid_indices(1:valid_count);
                actual_weights = valid_weights(1:valid_count);
                actual_gradients = valid_gradients(1:valid_count, :);
            else
                actual_indices = [];
                actual_weights = [];
                actual_gradients = [];
            end
        end
    end

    methods (Abstract)
        %% # P2G映射方法 (抽象方法)
        [Grid, performance_time] = particle_to_grid(obj, Grid, Particle, weight_table, weight_gradient_table, base_all, gravity, dtime, shape_func)
        % particle_to_grid - 实现质点到网格的映射
        %
        % 语法:
        %   [Grid, performance_time] = obj.particle_to_grid(Grid, Particle, weight_table, weight_gradient_table, base_all, gravity, dtime, shape_func)
        %
        % 输入参数:
        %   Grid - Grid_2D对象
        %   Particle - Particle_2D对象
        %   weight_table - 形函数权重表
        %   weight_gradient_table - 形函数梯度表
        %   base_all - 所有质点的基节点索引
        %   gravity - 重力加速度向量
        %   dtime - 时间步长
        %   shape_func - 形状函数对象
        %
        % 输出参数:
        %   Grid - 更新后的Grid_2D对象
        %   performance_time - 计算时间

        %% # G2P映射方法 (抽象方法)
        [Particle, performance_time] = grid_to_particle(obj, Grid, Particle, weight_table, weight_gradient_table, base_all, Xp_all, dtime, shape_func)
        % grid_to_particle - 实现网格到质点的映射
        %
        % 语法:
        %   [Particle, performance_time] = obj.grid_to_particle(Grid, Particle, weight_table, weight_gradient_table, base_all, Xp_all, dtime, shape_func)
        %
        % 输入参数:
        %   Grid - Grid_2D对象
        %   Particle - Particle_2D对象
        %   weight_table - 形函数权重表
        %   weight_gradient_table - 形函数梯度表
        %   base_all - 所有质点的基节点索引
        %   Xp_all - 所有质点的相对坐标
        %   dtime - 时间步长
        %   shape_func - 形状函数对象
        %
        % 输出参数:
        %   Particle - 更新后的Particle_2D对象
        %   performance_time - 计算时间
    end
end