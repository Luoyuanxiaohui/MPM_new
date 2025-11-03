% 线性B样条形函数类 (4节点支持)
% 基于参考代码 Linear_Kernel_2D.m 实现，使用坐标转换适配当前系统
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月3日
% ================================================================

classdef BsplineLinear_ShapeFunction < ShapeFunction_Base
    %% # 线性B样条形函数类

    properties (Constant)
        TYPE_NAME = 'bspline_linear';
        SUPPORT_NODES = 4;
    end

    methods
        %% # 计算线性B样条形函数
        function [weight_table, weight_gradient_table] = compute(obj, particles_num, fx_all, grid_size)
            weight_table = zeros(particles_num, 4);
            weight_gradient_table = zeros(particles_num, 4, 2);

            for p = 1:particles_num
                fx = fx_all(p, :);

                % x方向权重 - 线性B样条 (基于参考代码 Linear_Kernel_2D.m)
                % 使用双线性插值形函数
                % N1 = (1-ξ)(1-η)/4, N2 = (1+ξ)(1-η)/4
                % N3 = (1+ξ)(1+η)/4, N4 = (1-ξ)(1+η)/4
                % 注意：参考代码中线性B样条使用 floor(Xp) + 1 作为基坐标
                % 所以 fx = Xp - base + 1.0，其中 base = floor(Xp) + 1
                % 因此 fx 的范围是 [0,1]
                xi = 2 * fx(1) - 1;  % 转换为[-1,1]坐标
                eta = 2 * fx(2) - 1;

                N1 = (1 - xi) * (1 - eta) * 0.25;
                N2 = (1 + xi) * (1 - eta) * 0.25;
                N3 = (1 + xi) * (1 + eta) * 0.25;
                N4 = (1 - xi) * (1 + eta) * 0.25;

                % 形函数梯度
                N1x = -(1 - eta) * 0.5 / grid_size(1);
                N1y = -(1 - xi) * 0.5 / grid_size(2);

                N2x = (1 - eta) * 0.5 / grid_size(1);
                N2y = -(1 + xi) * 0.5 / grid_size(2);

                N3x = (1 + eta) * 0.5 / grid_size(1);
                N3y = (1 + xi) * 0.5 / grid_size(2);

                N4x = -(1 + eta) * 0.5 / grid_size(1);
                N4y = (1 - xi) * 0.5 / grid_size(2);

                % 填充权重表和梯度表 - 按照参考代码顺序
                % 节点顺序: [0,0], [1,0], [1,1], [0,1]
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
            info.type_name = BsplineLinear_ShapeFunction.TYPE_NAME;
            info.support_nodes = BsplineLinear_ShapeFunction.SUPPORT_NODES;
            info.description = '线性B样条形函数 (4节点支持)';
            info.order = 'linear';
            info.continuity = 'C0';
        end
    end
end