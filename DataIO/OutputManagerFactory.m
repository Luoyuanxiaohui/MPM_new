% 输出管理器工厂类
% 统一创建和管理不同类型的输出管理器
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================

classdef OutputManagerFactory
    %% # 输出管理器工厂类 - 统一创建输出管理器
    
    properties (Constant)
        % 支持的输出类型
        TYPE_HDF5 = 'hdf5';
        TYPE_VTK = 'vtk';
        TYPE_JSON = 'json';
        TYPE_MAT = 'mat';
    end
    
    methods (Static)
        %% # 创建输出管理器
        function output_manager = create_output_manager(type, config)
            % create_output_manager - 创建输出管理器
            %
            % 语法:
            %   output_manager = OutputManagerFactory.create_output_manager(type, config)
            %
            % 输入参数:
            %   type - 输出类型 ('hdf5', 'vtk', 'json', 'mat')
            %   config - 配置结构体，包含输出配置
            %
            % 输出参数:
            %   output_manager - 输出管理器对象
            
            % 验证输入参数
            if nargin < 2
                error('必须提供配置结构体');
            end
            
            % 根据类型创建具体的输出管理器
            switch lower(type)
                case OutputManagerFactory.TYPE_HDF5
                    output_manager = HDF5OutputManager(config);
                    
                case OutputManagerFactory.TYPE_VTK
                    output_manager = VTKOutputManager(config);
                    
                case OutputManagerFactory.TYPE_JSON
                    output_manager = JSONOutputManager(config);
                    
                case OutputManagerFactory.TYPE_MAT
                    output_manager = MATOutputManager(config);
                    
                otherwise
                    error('不支持的输出类型: %s。支持的类型: hdf5, vtk, json, mat', type);
            end
            
            % 简化输出信息，避免重复
            if isfield(config, 'verbose') && config.verbose
                fprintf('创建 %s 输出管理器: 输出目录=%s, 保存间隔=%d\n', ...
                    type, output_manager.output_dir, config.save_interval);
            end
        end
        
        %% # 批量创建输出管理器
        function output_managers = create_output_managers(types, config)
            % create_output_managers - 批量创建输出管理器
            %
            % 语法:
            %   output_managers = OutputManagerFactory.create_output_managers(types, config)
            %
            % 输入参数:
            %   types - 输出类型数组
            %   config - 配置结构体
            %
            % 输出参数:
            %   output_managers - 输出管理器对象数组
            
            if ischar(types)
                types = {types};
            end
            
            output_managers = cell(1, length(types));
            for i = 1:length(types)
                output_managers{i} = OutputManagerFactory.create_output_manager(types{i}, config);
            end
        end
        
        %% # 获取支持的输出类型
        function types = get_supported_types()
            % get_supported_types - 获取支持的输出类型
            %
            % 输出参数:
            %   types - 支持的输出类型数组
            
            types = {
                OutputManagerFactory.TYPE_HDF5,
                OutputManagerFactory.TYPE_VTK,
                OutputManagerFactory.TYPE_JSON,
                OutputManagerFactory.TYPE_MAT
            };
        end
        
        %% # 验证输出类型
        function is_valid = validate_type(type)
            % validate_type - 验证输出类型是否有效
            %
            % 输入参数:
            %   type - 输出类型
            %
            % 输出参数:
            %   is_valid - 是否有效
            
            supported_types = OutputManagerFactory.get_supported_types();
            is_valid = any(strcmpi(type, supported_types));
        end
    end
end