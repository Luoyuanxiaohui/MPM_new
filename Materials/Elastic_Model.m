% 弹性本构模型类
% 实现弹性材料本构模型计算
% 基于MPM方法的弹性本构模型实现
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================
classdef Elastic_Model < Constitutive_Model_Base
    %% # 弹性本构模型 - 弹性材料应力计算
    properties (SetAccess = protected)
        model_name = 'Elastic';
        model_type = 1;
    end

    methods
        %% # 计算应力
        function stress = compute_stress(obj, strain, deformation_gradient, material_params)
            % 弹性本构模型 - 计算柯西应力
            % 输入:
            %   strain: 应变张量 [ε_xx, ε_yy, ε_xy]
            %   deformation_gradient: 变形梯度 [F11, F12, F21, F22]
            %   material_params: 材料参数 [E, nu]
            % 输出:
            %   stress: 柯西应力 [σ_xx, σ_yy, σ_xy]

            % 验证参数
            obj.validate_parameters(material_params);

            % 计算弹性常数（平面应变）
            elastic_constants = obj.compute_elastic_constants(material_params(1), material_params(2));
            lambda = elastic_constants(1);
            mu = elastic_constants(2);

            % 使用传入的应变张量计算应力
            % 应变向量: [ε_xx, ε_yy, ε_xy]
            epsilon_xx = strain(1);
            epsilon_yy = strain(2);
            epsilon_xy = strain(3);

            % 平面应变弹性本构关系 - 根据Nguyen2023公式
            % 应力张量公式: σ_ij = λ ε_kk δ_ij + 2 μ ε_ij
            % 矩阵形式: σ = (λ tr(ε)) I + 2 μ ε
            % 其中: tr(ε) = ε_xx + ε_yy, G = μ (剪切模量)
            % 应力更新: σ_p^{t+Δt} = σ_p^t + (λ tr(Δε_p)) I + 2 μ Δε_p
            sigma_xx = lambda * (epsilon_xx + epsilon_yy) + 2 * mu * epsilon_xx;
            sigma_yy = lambda * (epsilon_xx + epsilon_yy) + 2 * mu * epsilon_yy;
            sigma_xy = 2 * mu * epsilon_xy;  % 剪应力：σ_xy = 2μ ε_xy

            % 返回应力向量
            stress = [sigma_xx, sigma_yy, sigma_xy];
        end

        %% # 计算应力增量
        function stress_increment = compute_stress_increment(obj, strain_increment, current_stress, material_params)
            % 弹性本构模型 - 计算应力增量
            % 输入:
            %   strain_increment: 应变增量张量 [Δε_xx, Δε_yy, Δε_xy]
            %   current_stress: 当前应力张量 [σ_xx, σ_yy, σ_xy]
            %   material_params: 材料参数 [E, nu]
            % 输出:
            %   stress_increment: 应力增量 [Δσ_xx, Δσ_yy, Δσ_xy]

            % 验证参数
            obj.validate_parameters(material_params);

            % 计算弹性常数（平面应变）
            elastic_constants = obj.compute_elastic_constants(material_params(1), material_params(2));
            lambda = elastic_constants(1);
            mu = elastic_constants(2);

            % 使用应变增量计算应力增量
            % 应变增量向量: [Δε_xx, Δε_yy, Δε_xy]
            delta_epsilon_xx = strain_increment(1);
            delta_epsilon_yy = strain_increment(2);
            delta_epsilon_xy = strain_increment(3);

            % 应力增量计算 - 根据公式: Δσ_ij = λ Δε_kk δ_ij + 2 μ Δε_ij
            % 应力更新: σ_p^{t+Δt} = σ_p^t + (λ tr(Δε_p)) I + 2 μ Δε_p
            delta_sigma_xx = lambda * (delta_epsilon_xx + delta_epsilon_yy) + 2 * mu * delta_epsilon_xx;
            delta_sigma_yy = lambda * (delta_epsilon_xx + delta_epsilon_yy) + 2 * mu * delta_epsilon_yy;
            delta_sigma_xy = 2 * mu * delta_epsilon_xy;  % 剪应力增量：Δσ_xy = 2μ Δε_xy

            % 返回应力增量向量
            stress_increment = [delta_sigma_xx, delta_sigma_yy, delta_sigma_xy];
        end

        %% # 获取参数描述
        function param_descriptions = get_parameter_descriptions(obj)
            param_descriptions = {'E', 'nu'};
        end

        %% # 计算弹性常数
        function elastic_constants = compute_elastic_constants(obj, E, nu)
            % 计算弹性常数（平面应变）
            lambda = E * nu / ((1 + nu) * (1 - 2 * nu));
            mu = E / (2 * (1 + nu));
            elastic_constants = [lambda, mu];
        end
    end
end