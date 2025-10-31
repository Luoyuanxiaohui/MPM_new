classdef ShapeFunction_BsplineQuadratic < ShapeFunction_Base
    %% # 二次B样条形函数类
    
    properties (Constant)
        TYPE_NAME = 'bspline_quadratic';
        SUPPORT_NODES = 9;
    end
    
    methods (Static)
        %% # 计算二次B样条形函数
        function [weight_table, weight_gradient_table] = compute(particles_num, fx_all, grid_size)
            weight_table = zeros(particles_num, 9);
            weight_gradient_table = zeros(particles_num, 9, 2);
            
            for p = 1:particles_num
                fx = fx_all(p, :);

                % x方向权重 - 二次B样条
                w_x = [0.5 * (1.5 - fx(1))^2, ...
                    0.75 - (fx(1) - 1)^2, ...
                    0.5 * (fx(1) - 0.5)^2];

                % y方向权重 - 二次B样条
                w_y = [0.5 * (1.5 - fx(2))^2, ...
                    0.75 - (fx(2) - 1)^2, ...
                    0.5 * (fx(2) - 0.5)^2];

                % x方向梯度权重
                grad_w_x = [fx(1) - 1.5, 2 - 2 * fx(1), fx(1) - 0.5];

                % y方向梯度权重
                grad_w_y = [fx(2) - 1.5, 2 - 2 * fx(2), fx(2) - 0.5];

                % 计算权重和梯度矩阵
                weights_matrix = w_x' * w_y;
                grad_x_matrix = (grad_w_x' * w_y) / grid_size(1);
                grad_y_matrix = (w_x' * grad_w_y) / grid_size(2);

                % 填充权重表和梯度表
                idx = 1;
                for i = 1:3
                    for j = 1:3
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
            info.type_name = ShapeFunction_BsplineQuadratic.TYPE_NAME;
            info.support_nodes = ShapeFunction_BsplineQuadratic.SUPPORT_NODES;
            info.description = '二次B样条形函数 (9节点支持)';
            info.order = 'quadratic';
            info.continuity = 'C1';
        end
    end
end