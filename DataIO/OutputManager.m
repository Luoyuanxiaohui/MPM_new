% 输出管理器类
% 统一管理MPM项目的输出目录结构
% 确保所有输出文件组织有序
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================

classdef OutputManager
    %% # 输出管理器类 - 统一输出目录管理
    
    properties (Constant)
        % 输出根目录
        OUTPUT_ROOT = './Output';
        
        % 案例类型
        CASE_BEAM = 'beam';
        CASE_SLOPE = 'slope';
        CASE_FREE_FALL = 'free_fall';
        CASE_SRF = 'srf';
        CASE_SLOPE_INSTABILITY = 'slope_instability';
        CASE_GRANULAR = 'granular';
        CASE_STRIP_FOOTING = 'strip_footing';
    end
    
    methods (Static)
        %% # 获取案例输出目录
        function output_dir = get_case_output_dir(case_type, varargin)
            % get_case_output_dir - 获取案例输出目录
            %
            % 语法:
            %   output_dir = OutputManager.get_case_output_dir(case_type)
            %   output_dir = OutputManager.get_case_output_dir(case_type, 'timestamp', true)
            %
            % 输入参数:
            %   case_type - 案例类型 ('beam', 'slope', 'free_fall', 'srf', 'slope_instability')
            %   varargin - 可选参数:
            %       'timestamp' - 是否添加时间戳 (默认: false)
            %       'subfolder' - 子文件夹名称
            %
            % 输出参数:
            %   output_dir - 输出目录路径
            
            % 解析可选参数
            p = inputParser;
            addParameter(p, 'timestamp', false, @islogical);
            addParameter(p, 'subfolder', '', @ischar);
            parse(p, varargin{:});
            
            % 创建基础目录
            base_dir = fullfile(OutputManager.OUTPUT_ROOT, case_type);
            
            % 添加时间戳
            if p.Results.timestamp
                timestamp = datestr(now, 'yyyymmdd_HHMMSS');
                base_dir = fullfile(base_dir, timestamp);
            end
            
            % 添加子文件夹
            if ~isempty(p.Results.subfolder)
                output_dir = fullfile(base_dir, p.Results.subfolder);
            else
                output_dir = base_dir;
            end
            
            % 确保目录存在
            OutputManager.ensure_directory_exists(output_dir);
            
            fprintf('输出目录: %s\n', output_dir);
        end
        
        %% # 确保目录存在
        function ensure_directory_exists(dir_path)
            % ensure_directory_exists - 确保目录存在
            %
            % 输入参数:
            %   dir_path - 目录路径
            
            if ~exist(dir_path, 'dir')
                mkdir(dir_path);
                fprintf('创建目录: %s\n', dir_path);
            end
        end
        
        %% # 清理输出目录
        function clean_output_dir(case_type, varargin)
            % clean_output_dir - 清理输出目录
            %
            % 语法:
            %   OutputManager.clean_output_dir(case_type)
            %   OutputManager.clean_output_dir(case_type, 'keep_structure', true)
            %
            % 输入参数:
            %   case_type - 案例类型
            %   varargin - 可选参数:
            %       'keep_structure' - 是否保留目录结构 (默认: false)
            
            % 解析可选参数
            p = inputParser;
            addParameter(p, 'keep_structure', false, @islogical);
            parse(p, varargin{:});
            
            output_dir = OutputManager.get_case_output_dir(case_type);
            
            if exist(output_dir, 'dir')
                if p.Results.keep_structure
                    % 只删除文件，保留目录结构
                    files = dir(output_dir);
                    for i = 1:length(files)
                        if ~files(i).isdir && ~strcmp(files(i).name, '.') && ~strcmp(files(i).name, '..')
                            delete(fullfile(output_dir, files(i).name));
                        end
                    end
                    fprintf('清理文件: %s\n', output_dir);
                else
                    % 删除整个目录
                    rmdir(output_dir, 's');
                    fprintf('删除目录: %s\n', output_dir);
                end
            end
        end
        
        %% # 获取输出文件路径
        function file_path = get_output_file(case_type, filename, varargin)
            % get_output_file - 获取输出文件路径
            %
            % 语法:
            %   file_path = OutputManager.get_output_file(case_type, filename)
            %   file_path = OutputManager.get_output_file(case_type, filename, 'subfolder', 'data')
            %
            % 输入参数:
            %   case_type - 案例类型
            %   filename - 文件名
            %   varargin - 可选参数
            
            output_dir = OutputManager.get_case_output_dir(case_type, varargin{:});
            file_path = fullfile(output_dir, filename);
        end
        
        %% # 显示输出目录结构
        function display_output_structure()
            % display_output_structure - 显示输出目录结构
            %
            % 说明:
            %   显示当前输出目录的结构和文件统计
            
            fprintf('\n=== 输出目录结构 ===\n');
            
            if ~exist(OutputManager.OUTPUT_ROOT, 'dir')
                fprintf('输出根目录不存在: %s\n', OutputManager.OUTPUT_ROOT);
                return;
            end
            
            % 获取所有案例目录
            case_dirs = dir(OutputManager.OUTPUT_ROOT);
            
            for i = 1:length(case_dirs)
                if case_dirs(i).isdir && ~strcmp(case_dirs(i).name, '.') && ~strcmp(case_dirs(i).name, '..')
                    case_dir = fullfile(OutputManager.OUTPUT_ROOT, case_dirs(i).name);
                    
                    % 统计文件数量
                    files = dir(case_dir);
                    file_count = sum(~[files.isdir]);
                    
                    % 计算总大小
                    total_size = 0;
                    for j = 1:length(files)
                        if ~files(j).isdir
                            total_size = total_size + files(j).bytes;
                        end
                    end
                    
                    fprintf('  %s: %d 文件, %.2f MB\n', ...
                        case_dirs(i).name, file_count, total_size / 1024 / 1024);
                    
                    % 显示子目录
                    subdirs = dir(case_dir);
                    for j = 1:length(subdirs)
                        if subdirs(j).isdir && ~strcmp(subdirs(j).name, '.') && ~strcmp(subdirs(j).name, '..')
                            subdir_path = fullfile(case_dir, subdirs(j).name);
                            subfiles = dir(subdir_path);
                            subfile_count = sum(~[subfiles.isdir]);
                            
                            if subfile_count > 0
                                fprintf('    └── %s: %d 文件\n', subdirs(j).name, subfile_count);
                            end
                        end
                    end
                end
            end
        end
        
        %% # 创建标准输出目录
        function create_standard_structure()
            % create_standard_structure - 创建标准输出目录结构
            %
            % 说明:
            %   创建所有标准案例的输出目录
            
            fprintf('创建标准输出目录结构...\n');
            
            case_types = {
                OutputManager.CASE_BEAM,
                OutputManager.CASE_SLOPE,
                OutputManager.CASE_FREE_FALL,
                OutputManager.CASE_SRF,
                OutputManager.CASE_SLOPE_INSTABILITY
            };
            
            for i = 1:length(case_types)
                OutputManager.get_case_output_dir(case_types{i});
            end
            
            fprintf('标准输出目录结构创建完成\n');
        end
    end
end