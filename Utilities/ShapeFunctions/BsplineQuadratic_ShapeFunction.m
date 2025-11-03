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
        %% # 计算二次B样条形函数 (完全向量化版本)
        function [weight_table, weight_gradient_table] = compute(obj, particles_num, fx_all, grid_size)
            % 预分配内存
            weight_table = zeros(particles_num, 9);
            weight_gradient_table = zeros(particles_num, 9, 2);
            
            % 向量化计算x方向权重
            fx1 = fx_all(:, 1);
            fx2 = fx_all(:, 2);
            
            % x方向权重 - 二次B样条
            w_x1 = 0.5 * (1.5 - fx1).^2;      % N_{-1}(ξ)
            w_x2 = 0.75 - (fx1 - 1).^2;       % N_0(ξ)
            w_x3 = 0.5 * (fx1 - 0.5).^2;      % N_1(ξ)
            
            % y方向权重 - 二次B样条
            w_y1 = 0.5 * (1.5 - fx2).^2;      % N_{-1}(η)
            w_y2 = 0.75 - (fx2 - 1).^2;       % N_0(η)
            w_y3 = 0.5 * (fx2 - 0.5).^2;      % N_1(η)
            
            % x方向梯度权重 - 形函数导数
            grad_w_x1 = fx1 - 1.5;            % ∂N_{-1}/∂ξ
            grad_w_x2 = 2 - 2 * fx1;          % ∂N_0/∂ξ
            grad_w_x3 = fx1 - 0.5;            % ∂N_1/∂ξ
            
            % y方向梯度权重 - 形函数导数
            grad_w_y1 = fx2 - 1.5;            % ∂N_{-1}/∂η
            grad_w_y2 = 2 - 2 * fx2;          % ∂N_0/∂η
            grad_w_y3 = fx2 - 0.5;            % ∂N_1/∂η
            
            % 网格尺寸倒数
            inv_dx = 1.0 / grid_size(1);
            inv_dy = 1.0 / grid_size(2);
            
            % 完全向量化计算权重和梯度 - 消除内部循环
            % 使用张量外积计算权重矩阵
            w_x = [w_x1, w_x2, w_x3];  % particles_num x 3
            w_y = [w_y1, w_y2, w_y3];  % particles_num x 3
            
            % 计算权重表 - 使用向量化外积
            for i = 1:3
                for j = 1:3
                    idx = (i-1)*3 + j;
                    weight_table(:, idx) = w_x(:, i) .* w_y(:, j);
                end
            end
            
            % 计算梯度表 - 向量化
            grad_w_x = [grad_w_x1, grad_w_x2, grad_w_x3];  % particles_num x 3
            grad_w_y = [grad_w_y1, grad_w_y2, grad_w_y3];  % particles_num x 3
            
            for i = 1:3
                for j = 1:3
                    idx = (i-1)*3 + j;
                    % x方向梯度: ∂N/∂x = (∂N/∂ξ) * (1/dx) * N_y
                    weight_gradient_table(:, idx, 1) = grad_w_x(:, i) .* w_y(:, j) * inv_dx;
                    % y方向梯度: ∂N/∂y = N_x * (∂N/∂η) * (1/dy)
                    weight_gradient_table(:, idx, 2) = w_x(:, i) .* grad_w_y(:, j) * inv_dy;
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