classdef ShapeFunction_Base
    %% # 形函数基类 - 定义形函数的通用接口
    % 所有具体的形函数类都应该继承这个基类
    
    properties (Abstract, Constant)
        % 形函数类型名称
        TYPE_NAME
        % 支持的节点数 (如4表示4节点，9表示9节点)
        SUPPORT_NODES
    end
    
    methods (Abstract)
        %% # 计算形函数权重和梯度
        % 输入:
        %   particles_num - 质点数
        %   fx_all - 归一化坐标 [particles_num, 2]
        %   grid_size - 网格尺寸 [dx, dy]
        % 输出:
        %   weight_table - 权重表 [particles_num, support_nodes]
        %   weight_gradient_table - 权重梯度表 [particles_num, support_nodes, 2]
        [weight_table, weight_gradient_table] = compute(obj, particles_num, fx_all, grid_size)
    end
    
    methods
        %% # 获取支持节点的偏移范围
        function [offset_start, offset_end] = get_offset_range(obj)
            % get_offset_range - 获取支持节点的偏移范围
            %
            % 语法:
            %   [offset_start, offset_end] = obj.get_offset_range()
            %
            % 输出参数:
            %   offset_start - 偏移起始值 (例如 0 或 1)
            %   offset_end - 偏移结束值 (例如 1 或 2)
            %
            % 说明:
            %   这个方法返回形状函数支持节点的偏移范围
            %   根据存档版本的标准映射，二次B样条使用 [1,3] 的偏移范围
            %   对应循环: for i = 1:3, for j = 1:3
            
            info = obj.get_info();
            support_nodes = info.support_nodes;
            
            % 根据支持节点数确定偏移范围 (基于存档版本的标准映射)
            if support_nodes == 4
                % 线性B样条：偏移范围 [1,2] (对应参考代码的循环)
                offset_start = 1;
                offset_end = 2;
            elseif support_nodes == 9
                % 二次B样条：偏移范围 [1,3] (对应参考代码的循环)
                % GIMP：偏移范围 [1,3] (对应参考代码的循环)
                offset_start = 1;
                offset_end = 3;
            else
                % 默认情况：假设是 [1, grid_dim]
                grid_dim = sqrt(support_nodes);
                offset_start = 1;
                offset_end = grid_dim;
            end
        end
    end
    
    methods (Static)
        %% # 获取形函数信息
        function info = get_info()
            info = struct();
            info.type_name = 'base';
            info.support_nodes = 0;
            info.description = '形函数基类';
        end
    end
end