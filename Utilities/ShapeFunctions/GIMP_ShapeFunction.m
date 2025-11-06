% GIMP形函数类 (9节点支持)
% Generalized Interpolation Material Point Method
% 基于参考代码 uGIMP_SF_ZXW.m 实现，使用坐标转换适配当前系统
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月3日
% ================================================================

classdef GIMP_ShapeFunction < ShapeFunction_Base
    %% # GIMP形函数类 (9节点支持)
    % Generalized Interpolation Material Point Method
    % 基于参考代码 uGIMP_SF_ZXW.m 实现

    properties (Constant)
        TYPE_NAME = 'gimp';
        SUPPORT_NODES = 9;
    end

    methods
        %% # 计算GIMP形函数 (向量化优化版本)
        function [weight_table, weight_gradient_table] = compute(obj, particles_num, fx_all, grid_size)
            % 预分配内存
            weight_table = zeros(particles_num, 9);
            weight_gradient_table = zeros(particles_num, 9, 2);

            % 批量计算GIMP权重和梯度
            for p = 1:particles_num
                fx = fx_all(p, :);  % 当前坐标系统：[0, 1]

                % 计算GIMP权重和梯度
                [weights, grad_x, grad_y] = obj.compute_gimp_weights(fx, grid_size);

                % 向量化填充权重表和梯度表
                weight_table(p, :) = weights';
                weight_gradient_table(p, :, 1) = grad_x';
                weight_gradient_table(p, :, 2) = grad_y';
            end
        end

        %% # 计算GIMP权重和梯度 (基于参考代码 ugimp 函数重构)
        function [weights, grad_x, grad_y] = compute_gimp_weights(obj, fx, grid_size)
            % 初始化输出
            weights = zeros(9, 1);
            grad_x = zeros(9, 1);
            grad_y = zeros(9, 1);

            % GIMP参数设置 (基于参考代码)
            PPC = 4;  % 每个网格的粒子数
            inv_dx = 1 / grid_size(1);
            Mp_Length = 1 / (sqrt(PPC) * 2);  % 粒子半长度 (归一化坐标)

            % 关键：将当前坐标系统的fx转换为参考代码坐标系统
            % 当前系统：fx ∈ [0, 1]
            % 参考代码：fx_reference ∈ [1, 2]
            fx_reference = fx + 1.0;

            % 遍历支持节点 (GIMP固定为3x3网格) - 偏移范围 [1,3]
            idx = 1;
            for i = 1:3
                for j = 1:3
                    % 计算相对坐标 - 基于参考代码: xi = fx_reference - offset
                    % 注意：参考代码中 offset = [i, j]，但在当前系统中偏移是 [i-1, j-1]
                    offset = [i, j];
                    xi = fx_reference - offset;

                    % 调用GIMP核心函数
                    [n, nx, ny] = obj.ugimp(Mp_Length, xi, inv_dx);

                    weights(idx) = n;
                    grad_x(idx) = nx;
                    grad_y(idx) = ny;
                    idx = idx + 1;
                end
            end
            
            % 调试检查：验证权重和梯度计算
            if any(isnan(weights)) || any(isnan(grad_x)) || any(isnan(grad_y))
                warning('GIMP计算出现NaN值 - 质点位置: [%.3f, %.3f]', fx(1), fx(2));
            end

            % 检查权重和是否归一化
            if abs(sum(weights) - 1.0) > 1e-10
                warning('GIMP权重和不为1: %.6f (质点位置: [%.3f, %.3f])', sum(weights), fx(1), fx(2));
            end
        end

        %% # GIMP核心函数 (基于参考代码 ugimp 函数)
        function [n, nx, ny] = ugimp(obj, Mp_length, xi, inv_dx)
            % 初始化权重和导数
            w_1 = 0.0;
            w_2 = 0.0;
            de_w_1 = 0.0;
            de_w_2 = 0.0;

            % 注意：xi 已经是归一化坐标，不需要再次转换
            xi_norm_x = xi(1);
            xi_norm_y = xi(2);

            % x方向权重计算 (分段线性函数)
            if xi_norm_x >= (-1 - Mp_length) && xi_norm_x <= -1 + Mp_length
                w_1 = (1 + Mp_length + xi_norm_x) ^ 2 / (4 * Mp_length);
                de_w_1 = (1 + Mp_length + xi_norm_x) / (2 * Mp_length);
            end

            % y方向权重计算
            if xi_norm_y >= (-1 - Mp_length) && xi_norm_y <= -1 + Mp_length
                w_2 = (1 + Mp_length + xi_norm_y) ^ 2 / (4 * Mp_length);
                de_w_2 = (1 + Mp_length + xi_norm_y) / (2 * Mp_length);
            end

            % 区域2: -1 + Mp_length <= xi <= -Mp_length
            if xi_norm_x >= (-1 + Mp_length) && xi_norm_x <= (-Mp_length)
                w_1 = 1 + xi_norm_x;
                de_w_1 = 1;
            end

            if xi_norm_y >= -1 + Mp_length && xi_norm_y <= -Mp_length
                w_2 = 1 + xi_norm_y;
                de_w_2 = 1;
            end

            % 区域3: -Mp_length <= xi <= Mp_length
            if xi_norm_x >= -Mp_length && xi_norm_x <= Mp_length
                w_1 = 1 - (xi_norm_x ^ 2 + Mp_length ^ 2) / (2 * Mp_length);
                de_w_1 = -xi_norm_x / Mp_length;
            end

            if xi_norm_y >= -Mp_length && xi_norm_y <= Mp_length
                w_2 = 1 - (xi_norm_y ^ 2 + Mp_length ^ 2) / (2 * Mp_length);
                de_w_2 = -xi_norm_y / Mp_length;
            end

            % 区域4: Mp_length <= xi <= 1 - Mp_length
            if xi_norm_x >= Mp_length && xi_norm_x <= 1 - Mp_length
                w_1 = 1 - xi_norm_x;
                de_w_1 = -1;
            end

            if xi_norm_y >= Mp_length && xi_norm_y <= 1 - Mp_length
                w_2 = 1 - xi_norm_y;
                de_w_2 = -1;
            end

            % 区域5: 1 - Mp_length <= xi <= 1 + Mp_length
            if xi_norm_x >= 1 - Mp_length && xi_norm_x <= 1 + Mp_length
                w_1 = (1 + Mp_length - xi_norm_x) ^ 2 / (4 * Mp_length);
                de_w_1 = -(1 + Mp_length - xi_norm_x) / (2 * Mp_length);
            end

            if xi_norm_y >= 1 - Mp_length && xi_norm_y <= 1 + Mp_length
                w_2 = (1 + Mp_length - xi_norm_y) ^ 2 / (4 * Mp_length);
                de_w_2 = -(1 + Mp_length - xi_norm_y) / (2 * Mp_length);
            end

            % 超出支持域
            if abs(xi_norm_x) >= 1 + Mp_length
                w_1 = 0.0;
                de_w_1 = 0.0;
            end

            if abs(xi_norm_y) >= 1 + Mp_length
                w_2 = 0.0;
                de_w_2 = 0.0;
            end

            % 计算最终权重和梯度
            n = w_1 * w_2;
            nx = de_w_1 * w_2 * inv_dx;
            ny = de_w_2 * w_1 * inv_dx;
            
            % 调试检查：验证GIMP核心函数计算
            if isnan(n) || isnan(nx) || isnan(ny)
                warning('GIMP核心函数出现NaN - xi: [%.3f, %.3f], w1: %.3f, w2: %.3f', ...
                    xi_norm_x, xi_norm_y, w_1, w_2);
            end
        end

        %% # 获取形函数信息
        function info = get_info(obj)
            info = struct();
            info.type_name = GIMP_ShapeFunction.TYPE_NAME;
            info.support_nodes = GIMP_ShapeFunction.SUPPORT_NODES;
            info.description = 'GIMP形函数 (9节点支持)';
            info.order = 'piecewise_linear';
            info.continuity = 'C1';
            info.implementation = '已实现';
        end
    end
end