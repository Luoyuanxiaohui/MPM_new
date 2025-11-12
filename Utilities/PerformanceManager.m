
% 性能管理器类
% 专门负责MPM模拟的性能统计、分析和报告生成
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================

classdef PerformanceManager
    %% # 性能管理器类 - 专门负责性能统计和分析
    
    properties (SetAccess = public, GetAccess = public)
        % 性能统计信息
        performance_stats = struct();
        
        % 性能分析配置
        enable_detailed_analysis = true;
        enable_memory_tracking = true;
        enable_optimization_suggestions = true;
    end
    
    methods
        %% # 构造函数
        function obj = PerformanceManager(varargin)
            % PerformanceManager - 性能管理器构造函数
            %
            % 语法:
            %   pm = PerformanceManager()
            %   pm = PerformanceManager('enable_detailed_analysis', false)
            %
            % 输入参数:
            %   varargin - 可选参数名值对
            %
            % 输出参数:
            %   pm - PerformanceManager对象
            
            % 解析可选参数
            p = inputParser;
            addParameter(p, 'enable_detailed_analysis', true, @islogical);
            addParameter(p, 'enable_memory_tracking', true, @islogical);
            addParameter(p, 'enable_optimization_suggestions', true, @islogical);
            parse(p, varargin{:});
            
            % 设置配置参数
            obj.enable_detailed_analysis = p.Results.enable_detailed_analysis;
            obj.enable_memory_tracking = p.Results.enable_memory_tracking;
            obj.enable_optimization_suggestions = p.Results.enable_optimization_suggestions;
            
            % 初始化性能统计
            obj = obj.initialize_performance_stats();
            
            fprintf('性能管理器已创建\n');
        end
        
        %% # 初始化性能统计方法
        function obj = initialize_performance_stats(obj)
            % initialize_performance_stats - 初始化性能统计结构体
            %
            % 语法:
            %   obj = obj.initialize_performance_stats()
            %
            % 输出参数:
            %   obj - 更新后的PerformanceManager对象
            
            obj.performance_stats.P2G = 0;           % P2G映射时间
            obj.performance_stats.G2P = 0;           % G2P映射时间
            obj.performance_stats.Boundary = 0;      % 边界条件时间
            obj.performance_stats.Constitutive = 0;  % 本构模型时间
            obj.performance_stats.ShapeFunction = 0; % 形函数计算时间
            obj.performance_stats.Total = 0;         % 总计算时间
            obj.performance_stats.Steps = 0;         % 总步数
            obj.performance_stats.MemoryUsage = 0;   % 内存使用量
            obj.performance_stats.MaxMemory = 0;     % 最大内存使用量
            obj.performance_stats.StartTime = 0;     % 模拟开始时间
        end
        
        %% # 更新性能统计方法
        function obj = update_performance_stats(obj, module_name, time_elapsed, varargin)
            % update_performance_stats - 更新性能统计
            %
            % 语法:
            %   obj = obj.update_performance_stats(module_name, time_elapsed)
            %   obj = obj.update_performance_stats(module_name, time_elapsed, 'memory_usage', mem_usage)
            %
            % 输入参数:
            %   module_name - 模块名称 ('P2G', 'G2P', 'Boundary', 'Constitutive', 'ShapeFunction')
            %   time_elapsed - 耗时（秒）
            %   varargin - 可选参数:
            %       'memory_usage' - 内存使用量（字节）
            %       'step_count' - 步数
            %
            % 输出参数:
            %   obj - 更新后的PerformanceManager对象
            
            % 更新模块时间
            if isfield(obj.performance_stats, module_name)
                obj.performance_stats.(module_name) = obj.performance_stats.(module_name) + time_elapsed;
            end
            
            % 更新总时间
            obj.performance_stats.Total = obj.performance_stats.Total + time_elapsed;
            
            % 更新内存使用量（如果提供）
            if nargin >= 4 && strcmp(varargin{1}, 'memory_usage')
                mem_usage = varargin{2};
                obj.performance_stats.MemoryUsage = mem_usage;
                obj.performance_stats.MaxMemory = max(obj.performance_stats.MaxMemory, mem_usage);
            end
            
            % 更新步数（如果提供）
            if nargin >= 6 && strcmp(varargin{3}, 'step_count')
                obj.performance_stats.Steps = varargin{4};
            end
        end
        
        %% # 显示性能报告方法
        function display_performance_report(obj)
            % display_performance_report - 显示性能统计报告
            %
            % 语法:
            %   obj.display_performance_report()
            %
            % 说明:
            %   显示模拟过程中的各项性能统计信息，包括总计算时间、平均每步时间、
            %   各模块计算时间等
            
            fprintf('\n=== MPM模拟性能报告 ===\n');
            fprintf('总计算时间: %.4f s\n', obj.performance_stats.Total);
            fprintf('总步数: %d\n', obj.performance_stats.Steps);
            
            if obj.performance_stats.Steps > 0
                fprintf('平均每步时间: %.6f s\n', obj.performance_stats.Total / obj.performance_stats.Steps);
            else
                fprintf('平均每步时间: N/A\n');
            end
            
            fprintf('P2G映射时间: %.4f s\n', obj.performance_stats.P2G);
            fprintf('G2P映射时间: %.4f s\n', obj.performance_stats.G2P);
            fprintf('边界条件时间: %.4f s\n', obj.performance_stats.Boundary);
            fprintf('形函数计算时间: %.4f s\n', obj.performance_stats.ShapeFunction);
            fprintf('本构模型时间: %.4f s\n', obj.performance_stats.Constitutive);
            
            % 计算各模块时间占比
            if obj.performance_stats.Total > 0
                fprintf('\n--- 各模块时间占比 ---\n');
                fprintf('P2G映射: %.1f%%\n', obj.performance_stats.P2G / obj.performance_stats.Total * 100);
                fprintf('G2P映射: %.1f%%\n', obj.performance_stats.G2P / obj.performance_stats.Total * 100);
                fprintf('形函数计算: %.1f%%\n', obj.performance_stats.ShapeFunction / obj.performance_stats.Total * 100);
                fprintf('本构模型: %.1f%%\n', obj.performance_stats.Constitutive / obj.performance_stats.Total * 100);
                fprintf('边界条件: %.1f%%\n', obj.performance_stats.Boundary / obj.performance_stats.Total * 100);
                fprintf('其他: %.1f%%\n', (obj.performance_stats.Total - obj.performance_stats.P2G - obj.performance_stats.G2P - ...
                    obj.performance_stats.ShapeFunction - obj.performance_stats.Constitutive - obj.performance_stats.Boundary) / obj.performance_stats.Total * 100);
            end
            
            % 内存使用信息
            if obj.enable_memory_tracking && obj.performance_stats.MaxMemory > 0
                fprintf('\n--- 内存使用分析 ---\n');
                fprintf('峰值内存使用: %.2f MB\n', obj.performance_stats.MaxMemory / 1024^2);
                fprintf('平均内存使用: %.2f MB\n', obj.performance_stats.MemoryUsage / 1024^2);
            end
            
            % 性能优化建议
            if obj.enable_optimization_suggestions
                obj.display_optimization_suggestions();
            end
        end
        
        %% # 详细性能分析方法
        function detailed_performance_analysis(obj)
            % detailed_performance_analysis - 详细性能分析
            %
            % 语法:
            %   obj.detailed_performance_analysis()
            %
            % 说明:
            %   提供详细的性能分析，包括内存使用、计算效率、瓶颈识别等
            
            if ~obj.enable_detailed_analysis
                fprintf('详细性能分析已禁用\n');
                return;
            end
            
            fprintf('\n=== 详细性能分析报告 ===\n');
            
            % 基础性能指标
            total_time = obj.performance_stats.Total;
            total_steps = obj.performance_stats.Steps;
            
            if total_steps > 0
                avg_step_time = total_time / total_steps;
                efficiency = total_steps / total_time;
            else
                avg_step_time = 0;
                efficiency = 0;
            end
            
            fprintf('基础性能指标:\n');
            fprintf('  总计算时间: %.4f s\n', total_time);
            fprintf('  总步数: %d\n', total_steps);
            fprintf('  平均每步时间: %.6f s\n', avg_step_time);
            fprintf('  计算效率: %.2f 步/秒\n', efficiency);
            
            % 内存使用分析
            if obj.enable_memory_tracking && obj.performance_stats.MaxMemory > 0
                fprintf('\n内存使用分析:\n');
                fprintf('  峰值内存使用: %.2f MB\n', obj.performance_stats.MaxMemory / 1024^2);
                fprintf('  平均内存使用: %.2f MB\n', obj.performance_stats.MemoryUsage / 1024^2);
            end
            
            % 模块性能分析
            fprintf('\n模块性能分析:\n');
            modules = {'P2G', 'G2P', 'ShapeFunction', 'Constitutive', 'Boundary'};
            module_names = {'P2G映射', 'G2P映射', '形函数计算', '本构模型', '边界条件'};
            
            for i = 1:length(modules)
                if isfield(obj.performance_stats, modules{i})
                    module_time = obj.performance_stats.(modules{i});
                    percentage = module_time / total_time * 100;
                    fprintf('  %s: %.4f s (%.1f%%)\n', module_names{i}, module_time, percentage);
                end
            end
            
            % 性能瓶颈识别
            if total_time > 0
                fprintf('\n性能瓶颈识别:\n');
                [max_time, max_idx] = max([obj.performance_stats.P2G, obj.performance_stats.G2P, ...
                    obj.performance_stats.ShapeFunction, obj.performance_stats.Constitutive, obj.performance_stats.Boundary]);
                bottleneck_modules = {'P2G映射', 'G2P映射', '形函数计算', '本构模型', '边界条件'};
                fprintf('  主要瓶颈: %s (%.1f%%)\n', bottleneck_modules{max_idx}, max_time / total_time * 100);
            end
            
            % 优化建议
            if obj.enable_optimization_suggestions
                obj.display_detailed_optimization_suggestions();
            end
        end
        
        %% # 导出性能数据
        function export_performance_data(obj, filename)
            % export_performance_data - 导出性能数据到文件
            %
            % 语法:
            %   obj.export_performance_data(filename)
            %
            % 参数:
            %   filename - 输出文件名
            %
            % 说明:
            %   将性能统计数据导出到指定的文件中，便于后续分析
            
            if nargin < 2
                filename = 'performance_data.mat';
            end
            
            % 创建性能数据结构
            performance_data = struct();
            performance_data.total_time = obj.performance_stats.Total;
            performance_data.total_steps = obj.performance_stats.Steps;
            
            if obj.performance_stats.Steps > 0
                performance_data.avg_step_time = obj.performance_stats.Total / obj.performance_stats.Steps;
            else
                performance_data.avg_step_time = 0;
            end
            
            performance_data.p2g_time = obj.performance_stats.P2G;
            performance_data.g2p_time = obj.performance_stats.G2P;
            performance_data.shape_function_time = obj.performance_stats.ShapeFunction;
            performance_data.constitutive_time = obj.performance_stats.Constitutive;
            performance_data.boundary_time = obj.performance_stats.Boundary;
            
            % 添加时间戳
            performance_data.timestamp = datetime('now');
            performance_data.simulation_name = class(obj);
            
            % 保存到文件
            save(filename, 'performance_data');
            fprintf('性能数据已导出到: %s\n', filename);
        end
        
        %% # 生成性能报告
        function generate_performance_report(obj, report_filename)
            % generate_performance_report - 生成性能报告
            %
            % 语法:
            %   obj.generate_performance_report(report_filename)
            %
            % 参数:
            %   report_filename - 报告文件名
            %
            % 说明:
            %   生成详细的性能分析报告，包括性能指标、瓶颈分析和优化建议
            
            if nargin < 2
                report_filename = 'performance_report.txt';
            end
            
            % 打开文件写入报告
            fid = fopen(report_filename, 'w');
            if fid == -1
                error('无法创建性能报告文件: %s', report_filename);
            end
            
            % 写入报告头部
            fprintf(fid, '=== MPM模拟性能分析报告 ===\n');
            fprintf(fid, '生成时间: %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
            fprintf(fid, '模拟名称: %s\n\n', class(obj));
            
            % 基础性能指标
            total_time = obj.performance_stats.Total;
            total_steps = obj.performance_stats.Steps;
            
            if total_steps > 0
                avg_step_time = total_time / total_steps;
                efficiency = total_steps / total_time;
            else
                avg_step_time = 0;
                efficiency = 0;
            end
            
            fprintf(fid, '基础性能指标:\n');
            fprintf(fid, '  总计算时间: %.4f s\n', total_time);
            fprintf(fid, '  总步数: %d\n', total_steps);
            fprintf(fid, '  平均每步时间: %.6f s\n', avg_step_time);
            fprintf(fid, '  计算效率: %.2f 步/秒\n\n', efficiency);
            
            % 模块性能分析
            fprintf(fid, '模块性能分析:\n');
            modules = {'P2G', 'G2P', 'ShapeFunction', 'Constitutive', 'Boundary'};
            module_names = {'P2G映射', 'G2P映射', '形函数计算', '本构模型', '边界条件'};
            
            for i = 1:length(modules)
                if isfield(obj.performance_stats, modules{i})
                    module_time = obj.performance_stats.(modules{i});
                    percentage = module_time / total_time * 100;
                    fprintf(fid, '  %s: %.4f s (%.1f%%)\n', module_names{i}, module_time, percentage);
                end
            end
            
            % 性能瓶颈识别
            if total_time > 0
                fprintf(fid, '\n性能瓶颈识别:\n');
                [max_time, max_idx] = max([obj.performance_stats.P2G, obj.performance_stats.G2P, ...
                    obj.performance_stats.ShapeFunction, obj.performance_stats.Constitutive, obj.performance_stats.Boundary]);
                bottleneck_modules = {'P2G映射', 'G2P映射', '形函数计算', '本构模型', '边界条件'};
                fprintf(fid, '  主要瓶颈: %s (%.1f%%)\n\n', bottleneck_modules{max_idx}, max_time / total_time * 100);
            end
            
            % 优化建议
            if obj.enable_optimization_suggestions
                fprintf(fid, '优化建议:\n');
                if obj.performance_stats.ShapeFunction / total_time > 0.3
                    fprintf(fid, '  • 形函数计算占比过高，建议优化形函数算法\n');
                end
                if obj.performance_stats.P2G / total_time > 0.4
                    fprintf(fid, '  • P2G映射占比过高，建议优化映射策略\n');
                end
                if obj.performance_stats.G2P / total_time > 0.4
                    fprintf(fid, '  • G2P映射占比过高，建议优化映射策略\n');
                end
                if avg_step_time > 0.1
                    fprintf(fid, '  • 单步计算时间过长，建议优化算法或减少质点数量\n');
                end
            end
            
            % 关闭文件
            fclose(fid);
            fprintf('性能报告已生成: %s\n', report_filename);
        end
        
        %% # 重置性能统计
        function obj = reset_performance_stats(obj)
            % reset_performance_stats - 重置性能统计
            %
            % 语法:
            %   obj = obj.reset_performance_stats()
            %
            % 输出参数:
            %   obj - 重置后的PerformanceManager对象
            
            obj = obj.initialize_performance_stats();
            fprintf('性能统计已重置\n');
        end
    end
    
    methods (Access = private)
        %% # 显示优化建议（私有方法）
        function display_optimization_suggestions(obj)
            % display_optimization_suggestions - 显示性能优化建议
            %
            % 说明:
            %   根据性能统计数据提供针对性的优化建议
            
            total_time = obj.performance_stats.Total;
            total_steps = obj.performance_stats.Steps;
            
            if total_steps > 0
                avg_step_time = total_time / total_steps;
            else
                avg_step_time = 0;
            end
            
            fprintf('\n--- 性能优化建议 ---\n');
            
            if obj.performance_stats.ShapeFunction / total_time > 0.3
                fprintf('⚠️ 形函数计算时间占比过高，考虑优化形函数算法\n');
            end
            if obj.performance_stats.P2G / total_time > 0.4
                fprintf('⚠️ P2G映射时间占比过高，考虑优化映射策略\n');
            end
            if obj.performance_stats.G2P / total_time > 0.4
                fprintf('⚠️ G2P映射时间占比过高，考虑优化映射策略\n');
            end
            if avg_step_time > 0.1
                fprintf('⚠️ 单步计算时间过长，考虑优化算法或减少质点数量\n');
            end
        end
        
        %% # 显示详细优化建议（私有方法）
        function display_detailed_optimization_suggestions(obj)
            % display_detailed_optimization_suggestions - 显示详细优化建议
            %
            % 说明:
            %   提供更详细的性能优化建议
            
            total_time = obj.performance_stats.Total;
            total_steps = obj.performance_stats.Steps;
            
            if total_steps > 0
                avg_step_time = total_time / total_steps;
            else
                avg_step_time = 0;
            end
            
            fprintf('\n优化建议:\n');
            if obj.performance_stats.ShapeFunction / total_time > 0.3
                fprintf('  • 形函数计算占比过高，建议:\n');
                fprintf('    - 检查形函数算法复杂度\n');
                fprintf('    - 考虑使用更简单的形函数类型\n');
                fprintf('    - 优化形函数计算中的循环结构\n');
            end
            
            if obj.performance_stats.P2G / total_time > 0.4
                fprintf('  • P2G映射占比过高，建议:\n');
                fprintf('    - 优化映射算法\n');
                fprintf('    - 减少无效网格节点计算\n');
                fprintf('    - 使用更高效的映射策略\n');
            end
            
            if obj.performance_stats.G2P / total_time > 0.4
                fprintf('  • G2P映射占比过高，建议:\n');
                fprintf('    - 优化映射算法\n');
                fprintf('    - 减少重复计算\n');
                fprintf('    - 使用更高效的映射策略\n');
            end
            
            if avg_step_time > 0.1
                fprintf('  • 单步计算时间过长，建议:\n');
                fprintf('    - 减少质点数量\n');
                fprintf('    - 优化算法复杂度\n');
                fprintf('    - 考虑并行计算\n');
            end
        end
    end
end
            
