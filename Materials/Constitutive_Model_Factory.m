% 本构模型工厂类
% 实现本构模型工厂和实例管理
% 基于MPM方法的材料本构模型工厂
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================
classdef Constitutive_Model_Factory
    %% # 本构模型工厂 - 创建和管理本构模型实例
    properties (Constant)
        % 支持的模型类型映射
        MODEL_TYPES = struct(...
            'elastic', 1, ...
            'elastoplastic', 2 ...
            );
    end

    methods (Static)
        %% # 创建本构模型
        function model = create_model(model_type)
            % create_model - 根据模型类型创建本构模型实例
            %
            % 语法:
            %   model = Constitutive_Model_Factory.create_model(model_type)
            %
            % 输入参数:
            %   model_type - 模型类型 (1:弹性, 2:弹塑性) 或字符串 ('elastic', 'elastoplastic')
            %
            % 输出参数:
            %   model - 本构模型实例
            %
            % 说明:
            %   根据模型类型创建本构模型实例，支持数值和字符串类型输入

            if ischar(model_type)
                % 字符串类型
                switch lower(model_type)
                    case {'elastic', '1'}
                        model = Elastic_Model();
                    case {'elastoplastic', '2'}
                        model = Elastoplastic_Model();
                    otherwise
                        error('不支持的本构模型类型: %s', model_type);
                end
            elseif isnumeric(model_type)
                % 数值类型
                switch model_type
                    case 1
                        model = Elastic_Model();
                    case 2
                        model = Elastoplastic_Model();
                    otherwise
                        error('不支持的本构模型类型: %d', model_type);
                end
            else
                error('模型类型必须是字符串或数值');
            end
        end

        %% # 获取支持的模型列表
        function model_list = get_supported_models()
            % get_supported_models - 获取支持的本构模型列表
            %
            % 语法:
            %   model_list = Constitutive_Model_Factory.get_supported_models()
            %
            % 输出参数:
            %   model_list - 支持的模型列表结构体
            model_list = struct(...
                'elastic', struct('name', '弹性模型', 'type', 1, 'params', {'E', 'nu'}), ...
                'elastoplastic', struct('name', '弹塑性模型', 'type', 2, 'params', {'E', 'nu', 'phi', 'dia', 'coh'}) ...
                );
        end

        %% # 验证材料参数
        function is_valid = validate_material_parameters(model_type, material_params)
            % validate_material_parameters - 验证材料参数是否适合指定的模型类型
            %
            % 语法:
            %   is_valid = Constitutive_Model_Factory.validate_material_parameters(model_type, material_params)
            %
            % 输入参数:
            %   model_type - 模型类型
            %   material_params - 材料参数数组
            %
            % 输出参数:
            %   is_valid - 参数是否有效 (true/false)

            try
                model = Constitutive_Model_Factory.create_model(model_type);
                model.validate_parameters(material_params);
                is_valid = true;
            catch
                is_valid = false;
            end
        end

        %% # 获取模型参数描述
        function param_descriptions = get_parameter_descriptions(model_type)
            % 获取指定模型类型的参数描述
            % 输入:
            %   model_type: 模型类型
            % 输出:
            %   param_descriptions: 参数描述数组

            model = Constitutive_Model_Factory.create_model(model_type);
            param_descriptions = model.get_parameter_descriptions();
        end

        %% # 计算弹性常数
        function elastic_constants = compute_elastic_constants(model_type, E, nu)
            % compute_elastic_constants - 计算弹性常数
            %
            % 语法:
            %   elastic_constants = Constitutive_Model_Factory.compute_elastic_constants(model_type, E, nu)
            %
            % 输入参数:
            %   model_type - 模型类型
            %   E - 杨氏模量
            %   nu - 泊松比
            %
            % 输出参数:
            %   elastic_constants - 弹性常数 [lambda, mu]

            model = Constitutive_Model_Factory.create_model(model_type);
            elastic_constants = model.compute_elastic_constants(E, nu);
        end
    end
end