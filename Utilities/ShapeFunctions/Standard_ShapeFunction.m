% 标准线性形函数类 (4节点支持)
% 基于参考代码 Linear_Kernel_2D.m 重构，使用坐标转换适配当前系统
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月3日
% ================================================================

classdef Standard_ShapeFunction < ShapeFunction_Base
    %% # 标准线性形函数类 (4节点支持)

    properties (Constant)
        TYPE_NAME = 'standard';
        SUPPORT_NODES = 4;
    end

    methods
        %% # 计算标准线性形函数
        function [weight_table, weight_gradient_table] = compute(obj, particles_num, fx_all, grid_size)
            weight_table = zeros(particles_num, 4);
            weight_gradient_table = zeros(particles_num, 4, 2);

            for p = 1:particles_num
                fx = fx_all(p, :);  % 当前坐标系统：[0, 1]

                % 关键：将当前坐标系统的fx转换为参考代码坐标系统
                % 当前系统：fx ∈ [0, 1]
                % 参考代码：使用 [-1, 1] 的等参坐标
                xi = 2 * fx(1) - 1;   % [-1, 1] 坐标
                eta = 2 * fx(2) - 1;  % [-1, 1] 坐标

                % 参考代码的4节点形函数 (Q4形函数)
                N1 = (1 - xi) * (1 - eta) * 0.25;
                N2 = (1 + xi) * (1 - eta) * 0.25;
                N3 = (1 + xi) * (1 + eta) * 0.25;
                N4 = (1 - xi) * (1 + eta) * 0.25;

                % 形函数梯度 (基于参考代码)
                inv_dx = 1.0 / grid_size(1);
                inv_dy = 1.0 / grid_size(2);

                N1x = -(1 - eta) * inv_dx * 0.5;  N1y = -(1 - xi) * inv_dy * 0.5;
                N2x =  (1 - eta) * inv_dx * 0.5;  N2y = -(1 + xi) * inv_dy * 0.5;
                N3x =  (1 + eta) * inv_dx * 0.5;  N3y =  (1 + xi) * inv_dy * 0.5;
                N4x = -(1 + eta) * inv_dx * 0.5;  N4y =  (1 - xi) * inv_dy * 0.5;

                % 填充权重表和梯度表
                weight_table(p, :) = [N1, N2, N3, N4];
                weight_gradient_table(p, 1, :) = [N1x, N1y];
                weight_gradient_table(p, 2, :) = [N2x, N2y];
                weight_gradient_table(p, 3, :) = [N3x, N3y];
                weight_gradient_table(p, 4, :) = [N4x, N4y];
            end
        end

        %% # 获取形函数信息
        function info = get_info(obj)
            info = struct();
            info.type_name = Standard_ShapeFunction.TYPE_NAME;
            info.support_nodes = Standard_ShapeFunction.SUPPORT_NODES;
            info.description = '标准线性形函数 (4节点支持)';
            info.order = 'linear';
            info.continuity = 'C0';
        end
    end
end