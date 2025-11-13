% 映射策略工厂类 - 管理所有映射策略类型
% 采用工厂模式设计，便于添加新的映射策略
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月3日
% ================================================================

classdef Mapping_Factory < FactoryBase
    %% # 映射策略工厂类 - 管理所有映射策略类型
    % 采用工厂模式设计，便于添加新的映射策略

    properties (Constant)
        % 支持的映射策略类型
        STANDARD = 'standard';
        APIC = 'apic';
    end

    methods (Static)
        %% # 创建映射策略方法 (统一接口)
        function mapping_obj = create(mapping_type, config)
            % create - 根据映射类型创建对应的映射策略对象实例
            %
            % 语法:
            %   mapping_obj = Mapping_Factory.create(mapping_type)
            %   mapping_obj = Mapping_Factory.create(mapping_type, config)
            %
            % 输入参数:
            %   mapping_type - 映射类型 ('standard', 'apic')
            %   config - 配置结构体 (可选)
            %
            % 输出参数:
            %   mapping_obj - 映射策略对象实例
            %
            % 说明:
            %   根据映射类型创建对应的映射策略对象实例

            % 验证类型是否支持
            if ~Mapping_Factory.is_type_supported(mapping_type)
                FactoryError.unsupported_type(mapping_type);
            end

            switch mapping_type
                case Mapping_Factory.STANDARD
                    mapping_obj = Standard_Mapping();
                case Mapping_Factory.APIC
                    mapping_obj = APIC_Mapping();
                otherwise
                    FactoryError.unsupported_type(mapping_type);
            end
        end


        %% # 获取支持的映射类型列表 (统一接口)
        function types = get_supported_types()
            % get_supported_types - 获取支持的映射类型列表
            %
            % 语法:
            %   types = Mapping_Factory.get_supported_types()
            %
            % 输出参数:
            %   types - 支持的映射类型列表
            types = {
                Mapping_Factory.STANDARD, ...
                Mapping_Factory.APIC
                };
        end

        %% # 获取映射策略信息 (统一接口)
        function info = get_type_info(mapping_type)
            % get_type_info - 获取指定映射策略的详细信息
            %
            % 语法:
            %   info = Mapping_Factory.get_type_info(mapping_type)
            %
            % 输入参数:
            %   mapping_type - 映射类型
            %
            % 输出参数:
            %   info - 映射策略信息结构体
            
            % 使用映射类的静态方法获取信息
            switch mapping_type
                case Mapping_Factory.STANDARD
                    info = Standard_Mapping.get_mapping_info();
                case Mapping_Factory.APIC
                    info = APIC_Mapping.get_mapping_info();
                otherwise
                    FactoryError.unsupported_type(mapping_type);
            end
        end

        %% # 验证映射类型 (统一接口)
        function is_valid = is_type_supported(mapping_type)
            % is_type_supported - 验证映射类型是否支持
            %
            % 语法:
            %   is_valid = Mapping_Factory.is_type_supported(mapping_type)
            %
            % 输入参数:
            %   mapping_type - 映射类型
            %
            % 输出参数:
            %   is_valid - 是否支持 (true/false)
            types = Mapping_Factory.get_supported_types();
            is_valid = any(strcmp(mapping_type, types));
        end

        %% # 显示所有支持的映射策略信息 (统一接口)
        function display_all_types()
            % display_all_types - 显示所有支持的映射策略信息
            %
            % 语法:
            %   Mapping_Factory.display_all_types()
            FactoryBase.display_all_types('Mapping_Factory', Mapping_Factory.get_supported_types());
        end
        
    end
end
