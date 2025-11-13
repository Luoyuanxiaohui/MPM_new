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