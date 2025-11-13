% 本构模型工厂类
% 实现本构模型工厂和实例管理
% 基于MPM方法的材料本构模型工厂
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================
classdef Constitutive_Model_Factory < FactoryBase
    %% # 本构模型工厂 - 创建和管理本构模型实例
    properties (Constant)
        % 支持的模型类型映射
        MODEL_TYPES = struct(...
            'elastic', 1, ...
            'mohrcoulomb', 2 ...
            );
    end

    methods (Static)
        %% # 创建本构模型 (统一接口)
        function model = create(model_type, config)
            % create - 根据模型类型创建本构模型实例
            %
            % 语法:
            %   model = Constitutive_Model_Factory.create(model_type)
            %   model = Constitutive_Model_Factory.create(model_type, config)
            %
            % 输入参数:
            %   model_type - 模型类型 ('elastic', 'mohrcoulomb') 或数值 (1, 2)
            %   config - 配置结构体 (可选)
            %
            % 输出参数:
            %   model - 本构模型实例
            %
            % 说明:
            %   根据模型类型创建本构模型实例，支持数值和字符串类型输入

            % 验证类型是否支持
            if ~Constitutive_Model_Factory.is_type_supported(model_type)
                FactoryError.unsupported_type(model_type);
            end

            if ischar(model_type)
                % 字符串类型
                switch lower(model_type)
                    case {'elastic', '1'}
                        model = Elastic_Model();
                    case {'mohrcoulomb', '2'}
                        model = MohrCoulomb_Model();
                    otherwise
                        FactoryError.unsupported_type(model_type);
                end
            elseif isnumeric(model_type)
                % 数值类型
                switch model_type
                    case 1
                        model = Elastic_Model();
                    case 2
                        model = MohrCoulomb_Model();
                    otherwise
                        FactoryError.unsupported_type(model_type);
                end
            else
                error('模型类型必须是字符串或数值');
            end
        end

        %% # 获取支持的模型列表 (统一接口)
        function types = get_supported_types()
            % get_supported_types - 获取支持的本构模型类型列表
            %
            % 语法:
            %   types = Constitutive_Model_Factory.get_supported_types()
            %
            % 输出参数:
            %   types - 支持的模型类型列表
            types = {'elastic', 'mohrcoulomb'};
        end

        %% # 获取本构模型信息 (统一接口)
        function info = get_type_info(model_type)
            % get_type_info - 获取指定本构模型的详细信息
            %
            % 语法:
            %   info = Constitutive_Model_Factory.get_type_info(model_type)
            %
            % 输入参数:
            %   model_type - 模型类型
            %
            % 输出参数:
            %   info - 本构模型信息结构体
            
            switch lower(model_type)
                case {'elastic', '1'}
                    info = struct();
                    info.type_name = 'elastic';
                    info.description = '弹性本构模型';
                    info.model_type = '弹性';
                    info.parameters = {'E', 'nu'};
                    info.implementation = '已实现';
                case {'mohrcoulomb', '2'}
                    info = struct();
                    info.type_name = 'mohrcoulomb';
                    info.description = 'Mohr-Coulomb弹塑性本构模型';
                    info.model_type = '弹塑性';
                    info.parameters = {'E', 'nu', 'phi', 'dia', 'coh'};
                    info.implementation = '已实现';
                otherwise
                    FactoryError.unsupported_type(model_type);
            end
        end

        %% # 验证本构模型类型 (统一接口)
        function is_valid = is_type_supported(model_type)
            % is_type_supported - 验证本构模型类型是否支持
            %
            % 语法:
            %   is_valid = Constitutive_Model_Factory.is_type_supported(model_type)
            %
            % 输入参数:
            %   model_type - 模型类型
            %
            % 输出参数:
            %   is_valid - 是否支持 (true/false)
            
            if ischar(model_type)
                types = Constitutive_Model_Factory.get_supported_types();
                is_valid = any(strcmp(lower(model_type), types)) || ...
                          any(strcmp(model_type, {'1', '2'}));
            elseif isnumeric(model_type)
                is_valid = ismember(model_type, [1, 2]);
            else
                is_valid = false;
            end
        end

        %% # 显示所有支持的本构模型信息 (统一接口)
        function display_all_types()
            % display_all_types - 显示所有支持的本构模型信息
            %
            % 语法:
            %   Constitutive_Model_Factory.display_all_types()
            FactoryBase.display_all_types('Constitutive_Model_Factory', Constitutive_Model_Factory.get_supported_types());
        end
        
    end
end