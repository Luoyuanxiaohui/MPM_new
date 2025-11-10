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
        %% # 计算应力（返回应力、塑性应变增量、弹性应变增量）
        function [stress, plastic_strain_increment, elastic_strain_increment] = compute_stress(obj, strain, deformation_gradient, material_params)
            % 弹性本构模型 - 计算柯西应力
            % 完全按照参考代码实现4分量应力应变格式
            % 输入:
            %   strain: 应变张量 [ε_xx, ε_yy, ε_xy, ε_z] (4分量)
            %   deformation_gradient: 变形梯度 [F11, F12, F21, F22]
            %   material_params: 材料参数 [E, nu]
            % 输出:
            %   stress: 柯西应力 [σ_xx, σ_yy, σ_z, σ_xy] (4分量)
            %   plastic_strain_increment: 塑性应变增量 [Δε_p_xx, Δε_p_yy, Δε_p_xy, Δε_p_z] (4分量，弹性模型为0)
            %   elastic_strain_increment: 弹性应变增量 [Δε_e_xx, Δε_e_yy, Δε_e_xy, Δε_e_z] (4分量，等于总应变)

            % 验证参数
            obj.validate_parameters(material_params);

            % 计算弹性常数（平面应变）
            elastic_constants = obj.compute_elastic_constants(material_params(1), material_params(2));
            lambda = elastic_constants(1);
            mu = elastic_constants(2);
            
            % 使用传入的应变张量计算应力（4分量格式）
            % 应变向量: [ε_xx, ε_yy, ε_xy, ε_z]
            epsilon_xx = strain(1);
            epsilon_yy = strain(2);
            epsilon_xy = strain(3);
            epsilon_z = strain(4);  % 平面应变假设：ε_z = 0

            % 平面应变弹性本构关系 - 根据参考代码的4分量格式
            % 使用参考代码的弹性矩阵计算方式
            % 应力张量公式: σ_ij = λ ε_kk δ_ij + 2 μ ε_ij
            % 其中: ε_kk = ε_xx + ε_yy + ε_z
            sigma_xx = lambda * (epsilon_xx + epsilon_yy + epsilon_z) + 2 * mu * epsilon_xx;
            sigma_yy = lambda * (epsilon_xx + epsilon_yy + epsilon_z) + 2 * mu * epsilon_yy;
            sigma_z = lambda * (epsilon_xx + epsilon_yy + epsilon_z) + 2 * mu * epsilon_z;
            sigma_xy = 2 * mu * epsilon_xy;  % 剪应力：σ_xy = 2μ ε_xy

            % 返回4分量应力向量 [σ_xx, σ_yy, σ_z, σ_xy]
            stress = [sigma_xx, sigma_yy, sigma_z, sigma_xy];
            
            % 弹性模型：塑性应变增量为0，弹性应变增量等于总应变
            plastic_strain_increment = [0, 0, 0, 0];
            elastic_strain_increment = strain;
        end

        %% # 计算应力增量
        function stress_increment = compute_stress_increment(obj, strain_increment, current_stress, material_params)
            % 弹性本构模型 - 计算应力增量
            % 输入:
            %   strain_increment: 应变增量张量 [Δε_xx, Δε_yy, Δε_xy, Δε_z] (4分量)
            %   current_stress: 当前应力张量 [σ_xx, σ_yy, σ_z, σ_xy] (4分量)
            %   material_params: 材料参数 [E, nu]
            % 输出:
            %   stress_increment: 应力增量 [Δσ_xx, Δσ_yy, Δσ_z, Δσ_xy] (4分量)

            % 验证参数
            obj.validate_parameters(material_params);

            % 计算弹性常数（平面应变）
            elastic_constants = obj.compute_elastic_constants(material_params(1), material_params(2));
            lambda = elastic_constants(1);
            mu = elastic_constants(2);

            % 使用应变增量计算应力增量（4分量格式）
            % 应变增量向量: [Δε_xx, Δε_yy, Δε_xy, Δε_z]
            delta_epsilon_xx = strain_increment(1);
            delta_epsilon_yy = strain_increment(2);
            delta_epsilon_xy = strain_increment(3);
            delta_epsilon_z = strain_increment(4);  % 平面应变假设：Δε_z = 0

            % 应力增量计算 - 根据公式: Δσ_ij = λ Δε_kk δ_ij + 2 μ Δε_ij
            % 其中: Δε_kk = Δε_xx + Δε_yy + Δε_z
            delta_sigma_xx = lambda * (delta_epsilon_xx + delta_epsilon_yy + delta_epsilon_z) + 2 * mu * delta_epsilon_xx;
            delta_sigma_yy = lambda * (delta_epsilon_xx + delta_epsilon_yy + delta_epsilon_z) + 2 * mu * delta_epsilon_yy;
            delta_sigma_z = lambda * (delta_epsilon_xx + delta_epsilon_yy + delta_epsilon_z) + 2 * mu * delta_epsilon_z;
            delta_sigma_xy = 2 * mu * delta_epsilon_xy;  % 剪应力增量：Δσ_xy = 2μ Δε_xy

            % 返回4分量应力增量向量
            stress_increment = [delta_sigma_xx, delta_sigma_yy, delta_sigma_z, delta_sigma_xy];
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