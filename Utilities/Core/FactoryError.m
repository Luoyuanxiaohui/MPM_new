% 工厂模式错误类
% 提供统一的工厂模式错误处理机制
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================

classdef FactoryError < MException
    %% # 工厂模式错误类 - 统一的工厂模式错误处理
    
    properties (Constant)
        % 错误代码定义
        ERROR_INVALID_TYPE = 'FactoryError:InvalidType';
        ERROR_UNSUPPORTED_TYPE = 'FactoryError:UnsupportedType';
        ERROR_CREATION_FAILED = 'FactoryError:CreationFailed';
        ERROR_VALIDATION_FAILED = 'FactoryError:ValidationFailed';
        ERROR_CONFIGURATION_INVALID = 'FactoryError:ConfigurationInvalid';
    end
    
    methods (Static)
        %% # 创建无效类型错误
        function error_obj = invalid_type(type_name, supported_types)
            % invalid_type - 创建无效类型错误
            %
            % 语法:
            %   error_obj = FactoryError.invalid_type(type_name, supported_types)
            %
            % 输入参数:
            %   type_name - 无效的类型名称
            %   supported_types - 支持的类型列表
            %
            % 输出参数:
            %   error_obj - 错误对象
            
            if iscell(supported_types)
                supported_str = strjoin(supported_types, ', ');
            else
                supported_str = supported_types;
            end
            
            message = sprintf('无效的类型: "%s"。支持的类型: %s', type_name, supported_str);
            error_obj = FactoryError(FactoryError.ERROR_INVALID_TYPE, message);
        end
        
        %% # 创建不支持类型错误
        function error_obj = unsupported_type(type_name)
            % unsupported_type - 创建不支持类型错误
            %
            % 语法:
            %   error_obj = FactoryError.unsupported_type(type_name)
            %
            % 输入参数:
            %   type_name - 不支持的类型名称
            %
            % 输出参数:
            %   error_obj - 错误对象
            
            message = sprintf('不支持的类型: "%s"', type_name);
            error_obj = FactoryError(FactoryError.ERROR_UNSUPPORTED_TYPE, message);
        end
        
        %% # 创建对象创建失败错误
        function error_obj = creation_failed(type_name, reason)
            % creation_failed - 创建对象创建失败错误
            %
            % 语法:
            %   error_obj = FactoryError.creation_failed(type_name, reason)
            %
            % 输入参数:
            %   type_name - 类型名称
            %   reason - 失败原因
            %
            % 输出参数:
            %   error_obj - 错误对象
            
            message = sprintf('创建类型 "%s" 的对象失败: %s', type_name, reason);
            error_obj = FactoryError(FactoryError.ERROR_CREATION_FAILED, message);
        end
        
        %% # 创建验证失败错误
        function error_obj = validation_failed(type_name, details)
            % validation_failed - 创建验证失败错误
            %
            % 语法:
            %   error_obj = FactoryError.validation_failed(type_name, details)
            %
            % 输入参数:
            %   type_name - 类型名称
            %   details - 验证失败详情
            %
            % 输出参数:
            %   error_obj - 错误对象
            
            message = sprintf('类型 "%s" 验证失败: %s', type_name, details);
            error_obj = FactoryError(FactoryError.ERROR_VALIDATION_FAILED, message);
        end
        
        %% # 创建配置无效错误
        function error_obj = configuration_invalid(config_name, details)
            % configuration_invalid - 创建配置无效错误
            %
            % 语法:
            %   error_obj = FactoryError.configuration_invalid(config_name, details)
            %
            % 输入参数:
            %   config_name - 配置名称
            %   details - 配置无效详情
            %
            % 输出参数:
            %   error_obj - 错误对象
            
            message = sprintf('配置 "%s" 无效: %s', config_name, details);
            error_obj = FactoryError(FactoryError.ERROR_CONFIGURATION_INVALID, message);
        end
    end
    
    methods
        %% # 构造函数
        function obj = FactoryError(error_id, message)
            % FactoryError - 构造函数
            %
            % 语法:
            %   obj = FactoryError(error_id, message)
            %
            % 输入参数:
            %   error_id - 错误ID
            %   message - 错误消息
            
            obj@MException(error_id, message);
        end
    end
end