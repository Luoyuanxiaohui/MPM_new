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
        %% # 计算标准线性形函数 (向量化优化版本)
        function [weight_table, weight_gradient_table] = compute(obj, particles_num, fx_all, grid_size)
            % 预分配内存
            weight_table = zeros(particles_num, 4);
            weight_gradient_table = zeros(particles_num, 4, 2);
            
            % 向量化坐标转换
            % 当前系统：fx ∈ [0, 1]
            % 参考代码：使用 [-1, 1] 的等参坐标
            xi = 2 * fx_all(:, 1) - 1;   % [-1, 1] 坐标
            eta = 2 * fx_all(:, 2) - 1;  % [-1, 1] 坐标
            
            % 预计算常用项
            one_minus_xi = 1 - xi;
            one_plus_xi = 1 + xi;
            one_minus_eta = 1 - eta;
            one_plus_eta = 1 + eta;
            
            % 向量化形函数计算
            N1 = one_minus_xi .* one_minus_eta * 0.25;
            N2 = one_plus_xi .* one_minus_eta * 0.25;
            N3 = one_plus_xi .* one_plus_eta * 0.25;
            N4 = one_minus_xi .* one_plus_eta * 0.25;
            
            % 形函数梯度 (基于参考代码)
            inv_dx = 1.0 / grid_size(1);
            inv_dy = 1.0 / grid_size(2);
            
            % 向量化梯度计算
            N1x = -one_minus_eta * inv_dx * 0.5;  N1y = -one_minus_xi * inv_dy * 0.5;
            N2x =  one_minus_eta * inv_dx * 0.5;  N2y = -one_plus_xi * inv_dy * 0.5;
            N3x =  one_plus_eta * inv_dx * 0.5;   N3y =  one_plus_xi * inv_dy * 0.5;
            N4x = -one_plus_eta * inv_dx * 0.5;   N4y =  one_minus_xi * inv_dy * 0.5;
            
            % 向量化填充权重表和梯度表
            weight_table(:, 1) = N1;
            weight_table(:, 2) = N2;
            weight_table(:, 3) = N3;
            weight_table(:, 4) = N4;
            
            weight_gradient_table(:, 1, 1) = N1x;
            weight_gradient_table(:, 1, 2) = N1y;
            weight_gradient_table(:, 2, 1) = N2x;
            weight_gradient_table(:, 2, 2) = N2y;
            weight_gradient_table(:, 3, 1) = N3x;
            weight_gradient_table(:, 3, 2) = N3y;
            weight_gradient_table(:, 4, 1) = N4x;
            weight_gradient_table(:, 4, 2) = N4y;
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