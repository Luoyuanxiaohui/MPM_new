% 材料参数管理类
% 实现材料参数统一管理和本构模型集成
% 基于MPM方法的材料参数管理系统
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================
classdef Material_Parameters
    %% # 材料参数管理类 - 统一管理材料参数和本构模型
    properties (SetAccess = private)
        % 材料参数
        material_type = 1;          % 材料类型 (1:弹性, 2:Mohr-Coulomb)
        E = 0;                      % 杨氏模量
        nu = 0;                     % 泊松比
        phi = 0;                    % 内摩擦角 (弹塑性)
        dia = 0;                    % 剪胀角 (弹塑性)
        coh = 0;                    % 粘聚力 (弹塑性)
        rho = 0;                    % 密度

        % 弹性常数
        lambda = 0;                 % 拉梅常数
        mu = 0;                     % 剪切模量

        % 本构模型
        constitutive_model = [];    % 本构模型实例
    end

    methods
        %% # 构造函数
        function obj = Material_Parameters(material_type, E, nu, rho, varargin)
            % 材料参数构造函数
            % 输入:
            %   material_type: 材料类型 (1:弹性, 3:Mohr-Coulomb)
            %   E: 杨氏模量, nu: 泊松比, rho: 密度
            %   可选参数 (Mohr-Coulomb): phi, dia, coh

            % 设置基本参数
            obj.material_type = material_type;
            obj.E = E;
            obj.nu = nu;
            obj.rho = rho;

            % 设置Mohr-Coulomb参数
            if material_type == 2
                if nargin >= 6
                    obj.phi = varargin{1};
                end
                if nargin >= 7
                    obj.dia = varargin{2};
                end
                if nargin >= 8
                    obj.coh = varargin{3};
                end
            end

            % 计算弹性常数
            obj = obj.compute_elastic_constants();

            % 创建本构模型
            obj.constitutive_model = Constitutive_Model_Factory.create_model(material_type);
        end

        %% # 计算弹性常数
        function obj = compute_elastic_constants(obj)
            % 计算弹性常数（平面应变）
            obj.lambda = obj.E * obj.nu / ((1 + obj.nu) * (1 - 2 * obj.nu));
            obj.mu = obj.E / (2 * (1 + obj.nu));
        end

        %% # 获取材料参数数组
        function params = get_parameter_array(obj)
            % 获取材料参数数组 [类型, E, nu, phi, dia, coh, rho]
            params = [obj.material_type, obj.E, obj.nu, obj.phi, obj.dia, obj.coh, obj.rho];
        end

        %% # 获取弹性常数数组
        function elastic_constants = get_elastic_constants(obj)
            % 获取弹性常数数组 [lambda, mu]
            elastic_constants = [obj.lambda, obj.mu];
        end

        %% # 获取本构模型参数
        function constitutive_params = get_constitutive_parameters(obj)
            % 获取本构模型所需的参数数组
            switch obj.material_type
                case 1  % 弹性
                    constitutive_params = [obj.E, obj.nu];
                case 2  % Mohr-Coulomb
                    constitutive_params = [obj.E, obj.nu, obj.phi, obj.dia, obj.coh];
                otherwise
                    error('不支持的材料类型: %d', obj.material_type);
            end
        end

        %% # 计算应力
        function stress = compute_stress(obj, strain, deformation_gradient)
            % 使用本构模型计算应力
            % 输入:
            %   strain: 应变张量 [ε_xx, ε_yy, ε_xy, ε_z] (4分量)
            %   deformation_gradient: 变形梯度 [F11, F12, F21, F22]
            % 输出:
            %   stress: 柯西应力 [σ_xx, σ_yy, σ_z, σ_xy] (4分量)

            constitutive_params = obj.get_constitutive_parameters();
            stress = obj.constitutive_model.compute_stress(strain, deformation_gradient, constitutive_params);
        end

        %% # 获取材料信息
        function info = get_material_info(obj)
            % 获取材料信息结构体
            info = struct(...
                'material_type', obj.material_type, ...
                'E', obj.E, ...
                'nu', obj.nu, ...
                'rho', obj.rho, ...
                'lambda', obj.lambda, ...
                'mu', obj.mu, ...
                'model_name', obj.constitutive_model.model_name ...
                );

            % 添加Mohr-Coulomb参数
            if obj.material_type == 2
                info.phi = obj.phi;
                info.dia = obj.dia;
                info.coh = obj.coh;
            end
        end

        %% # 显示材料信息
        function display_info(obj)
            % 显示材料信息
            info = obj.get_material_info();
            fprintf('=== 材料参数信息 ===\n');
            fprintf('材料类型: %d (%s)\n', info.material_type, info.model_name);
            fprintf('杨氏模量 E: %.2e\n', info.E);
            fprintf('泊松比 nu: %.3f\n', info.nu);
            fprintf('密度 rho: %.2f\n', info.rho);
            fprintf('拉梅常数 lambda: %.2e\n', info.lambda);
            fprintf('剪切模量 mu: %.2e\n', info.mu);

            if info.material_type == 2
                fprintf('内摩擦角 phi: %.1f°\n', info.phi);
                fprintf('剪胀角 dia: %.1f°\n', info.dia);
                fprintf('粘聚力 coh: %.2f\n', info.coh);
            end
            fprintf('===================\n');
        end
    end

    methods (Static)
        %% # 创建弹性材料
        function material = create_elastic(E, nu, rho)
            % 创建弹性材料
            material = Material_Parameters(1, E, nu, rho);
        end

        %% # 创建Mohr-Coulomb材料
        function material = create_mohrcoulomb(E, nu, rho, phi, dia, coh)
            % 创建Mohr-Coulomb材料
            material = Material_Parameters(2, E, nu, rho, phi, dia, coh);
        end
    end
end