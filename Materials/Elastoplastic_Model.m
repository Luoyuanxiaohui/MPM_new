% 弹塑性本构模型类
% 实现弹塑性材料本构模型计算
% 基于MPM方法的弹塑性本构模型实现
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================
classdef Elastoplastic_Model < Constitutive_Model_Base
    %% # 弹塑性本构模型 - 弹塑性材料应力计算
    properties (SetAccess = protected)
        model_name = 'Elastoplastic';
        model_type = 2;
    end

    methods
        %% # 计算应力
        function stress = compute_stress(obj, strain, deformation_gradient, material_params)
            % 弹塑性本构模型 - 计算柯西应力
            % 输入:
            %   strain: 应变张量 [ε_xx, ε_yy, ε_xy]
            %   deformation_gradient: 变形梯度 [F11, F12, F21, F22]
            %   material_params: 材料参数 [E, nu, phi, dia, coh]
            % 输出:
            %   stress: 柯西应力 [σ_xx, σ_yy, σ_xy]

            % 验证参数
            obj.validate_parameters(material_params);

            E = material_params(1);
            nu = material_params(2);
            phi = material_params(3);  % 内摩擦角
            dia = material_params(4);  % 剪胀角
            coh = material_params(5);  % 粘聚力

            % 计算弹性常数（平面应变）
            lambda = E * nu / ((1 + nu) * (1 - 2 * nu));
            mu = E / (2 * (1 + nu));

            % 使用传入的应变张量计算应力
            % 应变向量: [ε_xx, ε_yy, ε_xy]
            epsilon_xx = strain(1);
            epsilon_yy = strain(2);
            epsilon_xy = strain(3);

            % 平面应变弹性本构关系
            sigma_xx = lambda * (epsilon_xx + epsilon_yy) + 2 * mu * epsilon_xx;
            sigma_yy = lambda * (epsilon_xx + epsilon_yy) + 2 * mu * epsilon_yy;
            sigma_xy = mu * epsilon_xy;  % 注意：工程剪应变是2*ε_xy，所以这里直接用mu

            % 这里可以添加弹塑性屈服准则和流动法则
            % 目前先返回弹性应力，后续可以扩展
            stress = [sigma_xx, sigma_yy, sigma_xy];
        end

        %% # 获取参数描述
        function param_descriptions = get_parameter_descriptions(obj)
            param_descriptions = {'E', 'nu', 'phi', 'dia', 'coh'};
        end

        %% # 计算弹性常数
        function elastic_constants = compute_elastic_constants(obj, E, nu)
            % 计算弹性常数（平面应变）
            lambda = E * nu / ((1 + nu) * (1 - 2 * nu));
            mu = E / (2 * (1 + nu));
            elastic_constants = [lambda, mu];
        end

        %% # 检查屈服条件
        function [yielded, yield_function] = check_yield_condition(obj, stress, material_params)
            % 检查屈服条件（Mohr-Coulomb准则）
            % 输入:
            %   stress: 应力张量 [σ_xx, σ_yy, σ_xy]
            %   material_params: 材料参数 [E, nu, phi, dia, coh]
            % 输出:
            %   yielded: 是否屈服
            %   yield_function: 屈服函数值

            phi = material_params(3);
            coh = material_params(5);

            % 计算主应力
            sigma_xx = stress(1);
            sigma_yy = stress(2);
            sigma_xy = stress(3);

            % 计算应力不变量
            I1 = sigma_xx + sigma_yy;
            I2 = sigma_xx * sigma_yy - sigma_xy^2;

            % 计算主应力
            sigma1 = (I1 + sqrt(I1^2 - 4*I2)) / 2;
            sigma3 = (I1 - sqrt(I1^2 - 4*I2)) / 2;

            % Mohr-Coulomb屈服函数
            phi_rad = phi * pi / 180;
            yield_function = sigma1 - sigma3 * (1 + sin(phi_rad)) / (1 - sin(phi_rad)) - 2 * coh * cos(phi_rad) / (1 - sin(phi_rad));

            yielded = yield_function > 0;
        end
    end
end