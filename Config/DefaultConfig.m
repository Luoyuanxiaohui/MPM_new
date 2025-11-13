% DefaultConfig - MPM模拟默认配置类
% 提供MPM模拟的默认配置参数和验证机制
%
% 作者: Zi-Qi Luo
% 创建时间: 2025年11月13日
% ================================================================
classdef DefaultConfig
    properties
        % 时间参数
        dtime = 1e-4;                   % 时间步长 (s)
        target_total_time = 5.0;        % 目标总时间 (s)
        
        % 物理参数
        gravity = [0, -9.8];            % 重力加速度 (m/s²)
        
        % 求解器参数
        solver_type = 'explicit';       % 求解器类型
        mapping_type = 'standard';      % 映射策略类型
        shape_function_type = 'bspline_quadratic'; % 形函数类型
        boundary_type = 'bounce';       % 边界类型
        constitutive_model = 'elastic'; % 本构模型类型
        
        % CFL条件参数
        enable_CFL = false;             % CFL条件开关
        CFL_number = 0.1;               % CFL数
        
        % 输出参数
        enable_hdf5_output = true;      % 启用HDF5输出
        hdf5_save_interval = 1000;      % HDF5保存间隔
        enable_vtk_output = false;      % 启用VTK输出
        vtk_save_interval = 1000;       % VTK保存间隔
        vtk_output_format = 'xml';      % VTK输出格式
        
        % 性能参数
        progress_interval = 500;        % 进度输出间隔
        plot_interval = 1000;           % 云图更新间隔
        enable_realtime_animation = false; % 启用实时动画
    end
    
    methods
        %% # 构造函数
        function obj = DefaultConfig(varargin)
            % DefaultConfig - 默认配置构造函数
            %
            % 语法:
            %   config = DefaultConfig()
            %   config = DefaultConfig('dtime', 1e-4, 'gravity', [0,-9.8])
            %
            % 输入参数:
            %   varargin - 参数名值对，支持所有属性设置
            %
            % 输出参数:
            %   config - DefaultConfig对象
            
            % 处理输入参数
            if nargin > 0
                for i = 1:2:length(varargin)
                    param_name = varargin{i};
                    param_value = varargin{i+1};
                    if isprop(obj, param_name)
                        obj.(param_name) = param_value;
                    else
                        warning('未知配置参数: %s', param_name);
                    end
                end
            end
        end
        
        %% # 配置验证方法
        function [is_valid, issues] = validate_config(obj)
            % validate_config - 验证配置参数的有效性
            %
            % 输出参数:
            %   is_valid - 配置是否有效
            %   issues - 问题描述数组
            
            issues = {};
            
            % 验证时间参数
            if obj.dtime <= 0
                issues{end+1} = '时间步长必须大于0';
            end
            
            if obj.target_total_time <= 0
                issues{end+1} = '目标总时间必须大于0';
            end
            
            % 验证重力参数
            if ~isnumeric(obj.gravity) || numel(obj.gravity) ~= 2
                issues{end+1} = '重力加速度必须是2元素数值向量';
            end
            
            % 验证求解器参数
            valid_solvers = {'explicit'};
            if ~ismember(obj.solver_type, valid_solvers)
                issues{end+1} = sprintf('求解器类型必须是: %s', strjoin(valid_solvers, ', '));
            end
            
            valid_mappings = {'standard', 'apic'};
            if ~ismember(obj.mapping_type, valid_mappings)
                issues{end+1} = sprintf('映射策略类型必须是: %s', strjoin(valid_mappings, ', '));
            end
            
            valid_shape_functions = {'standard', 'bspline_linear', 'bspline_quadratic', 'gimp'};
            if ~ismember(obj.shape_function_type, valid_shape_functions)
                issues{end+1} = sprintf('形函数类型必须是: %s', strjoin(valid_shape_functions, ', '));
            end
            
            % 验证输出参数
            if obj.hdf5_save_interval <= 0
                issues{end+1} = 'HDF5保存间隔必须大于0';
            end
            
            if obj.vtk_save_interval <= 0
                issues{end+1} = 'VTK保存间隔必须大于0';
            end
            
            valid_vtk_formats = {'xml', 'legacy'};
            if ~ismember(obj.vtk_output_format, valid_vtk_formats)
                issues{end+1} = sprintf('VTK输出格式必须是: %s', strjoin(valid_vtk_formats, ', '));
            end
            
            % 返回验证结果
            is_valid = isempty(issues);
            
            if ~is_valid
                warning('配置验证发现问题: %s', strjoin(issues, '; '));
            end
        end
        
        %% # 转换为结构体方法
        function config_struct = to_struct(obj)
            % to_struct - 将配置对象转换为结构体
            %
            % 输出参数:
            %   config_struct - 配置结构体
            
            config_struct = struct();
            props = properties(obj);
            for i = 1:length(props)
                config_struct.(props{i}) = obj.(props{i});
            end
        end
        
        %% # 从结构体创建配置方法
        function obj = from_struct(obj, config_struct)
            % from_struct - 从结构体更新配置
            %
            % 输入参数:
            %   config_struct - 配置结构体
            %
            % 输出参数:
            %   obj - 更新后的配置对象
            
            fields = fieldnames(config_struct);
            for i = 1:length(fields)
                field = fields{i};
                if isprop(obj, field)
                    obj.(field) = config_struct.(field);
                end
            end
        end
        
        %% # 显示配置信息方法
        function display_config(obj)
            % display_config - 显示配置信息
            %
            % 语法:
            %   config.display_config()
            
            fprintf('\n=== MPM默认配置信息 ===\n');
            
            % 时间参数
            fprintf('时间参数:\n');
            fprintf('  时间步长: %.2e s\n', obj.dtime);
            fprintf('  目标总时间: %.4f s\n', obj.target_total_time);
            
            % 物理参数
            fprintf('物理参数:\n');
            fprintf('  重力: [%.1f, %.1f] m/s²\n', obj.gravity(1), obj.gravity(2));
            
            % 求解器参数
            fprintf('求解器参数:\n');
            fprintf('  求解器类型: %s\n', obj.solver_type);
            fprintf('  映射策略: %s\n', obj.mapping_type);
            fprintf('  形函数类型: %s\n', obj.shape_function_type);
            fprintf('  边界类型: %s\n', obj.boundary_type);
            fprintf('  本构模型: %s\n', obj.constitutive_model);
            
            % CFL参数
            fprintf('CFL参数:\n');
            fprintf('  CFL条件: %s\n', mat2str(obj.enable_CFL));
            fprintf('  CFL数: %.2f\n', obj.CFL_number);
            
            % 输出参数
            fprintf('输出参数:\n');
            fprintf('  HDF5输出: %s (间隔: %d)\n', mat2str(obj.enable_hdf5_output), obj.hdf5_save_interval);
            fprintf('  VTK输出: %s (间隔: %d, 格式: %s)\n', mat2str(obj.enable_vtk_output), obj.vtk_save_interval, obj.vtk_output_format);
            
            % 性能参数
            fprintf('性能参数:\n');
            fprintf('  进度输出间隔: %d\n', obj.progress_interval);
            fprintf('  云图更新间隔: %d\n', obj.plot_interval);
            fprintf('  实时动画: %s\n', mat2str(obj.enable_realtime_animation));
            
            fprintf('========================\n\n');
        end
    end
end