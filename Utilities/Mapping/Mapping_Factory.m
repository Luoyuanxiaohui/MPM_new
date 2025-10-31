classdef Mapping_Factory
    %% # 映射策略工厂类 - 管理所有映射策略类型
    % 采用工厂模式设计，便于添加新的映射策略

    properties (Constant)
        % 支持的映射策略类型
        STANDARD = 'standard';
        APIC = 'apic';
    end

    methods (Static)
        %% # 创建映射策略方法
        %% # 创建映射策略方法
        function mapping_obj = create_mapping(mapping_type)
            % 根据映射类型创建对应的映射策略对象实例
            % 输入:
            %   mapping_type - 映射类型 ('standard', 'apic')
            % 输出:
            %   mapping_obj - 映射策略对象实例

            switch mapping_type
                case Mapping_Factory.STANDARD
                    mapping_obj = Standard_Mapping();
                case Mapping_Factory.APIC
                    mapping_obj = APIC_Mapping();
                otherwise
                    error('不支持的映射类型: %s', mapping_type);
            end
        end


        %% # 获取支持的映射类型列表
        function types = get_supported_types()
            types = {
                Mapping_Factory.STANDARD, ...
                Mapping_Factory.APIC
                };
        end

        %% # 获取映射策略信息
        function info = get_mapping_info(mapping_type)
            % 获取指定映射策略的详细信息
            switch mapping_type
                case Mapping_Factory.STANDARD
                    info = struct();
                    info.type_name = Mapping_Factory.STANDARD;
                    info.description = '标准MPM映射 (PIC/MUSL算法)';
                    info.algorithm = 'PIC/MUSL';
                    info.accuracy = '中等';
                    info.stability = '条件稳定';
                    info.implementation = '已实现';
                case Mapping_Factory.APIC
                    info = struct();
                    info.type_name = Mapping_Factory.APIC;
                    info.description = '仿射粒子动力学映射';
                    info.algorithm = 'APIC';
                    info.accuracy = '高';
                    info.stability = '条件稳定';
                    info.implementation = '已实现';
                otherwise
                    error('不支持的映射类型: %s', mapping_type);
            end
        end

        %% # 验证映射类型
        function is_valid = validate_mapping_type(mapping_type)
            % 验证映射类型是否有效
            types = Mapping_Factory.get_supported_types();
            is_valid = any(strcmp(mapping_type, types));
        end

        %% # 显示所有支持的映射策略信息
        function display_all_mappings()
            fprintf('\n=== 支持的映射策略类型 ===\n');
            types = Mapping_Factory.get_supported_types();
            for i = 1:length(types)
                info = Mapping_Factory.get_mapping_info(types{i});
                fprintf('%d. %s\n', i, info.type_name);
                fprintf('   描述: %s\n', info.description);
                fprintf('   算法: %s\n', info.algorithm);
                fprintf('   精度: %s\n', info.accuracy);
                fprintf('   稳定性: %s\n', info.stability);
                fprintf('   实现状态: %s\n\n', info.implementation);
            end
        end
    end
end
