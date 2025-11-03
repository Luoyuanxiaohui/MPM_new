% 二次B样条形函数类 (9节点支持)
% 基于存档版本重构，修复为正确的二次B样条实现
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月3日
% ================================================================

classdef BsplineQuadratic_ShapeFunction < ShapeFunction_Base
    %% # 二次B样条形函数类

    properties (Constant)
        TYPE_NAME = 'bspline_quadratic';
        SUPPORT_NODES = 9;
    end

    methods
        %% # 计算二次B样条形函数 (基于存档版本)
        function [weight_table, weight_gradient_table] = compute(obj, particles_num, fx_all, grid_size)
            weight_table = zeros(particles_num, 9);
            weight_gradient_table = zeros(particles_num, 9, 2);

            for p = 1:particles_num
                fx = fx_all(p, :);

                % x方向权重 - 二次B样条
                % 根据Zhou2025公式：N_i(ξ) = 二次B样条基函数
                % 支持节点：i = -1, 0, 1
                % N_{-1}(ξ) = 0.5(1.5 - ξ)^2
                % N_0(ξ) = 0.75 - (ξ - 1)^2
                % N_1(ξ) = 0.5(ξ - 0.5)^2
                w_x = [0.5 * (1.5 - fx(1))^2, ...
                    0.75 - (fx(1) - 1)^2, ...
                    0.5 * (fx(1) - 0.5)^2];

                % y方向权重 - 二次B样条
                w_y = [0.5 * (1.5 - fx(2))^2, ...
                    0.75 - (fx(2) - 1)^2, ...
                    0.5 * (fx(2) - 0.5)^2];

                % x方向梯度权重 - 形函数导数
                % ∂N_{-1}/∂ξ = ξ - 1.5
                % ∂N_0/∂ξ = 2 - 2ξ
                % ∂N_1/∂ξ = ξ - 0.5
                grad_w_x = [fx(1) - 1.5, 2 - 2 * fx(1), fx(1) - 0.5];

                % y方向梯度权重 - 形函数导数
                grad_w_y = [fx(2) - 1.5, 2 - 2 * fx(2), fx(2) - 0.5];

                % 计算权重和梯度矩阵
                % 形函数权重：N_I(x) = N_i(ξ) * N_j(η)
                weights_matrix = w_x' * w_y;

                % 形函数梯度：∂N_I/∂x = (∂N_i/∂ξ * N_j(η)) / Δx
                % 根据链式法则：∂N_I/∂x = (∂N_I/∂ξ) * (∂ξ/∂x) = (∂N_i/∂ξ * N_j(η)) / Δx
                % 注意：这里除以网格尺寸是正确的，因为 ξ = (x - x_min)/Δx, 所以 ∂ξ/∂x = 1/Δx
                grad_x_matrix = (grad_w_x' * w_y) / grid_size(1);

                % 形函数梯度：∂N_I/∂y = (N_i(ξ) * ∂N_j/∂η) / Δy
                % 同样：η = (y - y_min)/Δy, 所以 ∂η/∂y = 1/Δy
                grad_y_matrix = (w_x' * grad_w_y) / grid_size(2);

                % 填充权重表和梯度表 - 按照偏移顺序 [1,1] 到 [3,3]
                % 权重矩阵索引对应：
                % [1,1] -> [1,1], [1,2] -> [1,2], [1,3] -> [1,3]
                % [2,1] -> [2,1], [2,2] -> [2,2], [2,3] -> [2,3]
                % [3,1] -> [3,1], [3,2] -> [3,2], [3,3] -> [3,3]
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
        function info = get_info(obj)
            info = struct();
            info.type_name = BsplineQuadratic_ShapeFunction.TYPE_NAME;
            info.support_nodes = BsplineQuadratic_ShapeFunction.SUPPORT_NODES;
            info.description = '二次B样条形函数 (9节点支持)';
            info.order = 'quadratic';
            info.continuity = 'C1';
        end
    end
end