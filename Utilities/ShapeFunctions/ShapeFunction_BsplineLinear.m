classdef ShapeFunction_BsplineLinear < ShapeFunction_Base
    %% # 线性B样条形函数类
    
    properties (Constant)
        TYPE_NAME = 'bspline_linear';
        SUPPORT_NODES = 4;
    end
    
    methods (Static)
        %% # 计算线性B样条形函数
        function [weight_table, weight_gradient_table] = compute(particles_num, fx_all, grid_size)
            weight_table = zeros(particles_num, 4);
            weight_gradient_table = zeros(particles_num, 4, 2);
            
            for p = 1:particles_num
                fx = fx_all(p, :);

                % x方向权重 - 线性B样条
                w_x = [1 - fx(1), fx(1)];

                % y方向权重 - 线性B样条
                w_y = [1 - fx(2), fx(2)];

                % x方向梯度权重
                grad_w_x = [-1, 1];

                % y方向梯度权重
                grad_w_y = [-1, 1];

                % 计算权重和梯度矩阵
                weights_matrix = w_x' * w_y;
                grad_x_matrix = (grad_w_x' * w_y) / grid_size(1);
                grad_y_matrix = (w_x' * grad_w_y) / grid_size(2);

                % 填充权重表和梯度表
                idx = 1;
                for i = 1:2
                    for j = 1:2
                        weight_table(p, idx) = weights_matrix(i, j);
                        weight_gradient_table(p, idx, :) = [grad_x_matrix(i, j), grad_y_matrix(i, j)];
                        idx = idx + 1;
                    end
                end
            end
        end
        
        %% # 获取形函数信息
        function info = get_info()
            info = struct();
            info.type_name = ShapeFunction_BsplineLinear.TYPE_NAME;
            info.support_nodes = ShapeFunction_BsplineLinear.SUPPORT_NODES;
            info.description = '线性B样条形函数 (4节点支持)';
            info.order = 'linear';
            info.continuity = 'C0';
        end
    end
end