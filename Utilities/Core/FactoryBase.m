% 工厂模式基类
% 提供工厂模式的统一接口和基础功能
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================

classdef (Abstract) FactoryBase
    %% # 工厂模式基类 - 提供统一的工厂接口
    
    properties (Constant)
        % 类型常量定义
        TYPE_CONSTANTS = struct(...
            'STANDARD', 'standard', ...
            'ADVANCED', 'advanced', ...
            'EXPLICIT', 'explicit', ...
            'IMPLICIT', 'implicit', ...
            'ELASTIC', 'elastic', ...
            'MOHR_COULOMB', 'mohr_coulomb', ...
            'HDF5', 'hdf5', ...
            'VTK', 'vtk', ...
            'JSON', 'json', ...
            'MAT', 'mat', ...
            'REALTIME', 'realtime', ...
            'STATIC', 'static', ...
            'ANALYSIS', 'analysis', ...
            'ANIMATION', 'animation' ...
        );
        
        % 配置常量定义
        CONFIG_CONSTANTS = struct(...
            'OUTPUT_DIR', './output', ...
            'SAVE_INTERVAL', 100, ...
            'PROGRESS_INTERVAL', 50, ...
            'PLOT_INTERVAL', 100, ...
            'VERBOSE', true, ...
            'ENABLE_REALTIME_ANIMATION', false, ...
            'ENABLE_CFL', true, ...
            'CFL_NUMBER', 0.1, ...
            'DAMPING_COEFFICIENT', 0.0, ...
            'OUTPUT_FORMAT', 'hdf5', ...
            'MAX_STEPS', 10000, ...
            'CONVERGENCE_TOLERANCE', 1e-6, ...
            'CHECKPOINT_INTERVAL', 1000 ...
        );
        
        % 错误常量定义
        ERROR_CONSTANTS = struct(...
            'INVALID_TYPE', 'FactoryError:InvalidType', ...
            'UNSUPPORTED_TYPE', 'FactoryError:UnsupportedType', ...
            'CREATION_FAILED', 'FactoryError:CreationFailed', ...
            'VALIDATION_FAILED', 'FactoryError:ValidationFailed', ...
            'CONFIGURATION_INVALID', 'FactoryError:ConfigurationInvalid' ...
        );
    end
    
    methods (Abstract, Static)
        %% # 创建对象方法 (抽象方法)
        obj = create(type, varargin)
        % create - 根据类型创建对象
        %
        % 语法:
        %   obj = FactoryBase.create(type, varargin)
        %
        % 输入参数:
        %   type - 对象类型
        %   varargin - 其他参数
        %
        % 输出参数:
        %   obj - 创建的对象
        
        %% # 获取支持的类型列表 (抽象方法)
        types = get_supported_types()
        % get_supported_types - 获取支持的类型列表
        %
        % 语法:
        %   types = FactoryBase.get_supported_types()
        %
        % 输出参数:
        %   types - 支持的类型列表
    end
    
    methods (Static)
        %% # 验证类型是否有效
        function is_valid = validate_type(type, supported_types)
            % validate_type - 验证类型是否有效
            %
            % 语法:
            %   is_valid = FactoryBase.validate_type(type, supported_types)
            %
            % 输入参数:
            %   type - 要验证的类型
            %   supported_types - 支持的类型列表
            %
            % 输出参数:
            %   is_valid - 是否有效 (true/false)
            
            if iscell(supported_types)
                is_valid = any(strcmp(type, supported_types));
            else
                is_valid = strcmp(type, supported_types);
            end
        end
        
        %% # 获取类型信息 (默认实现)
        function info = get_type_info(type)
            % get_type_info - 获取类型信息
            %
            % 语法:
            %   info = FactoryBase.get_type_info(type)
            %
            % 输入参数:
            %   type - 类型名称
            %
            % 输出参数:
            %   info - 类型信息结构体
            
            info = struct();
            info.type_name = type;
            info.description = '未指定描述';
            info.implementation = '已实现';
        end
        
        %% # 显示所有支持的类型信息
        function display_all_types(factory_name)
            % display_all_types - 显示所有支持的类型信息
            %
            % 语法:
            %   FactoryBase.display_all_types()
            %   FactoryBase.display_all_types(factory_name)
            %
            % 输入参数:
            %   factory_name - 工厂名称 (可选)
            %
            % 注意: 如果不提供factory_name，会自动获取当前工厂类的名称
            
            if nargin < 1
                % 获取当前调用的工厂类名
                stack = dbstack('-completenames');
                if length(stack) < 2
                    error('FactoryBase:InvalidCall', 'display_all_types 必须在子类中调用或提供工厂名称');
                end
                
                caller_file = stack(2).file;
                [~, factory_name] = fileparts(caller_file);
                
                % 检查是否是直接调用FactoryBase.display_all_types()
                if strcmp(factory_name, 'FactoryBase')
                    if length(stack) < 3
                        error('FactoryBase:InvalidCall', 'display_all_types 必须在子类中调用或提供工厂名称');
                    end
                    caller_file = stack(3).file;
                    [~, factory_name] = fileparts(caller_file);
                end
            end
            
            % 获取支持的类型列表
            supported_types = feval([factory_name '.get_supported_types']);
            
            fprintf('\n=== %s 支持的类型 ===\n', factory_name);
            for i = 1:length(supported_types)
                % 调用子类的 get_type_info 方法
                info = feval([factory_name '.get_type_info'], supported_types{i});
                
                % 显示类型名称
                if isfield(info, 'type_name')
                    fprintf('%d. %s\n', i, info.type_name);
                else
                    fprintf('%d. %s\n', i, supported_types{i});
                end
                
                % 显示描述
                if isfield(info, 'description')
                    fprintf('   描述: %s\n', info.description);
                end
                
                % 显示形状函数特有信息
                if isfield(info, 'support_nodes')
                    fprintf('   支持节点数: %d\n', info.support_nodes);
                end
                if isfield(info, 'order')
                    fprintf('   阶数: %s\n', info.order);
                end
                if isfield(info, 'continuity')
                    fprintf('   连续性: %s\n', info.continuity);
                end
                
                % 显示求解器和映射特有信息
                if isfield(info, 'algorithm')
                    fprintf('   算法: %s\n', info.algorithm);
                end
                if isfield(info, 'stability')
                    fprintf('   稳定性: %s\n', info.stability);
                end
                if isfield(info, 'accuracy')
                    fprintf('   精度: %s\n', info.accuracy);
                end
                
                % 显示本构模型特有信息
                if isfield(info, 'model_type')
                    fprintf('   模型类型: %s\n', info.model_type);
                end
                if isfield(info, 'parameters')
                    params_str = strjoin(info.parameters, ', ');
                    fprintf('   参数: %s\n', params_str);
                end
                
                % 显示输出管理器特有信息
                if isfield(info, 'format')
                    fprintf('   格式: %s\n', info.format);
                end
                if isfield(info, 'file_extension')
                    fprintf('   文件扩展名: %s\n', info.file_extension);
                end
                
                % 显示可视化特有信息
                if isfield(info, 'class_name')
                    fprintf('   类名: %s\n', info.class_name);
                end
                
                % 显示实现状态
                if isfield(info, 'status')
                    fprintf('   实现状态: %s\n', info.status);
                elseif isfield(info, 'implementation')
                    fprintf('   实现状态: %s\n', info.implementation);
                end
                
                fprintf('\n');
            end
        end
        
        %% # 创建对象的安全方法
        function obj = create_safe(type, varargin)
            % create_safe - 安全创建对象，捕获异常
            %
            % 语法:
            %   obj = FactoryBase.create_safe(type, varargin)
            %
            % 输入参数:
            %   type - 对象类型
            %   varargin - 其他参数
            %
            % 输出参数:
            %   obj - 创建的对象，如果失败则返回空
            
            try
                obj = FactoryBase.create(type, varargin{:});
            catch ME
                warning('创建类型 "%s" 的对象失败: %s', type, ME.message);
                obj = [];
            end
        end
        
        %% # 批量创建对象
        function objects = create_batch(types, varargin)
            % create_batch - 批量创建对象
            %
            % 语法:
            %   objects = FactoryBase.create_batch(types, varargin)
            %
            % 输入参数:
            %   types - 类型数组
            %   varargin - 其他参数
            %
            % 输出参数:
            %   objects - 对象数组
            
            if ischar(types)
                types = {types};
            end
            
            objects = cell(1, length(types));
            for i = 1:length(types)
                objects{i} = FactoryBase.create(types{i}, varargin{:});
            end
        end
    end
end