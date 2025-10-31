classdef Elastic_Model < Constitutive_Model_Base
    %% # 弹性本构模型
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
            
            E = material_params(1);
            nu = material_params(2);
            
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
            
            % 返回应力向量
            stress = [sigma_xx, sigma_yy, sigma_xy];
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