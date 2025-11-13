% 配置管理器类
% 提供统一的配置参数管理和验证
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月
% ================================================================

classdef ConfigManager
    %% # 配置管理器类 - 统一配置参数管理
    
    methods (Static)
        %% # 创建默认模拟配置
        function config = create_simulation_config(varargin)
            % create_simulation_config - 创建默认模拟配置
            %
            % 语法:
            %   config = ConfigManager.create_simulation_config()
            %   config = ConfigManager.create_simulation_config('param1', value1, ...)
            %
            % 输入参数:
            %   参数对 - 可选的配置参数覆盖
            %
            % 输出参数:
            %   config - 模拟配置结构体
            
            % 默认配置 - 简化版本，只包含实际使用的参数
            config = struct(...
                'output_dir', './output', ...
                'save_interval', 100, ...
                'progress_interval', 50, ...
                'plot_interval', 100, ...
                'verbose', true, ...
                'enable_realtime_animation', false, ...
                'enable_CFL', true, ...
                'CFL_number', 0.1, ...
                'total_time', 5.0, ...
                'target_total_time', 5.0 ...
            );
            
            % 应用用户提供的参数
            if nargin > 0
                config = ConfigManager.apply_config_updates(config, varargin{:});
            end
        end
        
        
        %% # 应用配置更新
        function config = apply_config_updates(config, varargin)
            % apply_config_updates - 应用配置更新
            %
            % 语法:
            %   config = ConfigManager.apply_config_updates(config, 'param1', value1, ...)
            %
            % 输入参数:
            %   config - 原始配置结构体
            %   参数对 - 要更新的参数
            %
            % 输出参数:
            %   config - 更新后的配置结构体
            
            if mod(length(varargin), 2) ~= 0
                error('ConfigManager:InvalidArguments', '参数必须成对出现');
            end
            
            for i = 1:2:length(varargin)
                param_name = varargin{i};
                param_value = varargin{i+1};
                
                if isfield(config, param_name)
                    config.(param_name) = param_value;
                else
                    warning('ConfigManager:UnknownParameter', '未知配置参数: %s', param_name);
                    config.(param_name) = param_value;
                end
            end
        end
        
        %% # 验证模拟配置
        function [is_valid, issues] = validate_config(config, config_type)
            % validate_config - 验证配置参数
            %
            % 语法:
            %   [is_valid, issues] = ConfigManager.validate_config(config, config_type)
            %
            % 输入参数:
            %   config - 配置结构体
            %   config_type - 配置类型 ('simulation')
            %
            % 输出参数:
            %   is_valid - 是否有效
            %   issues - 问题描述数组
            
            issues = {};
            
            if strcmpi(config_type, 'simulation')
                % 检查必需字段
                required_fields = {'output_dir', 'save_interval', 'verbose'};
                for i = 1:length(required_fields)
                    if ~isfield(config, required_fields{i})
                        issues{end+1} = sprintf('缺少必需字段: %s', required_fields{i});
                    end
                end
                
                % 检查数值范围
                if isfield(config, 'save_interval') && config.save_interval <= 0
                    issues{end+1} = 'save_interval 必须大于0';
                end
                
                if isfield(config, 'CFL_number') && (config.CFL_number <= 0 || config.CFL_number > 1)
                    issues{end+1} = 'CFL_number 必须在 (0, 1] 范围内';
                end
            else
                issues{end+1} = sprintf('未知配置类型: %s', config_type);
            end
            
            is_valid = isempty(issues);
        end
        
    end
end