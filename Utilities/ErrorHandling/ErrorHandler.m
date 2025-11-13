% 通用错误处理类
% 提供统一的错误处理和异常管理
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月
% ================================================================

classdef ErrorHandler
    %% # 通用错误处理类 - 统一的错误处理机制
    
    properties (Constant)
        % 通用错误代码
        ERROR_INVALID_ARGUMENT = 'ErrorHandler:InvalidArgument';
        ERROR_INVALID_CONFIG = 'ErrorHandler:InvalidConfig';
        ERROR_FILE_NOT_FOUND = 'ErrorHandler:FileNotFound';
        ERROR_MEMORY_ALLOCATION = 'ErrorHandler:MemoryAllocation';
        ERROR_COMPUTATION_FAILED = 'ErrorHandler:ComputationFailed';
        ERROR_CONVERGENCE_FAILED = 'ErrorHandler:ConvergenceFailed';
        ERROR_PERMISSION_DENIED = 'ErrorHandler:PermissionDenied';
        ERROR_NETWORK_ERROR = 'ErrorHandler:NetworkError';
        ERROR_TIMEOUT = 'ErrorHandler:Timeout';
        ERROR_UNKNOWN = 'ErrorHandler:Unknown';
    end
    
    methods (Static)
        %% # 抛出不支持类型错误
        function throw_unsupported_type(factory_name, type)
            % throw_unsupported_type - 抛出不支持类型错误
            %
            % 语法:
            %   ErrorHandler.throw_unsupported_type(factory_name, type)
            %
            % 输入参数:
            %   factory_name - 工厂名称
            %   type - 不支持的类型
            
            error('%s: 不支持的类型 "%s"', factory_name, type);
        end
        
        %% # 抛出无效配置错误
        function throw_invalid_config(factory_name, message)
            % throw_invalid_config - 抛出无效配置错误
            %
            % 语法:
            %   ErrorHandler.throw_invalid_config(factory_name, message)
            %
            % 输入参数:
            %   factory_name - 工厂名称
            %   message - 错误消息
            
            error('%s: 配置无效 - %s', factory_name, message);
        end
        
        %% # 抛出无效参数错误
        function throw_invalid_argument(param_name, expected, actual)
            % throw_invalid_argument - 抛出无效参数错误
            %
            % 语法:
            %   ErrorHandler.throw_invalid_argument(param_name, expected, actual)
            %
            % 输入参数:
            %   param_name - 参数名称
            %   expected - 期望值描述
            %   actual - 实际值
            
            message = sprintf('参数 "%s" 无效。期望: %s，实际: %s', ...
                param_name, expected, mat2str(actual));
            error(ErrorHandler.ERROR_INVALID_ARGUMENT, message);
        end
        
        %% # 抛出文件未找到错误
        function throw_file_not_found(file_path)
            % throw_file_not_found - 抛出文件未找到错误
            %
            % 语法:
            %   ErrorHandler.throw_file_not_found(file_path)
            %
            % 输入参数:
            %   file_path - 文件路径
            
            message = sprintf('文件未找到: %s', file_path);
            error(ErrorHandler.ERROR_FILE_NOT_FOUND, message);
        end
        
        %% # 抛出内存分配错误
        function throw_memory_allocation(requested_size, available_memory)
            % throw_memory_allocation - 抛出内存分配错误
            %
            % 语法:
            %   ErrorHandler.throw_memory_allocation(requested_size, available_memory)
            %
            % 输入参数:
            %   requested_size - 请求的内存大小
            %   available_memory - 可用内存大小
            
            message = sprintf('内存分配失败。请求: %.2f MB，可用: %.2f MB', ...
                requested_size / 1e6, available_memory / 1e6);
            error(ErrorHandler.ERROR_MEMORY_ALLOCATION, message);
        end
        
        %% # 抛出计算失败错误
        function throw_computation_failed(operation, reason)
            % throw_computation_failed - 抛出计算失败错误
            %
            % 语法:
            %   ErrorHandler.throw_computation_failed(operation, reason)
            %
            % 输入参数:
            %   operation - 计算操作描述
            %   reason - 失败原因
            
            message = sprintf('计算失败: %s。原因: %s', operation, reason);
            error(ErrorHandler.ERROR_COMPUTATION_FAILED, message);
        end
        
        %% # 抛出收敛失败错误
        function throw_convergence_failed(algorithm, max_iterations, tolerance)
            % throw_convergence_failed - 抛出收敛失败错误
            %
            % 语法:
            %   ErrorHandler.throw_convergence_failed(algorithm, max_iterations, tolerance)
            %
            % 输入参数:
            %   algorithm - 算法名称
            %   max_iterations - 最大迭代次数
            %   tolerance - 收敛容差
            
            message = sprintf('算法 "%s" 在 %d 次迭代内未收敛到容差 %.2e', ...
                algorithm, max_iterations, tolerance);
            error(ErrorHandler.ERROR_CONVERGENCE_FAILED, message);
        end
        
        %% # 抛出权限拒绝错误
        function throw_permission_denied(resource, required_permission)
            % throw_permission_denied - 抛出权限拒绝错误
            %
            % 语法:
            %   ErrorHandler.throw_permission_denied(resource, required_permission)
            %
            % 输入参数:
            %   resource - 资源名称
            %   required_permission - 所需权限
            
            message = sprintf('访问资源 "%s" 被拒绝。需要权限: %s', ...
                resource, required_permission);
            error(ErrorHandler.ERROR_PERMISSION_DENIED, message);
        end
        
        %% # 抛出超时错误
        function throw_timeout(operation, timeout_duration)
            % throw_timeout - 抛出超时错误
            %
            % 语法:
            %   ErrorHandler.throw_timeout(operation, timeout_duration)
            %
            % 输入参数:
            %   operation - 操作描述
            %   timeout_duration - 超时时间（秒）
            
            message = sprintf('操作 "%s" 在 %.1f 秒后超时', operation, timeout_duration);
            error(ErrorHandler.ERROR_TIMEOUT, message);
        end
        
        %% # 安全执行函数
        function result = safe_execute(func_handle, varargin)
            % safe_execute - 安全执行函数，捕获异常
            %
            % 语法:
            %   result = ErrorHandler.safe_execute(func_handle, varargin)
            %
            % 输入参数:
            %   func_handle - 函数句柄
            %   varargin - 函数参数
            %
            % 输出参数:
            %   result - 函数结果，如果失败则返回空
            
            try
                result = func_handle(varargin{:});
            catch ME
                warning('安全执行失败: %s', ME.message);
                result = [];
            end
        end
        
        %% # 带重试的执行函数
        function result = execute_with_retry(func_handle, max_retries, varargin)
            % execute_with_retry - 带重试的执行函数
            %
            % 语法:
            %   result = ErrorHandler.execute_with_retry(func_handle, max_retries, varargin)
            %
            % 输入参数:
            %   func_handle - 函数句柄
            %   max_retries - 最大重试次数
            %   varargin - 函数参数
            %
            % 输出参数:
            %   result - 函数结果
            
            for attempt = 1:max_retries
                try
                    result = func_handle(varargin{:});
                    return;
                catch ME
                    if attempt == max_retries
                        rethrow(ME);
                    else
                        warning('尝试 %d/%d 失败: %s，正在重试...', ...
                            attempt, max_retries, ME.message);
                        pause(1); % 等待1秒后重试
                    end
                end
            end
        end
        
        %% # 验证文件存在
        function is_valid = validate_file_exists(file_path)
            % validate_file_exists - 验证文件存在
            %
            % 语法:
            %   is_valid = ErrorHandler.validate_file_exists(file_path)
            %
            % 输入参数:
            %   file_path - 文件路径
            %
            % 输出参数:
            %   is_valid - 文件是否存在
            
            is_valid = exist(file_path, 'file') == 2;
            if ~is_valid
                warning('文件不存在: %s', file_path);
            end
        end
        
        %% # 验证目录存在
        function is_valid = validate_directory_exists(dir_path)
            % validate_directory_exists - 验证目录存在
            %
            % 语法:
            %   is_valid = ErrorHandler.validate_directory_exists(dir_path)
            %
            % 输入参数:
            %   dir_path - 目录路径
            %
            % 输出参数:
            %   is_valid - 目录是否存在
            
            is_valid = exist(dir_path, 'dir') == 7;
            if ~is_valid
                warning('目录不存在: %s', dir_path);
            end
        end
        
        %% # 验证数值范围
        function is_valid = validate_numeric_range(value, min_val, max_val, param_name)
            % validate_numeric_range - 验证数值范围
            %
            % 语法:
            %   is_valid = ErrorHandler.validate_numeric_range(value, min_val, max_val, param_name)
            %
            % 输入参数:
            %   value - 要验证的值
            %   min_val - 最小值
            %   max_val - 最大值
            %   param_name - 参数名称
            %
            % 输出参数:
            %   is_valid - 是否在范围内
            
            is_valid = (value >= min_val) && (value <= max_val);
            if ~is_valid
                warning('参数 "%s" 超出范围 [%.2e, %.2e]，实际值: %.2e', ...
                    param_name, min_val, max_val, value);
            end
        end
        
        %% # 验证字符串选项
        function is_valid = validate_string_option(value, valid_options, param_name)
            % validate_string_option - 验证字符串选项
            %
            % 语法:
            %   is_valid = ErrorHandler.validate_string_option(value, valid_options, param_name)
            %
            % 输入参数:
            %   value - 要验证的字符串
            %   valid_options - 有效选项列表
            %   param_name - 参数名称
            %
            % 输出参数:
            %   is_valid - 是否是有效选项
            
            is_valid = ismember(value, valid_options);
            if ~is_valid
                warning('参数 "%s" 无效。有效选项: %s，实际值: %s', ...
                    param_name, strjoin(valid_options, ', '), value);
            end
        end
        
        %% # 获取错误堆栈信息
        function stack_info = get_error_stack(ME)
            % get_error_stack - 获取错误堆栈信息
            %
            % 语法:
            %   stack_info = ErrorHandler.get_error_stack(ME)
            %
            % 输入参数:
            %   ME - MException对象
            %
            % 输出参数:
            %   stack_info - 堆栈信息结构体数组
            
            stack = ME.stack;
            stack_info = struct('file', {}, 'name', {}, 'line', {});
            
            for i = 1:length(stack)
                [~, filename, ext] = fileparts(stack(i).file);
                stack_info(i).file = [filename, ext];
                stack_info(i).name = stack(i).name;
                stack_info(i).line = stack(i).line;
            end
        end
        
        %% # 格式化错误信息
        function formatted_message = format_error_message(ME, include_stack)
            % format_error_message - 格式化错误信息
            %
            % 语法:
            %   formatted_message = ErrorHandler.format_error_message(ME, include_stack)
            %
            % 输入参数:
            %   ME - MException对象
            %   include_stack - 是否包含堆栈信息
            %
            % 输出参数:
            %   formatted_message - 格式化的错误消息
            
            if nargin < 2
                include_stack = false;
            end
            
            formatted_message = sprintf('错误: %s\n标识符: %s', ...
                ME.message, ME.identifier);
            
            if include_stack && ~isempty(ME.stack)
                stack_info = ErrorHandler.get_error_stack(ME);
                formatted_message = [formatted_message, sprintf('\n堆栈跟踪:')];
                for i = 1:length(stack_info)
                    formatted_message = [formatted_message, sprintf('\n  %s (%s:%d)', ...
                        stack_info(i).name, stack_info(i).file, stack_info(i).line)];
                end
            end
        end
        
        %% # 记录错误到日志
        function log_error(ME, log_file)
            % log_error - 记录错误到日志
            %
            % 语法:
            %   ErrorHandler.log_error(ME, log_file)
            %
            % 输入参数:
            %   ME - MException对象
            %   log_file - 日志文件路径
            
            if nargin < 2
                log_file = 'error_log.txt';
            end
            
            timestamp = datestr(now, 'yyyy-mm-dd HH:MM:SS');
            formatted_message = ErrorHandler.format_error_message(ME, true);
            
            log_entry = sprintf('[%s]\n%s\n\n', timestamp, formatted_message);
            
            try
                fid = fopen(log_file, 'a');
                if fid == -1
                    warning('无法打开日志文件: %s', log_file);
                    return;
                end
                fprintf(fid, '%s', log_entry);
                fclose(fid);
            catch
                warning('记录错误到日志失败');
            end
        end
    end
end