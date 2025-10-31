classdef ShapeFunction_Base
    %% # 形函数基类 - 定义形函数的通用接口
    % 所有具体的形函数类都应该继承这个基类
    
    properties (Abstract, Constant)
        % 形函数类型名称
        TYPE_NAME
        % 支持的节点数 (如4表示4节点，9表示9节点)
        SUPPORT_NODES
    end
    
    methods (Abstract, Static)
        %% # 计算形函数权重和梯度
        % 输入:
        %   particles_num - 质点数
        %   fx_all - 归一化坐标 [particles_num, 2]
        %   grid_size - 网格尺寸 [dx, dy]
        % 输出:
        %   weight_table - 权重表 [particles_num, support_nodes]
        %   weight_gradient_table - 权重梯度表 [particles_num, support_nodes, 2]
        [weight_table, weight_gradient_table] = compute(particles_num, fx_all, grid_size)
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