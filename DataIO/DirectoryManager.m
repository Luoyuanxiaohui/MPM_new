% 目录管理器类
% 专门负责MPM项目的输出目录结构管理
% 确保所有输出文件组织有序
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================

classdef DirectoryManager
    %% # 目录管理器类 - 专门负责输出目录管理
    
    properties (Constant)
        % 输出根目录（项目根目录外，避免与源代码混合）
        OUTPUT_ROOT = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'Output');
        
        % 案例类型
        CASE_BEAM = 'beam';
        CASE_SLOPE = 'slope';
        CASE_FREE_FALL = 'free_fall';
        CASE_SRF = 'srf';
        CASE_SLOPE_INSTABILITY = 'slope_instability';
        CASE_GRANULAR = 'granular';
        CASE_STRIP_FOOTING = 'strip_footing';
        
        % 输出类型子目录（按照新架构）
        SUBDIR_CONFIG = 'config';
        SUBDIR_RESULTS = 'results';
        SUBDIR_TEMP = 'temp';
        
        % 结果文件子目录
        SUBDIR_VTK = 'vtk';
        SUBDIR_JSON = 'json';
        SUBDIR_HDF5 = 'hdf5';
        SUBDIR_MAT = 'mat';
        SUBDIR_IMAGES = 'images';
        SUBDIR_VIDEOS = 'videos';
    end
    
    methods (Static)
        %% # 获取案例输出目录
        function output_dir = get_case_output_dir(case_type, varargin)
            % get_case_output_dir - 获取案例输出目录
            %
            % 语法:
            %   output_dir = DirectoryManager.get_case_output_dir(case_type)
            %   output_dir = DirectoryManager.get_case_output_dir(case_type, 'timestamp', true)
            %   output_dir = DirectoryManager.get_case_output_dir(case_type, 'output_type', 'vtk')
            %   output_dir = DirectoryManager.get_case_output_dir(case_type, 'category', 'results')
            %
            % 输入参数:
            %   case_type - 案例类型 ('beam', 'slope', 'free_fall', 'srf', 'slope_instability')
            %   varargin - 可选参数:
            %       'timestamp' - 是否添加时间戳 (默认: false)
            %       'subfolder' - 子文件夹名称
            %       'output_type' - 输出类型 ('vtk', 'json', 'hdf5', 'mat', 'images', 'videos')
            %       'category' - 目录类别 ('config', 'results', 'temp') (默认: 'results')
            %
            % 输出参数:
            %   output_dir - 输出目录路径
            
            % 解析可选参数
            p = inputParser;
            addParameter(p, 'timestamp', false, @islogical);
            addParameter(p, 'subfolder', '', @ischar);
            addParameter(p, 'output_type', '', @ischar);
            addParameter(p, 'category', 'results', @ischar);
            parse(p, varargin{:});
            
            % 创建基础目录
            base_dir = fullfile(DirectoryManager.OUTPUT_ROOT, case_type);
            
            % 添加时间戳
            if p.Results.timestamp
                timestamp = datestr(now, 'yyyymmdd_HHMMSS');
                base_dir = fullfile(base_dir, timestamp);
            end
            
            % 添加目录类别
            switch p.Results.category
                case 'config'
                    base_dir = fullfile(base_dir, DirectoryManager.SUBDIR_CONFIG);
                case 'results'
                    base_dir = fullfile(base_dir, DirectoryManager.SUBDIR_RESULTS);
                case 'temp'
                    base_dir = fullfile(base_dir, DirectoryManager.SUBDIR_TEMP);
                otherwise
                    % 使用默认的results目录
                    base_dir = fullfile(base_dir, DirectoryManager.SUBDIR_RESULTS);
            end
            
            % 添加输出类型子目录
            if ~isempty(p.Results.output_type)
                switch p.Results.output_type
                    case 'vtk'
                        base_dir = fullfile(base_dir, DirectoryManager.SUBDIR_VTK);
                    case 'json'
                        base_dir = fullfile(base_dir, DirectoryManager.SUBDIR_JSON);
                    case 'hdf5'
                        base_dir = fullfile(base_dir, DirectoryManager.SUBDIR_HDF5);
                    case 'mat'
                        base_dir = fullfile(base_dir, DirectoryManager.SUBDIR_MAT);
                    case 'images'
                        base_dir = fullfile(base_dir, DirectoryManager.SUBDIR_IMAGES);
                    case 'videos'
                        base_dir = fullfile(base_dir, DirectoryManager.SUBDIR_VIDEOS);
                    otherwise
                        % 使用自定义子目录
                        base_dir = fullfile(base_dir, p.Results.output_type);
                end
            end
            
            % 添加额外子文件夹
            if ~isempty(p.Results.subfolder)
                output_dir = fullfile(base_dir, p.Results.subfolder);
            else
                output_dir = base_dir;
            end
            
            % 确保目录存在
            DirectoryManager.ensure_directory_exists(output_dir);
            
            % 静默创建，移除调试输出
        end
        
        %% # 获取VTK输出目录
        function vtk_dir = get_vtk_output_dir(case_type, varargin)
            % get_vtk_output_dir - 获取VTK输出目录
            %
            % 语法:
            %   vtk_dir = DirectoryManager.get_vtk_output_dir(case_type)
            %   vtk_dir = DirectoryManager.get_vtk_output_dir(case_type, 'timestamp', true)
            %
            % 输入参数:
            %   case_type - 案例类型
            %   varargin - 可选参数
            %
            % 输出参数:
            %   vtk_dir - VTK输出目录路径
            
            vtk_dir = DirectoryManager.get_case_output_dir(case_type, ...
                'output_type', 'vtk', varargin{:});
        end
        
        %% # 获取JSON输出目录
        function json_dir = get_json_output_dir(case_type, varargin)
            % get_json_output_dir - 获取JSON输出目录
            %
            % 语法:
            %   json_dir = DirectoryManager.get_json_output_dir(case_type)
            %   json_dir = DirectoryManager.get_json_output_dir(case_type, 'timestamp', true)
            %
            % 输入参数:
            %   case_type - 案例类型
            %   varargin - 可选参数
            %
            % 输出参数:
            %   json_dir - JSON输出目录路径
            
            json_dir = DirectoryManager.get_case_output_dir(case_type, ...
                'output_type', 'json', varargin{:});
        end
        
        %% # 获取HDF5输出目录
        function hdf5_dir = get_hdf5_output_dir(case_type, varargin)
            % get_hdf5_output_dir - 获取HDF5输出目录
            %
            % 语法:
            %   hdf5_dir = DirectoryManager.get_hdf5_output_dir(case_type)
            %   hdf5_dir = DirectoryManager.get_hdf5_output_dir(case_type, 'timestamp', true)
            %
            % 输入参数:
            %   case_type - 案例类型
            %   varargin - 可选参数
            %
            % 输出参数:
            %   hdf5_dir - HDF5输出目录路径
            
            hdf5_dir = DirectoryManager.get_case_output_dir(case_type, ...
                'output_type', 'hdf5', varargin{:});
        end
        
        %% # 确保目录存在
        function ensure_directory_exists(dir_path)
            % ensure_directory_exists - 确保目录存在
            %
            % 输入参数:
            %   dir_path - 目录路径
            
            if ~exist(dir_path, 'dir')
                mkdir(dir_path);
                % 静默创建，移除调试输出
            end
        end
        
        %% # 清理输出目录
        function clean_output_dir(case_type, varargin)
            % clean_output_dir - 清理输出目录
            %
            % 语法:
            %   DirectoryManager.clean_output_dir(case_type)
            %   DirectoryManager.clean_output_dir(case_type, 'keep_structure', true)
            %   DirectoryManager.clean_output_dir(case_type, 'recursive', true)
            %
            % 输入参数:
            %   case_type - 案例类型
            %   varargin - 可选参数:
            %       'keep_structure' - 是否保留目录结构 (默认: false)
            %       'recursive' - 是否递归清理子目录 (默认: true)
            
            % 解析可选参数
            p = inputParser;
            addParameter(p, 'keep_structure', false, @islogical);
            addParameter(p, 'recursive', true, @islogical);
            parse(p, varargin{:});
            
            output_dir = DirectoryManager.get_case_output_dir(case_type);
            
            if exist(output_dir, 'dir')
                if p.Results.keep_structure
                    % 只删除文件，保留目录结构
                    if p.Results.recursive
                        % 递归删除所有文件
                        files = dir(fullfile(output_dir, '**', '*'));
                        for i = 1:length(files)
                            if ~files(i).isdir && ~strcmp(files(i).name, '.') && ~strcmp(files(i).name, '..')
                                delete(fullfile(files(i).folder, files(i).name));
                                % 静默删除，移除调试输出
                            end
                        end
                    else
                        % 只删除顶层文件
                        files = dir(output_dir);
                        for i = 1:length(files)
                            if ~files(i).isdir && ~strcmp(files(i).name, '.') && ~strcmp(files(i).name, '..')
                                delete(fullfile(output_dir, files(i).name));
                                % 静默删除，移除调试输出
                            end
                        end
                    end
                    % 静默清理，移除调试输出
                else
                    % 删除整个目录
                    rmdir(output_dir, 's');
                    % 静默删除，移除调试输出
                end
            end
        end
        
        %% # 获取输出文件路径
        function file_path = get_output_file(case_type, filename, varargin)
            % get_output_file - 获取输出文件路径
            %
            % 语法:
            %   file_path = DirectoryManager.get_output_file(case_type, filename)
            %   file_path = DirectoryManager.get_output_file(case_type, filename, 'subfolder', 'data')
            %
            % 输入参数:
            %   case_type - 案例类型
            %   filename - 文件名
            %   varargin - 可选参数
            
            output_dir = DirectoryManager.get_case_output_dir(case_type, varargin{:});
            file_path = fullfile(output_dir, filename);
        end
        
        %% # 显示输出目录结构
        function display_output_structure()
            % display_output_structure - 显示输出目录结构
            %
            % 说明:
            %   显示当前输出目录的结构和文件统计
            
            fprintf('\n=== 输出目录结构 ===\n');
            
            if ~exist(DirectoryManager.OUTPUT_ROOT, 'dir')
                fprintf('输出根目录不存在: %s\n', DirectoryManager.OUTPUT_ROOT);
                return;
            end
            
            % 获取所有案例目录
            case_dirs = dir(DirectoryManager.OUTPUT_ROOT);
            
            for i = 1:length(case_dirs)
                if case_dirs(i).isdir && ~strcmp(case_dirs(i).name, '.') && ~strcmp(case_dirs(i).name, '..')
                    case_dir = fullfile(DirectoryManager.OUTPUT_ROOT, case_dirs(i).name);
                    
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
                DirectoryManager.CASE_BEAM,
                DirectoryManager.CASE_SLOPE,
                DirectoryManager.CASE_FREE_FALL,
                DirectoryManager.CASE_SRF,
                DirectoryManager.CASE_SLOPE_INSTABILITY
            };
            
            for i = 1:length(case_types)
                DirectoryManager.get_case_output_dir(case_types{i});
            end
            
            fprintf('标准输出目录结构创建完成\n');
        end
    end
end