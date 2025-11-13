% cleanup_outputs - 清理MPM项目输出文件
% 自动清理输出目录中的临时文件和旧结果
%
% 作者: Zi-Qi Luo
% 创建时间: 2025年11月13日
% ================================================================
function cleanup_outputs(cleanup_type)
    % cleanup_outputs - 清理输出文件
    %
    % 语法:
    %   cleanup_outputs()              % 交互式清理
    %   cleanup_outputs('temp')        % 只清理临时文件
    %   cleanup_outputs('all')         % 清理所有输出文件
    %   cleanup_outputs('archive')     % 清理存档文件
    %
    % 输入参数:
    %   cleanup_type - 清理类型: 'temp', 'all', 'archive'
    %
    % 说明:
    %   自动清理输出目录中的文件，释放磁盘空间
    
    if nargin < 1
        cleanup_type = 'interactive';
    end
    
    fprintf('开始清理MPM输出文件...\n');
    
    % 获取项目根目录
    project_root = fileparts(mfilename('fullpath'));
    project_root = fileparts(project_root); % 回到项目根目录
    
    % 定义清理目标
    cleanup_targets = {
        'Output', '输出目录';
        'Archive', '存档目录';
    };
    
    total_freed_space = 0;
    
    for i = 1:size(cleanup_targets, 1)
        target_dir = cleanup_targets{i,1};
        target_desc = cleanup_targets{i,2};
        
        target_path = fullfile(project_root, target_dir);
        
        if ~exist(target_path, 'dir')
            fprintf('跳过: %s 目录不存在\n', target_desc);
            continue;
        end
        
        fprintf('\n=== 处理 %s ===\n', target_desc);
        
        % 计算目录大小
        dir_size = get_directory_size(target_path);
        fprintf('当前大小: %s\n', format_file_size(dir_size));
        
        % 根据清理类型执行操作
        switch cleanup_type
            case 'interactive'
                freed_space = interactive_cleanup(target_path, target_desc);
            case 'temp'
                freed_space = cleanup_temp_files(target_path);
            case 'all'
                freed_space = cleanup_all_files(target_path);
            case 'archive'
                if strcmp(target_dir, 'Archive')
                    freed_space = cleanup_archive_files(target_path);
                else
                    freed_space = 0;
                end
            otherwise
                fprintf('未知清理类型: %s\n', cleanup_type);
                freed_space = 0;
        end
        
        total_freed_space = total_freed_space + freed_space;
    end
    
    % 显示清理结果
    fprintf('\n=== 清理完成 ===\n');
    fprintf('总共释放空间: %s\n', format_file_size(total_freed_space));
    
    if total_freed_space > 0
        fprintf('输出文件清理成功!\n');
    else
        fprintf('没有需要清理的文件。\n');
    end
end

function freed_space = interactive_cleanup(target_path, target_desc)
    % interactive_cleanup - 交互式清理
    %
    % 输入参数:
    %   target_path - 目标目录路径
    %   target_desc - 目标描述
    %
    % 输出参数:
    %   freed_space - 释放的空间大小 (bytes)
    
    fprintf('清理选项:\n');
    fprintf('  1. 清理临时文件 (*.tmp, *.temp)\n');
    fprintf('  2. 清理VTK文件 (*.vtu, *.vtk)\n');
    fprintf('  3. 清理所有文件\n');
    fprintf('  4. 跳过清理\n');
    
    choice = input('请选择清理选项 (1-4): ');
    
    switch choice
        case 1
            freed_space = cleanup_temp_files(target_path);
        case 2
            freed_space = cleanup_vtk_files(target_path);
        case 3
            freed_space = cleanup_all_files(target_path);
        case 4
            freed_space = 0;
            fprintf('跳过 %s 清理\n', target_desc);
        otherwise
            fprintf('无效选择，跳过清理\n');
            freed_space = 0;
    end
end

function freed_space = cleanup_temp_files(target_path)
    % cleanup_temp_files - 清理临时文件
    %
    % 输入参数:
    %   target_path - 目标目录路径
    %
    % 输出参数:
    %   freed_space - 释放的空间大小 (bytes)
    
    temp_extensions = {'*.tmp', '*.temp', '*.log', '*.bak'};
    freed_space = cleanup_files_by_pattern(target_path, temp_extensions, '临时文件');
end

function freed_space = cleanup_vtk_files(target_path)
    % cleanup_vtk_files - 清理VTK文件
    %
    % 输入参数:
    %   target_path - 目标目录路径
    %
    % 输出参数:
    %   freed_space - 释放的空间大小 (bytes)
    
    vtk_extensions = {'*.vtu', '*.vtk', '*.pvd'};
    freed_space = cleanup_files_by_pattern(target_path, vtk_extensions, 'VTK文件');
end

function freed_space = cleanup_all_files(target_path)
    % cleanup_all_files - 清理所有文件
    %
    % 输入参数:
    %   target_path - 目标目录路径
    %
    % 输出参数:
    %   freed_space - 释放的空间大小 (bytes)
    
    confirm = input('确认删除所有文件? (y/n): ', 's');
    if strcmpi(confirm, 'y') || strcmpi(confirm, 'yes')
        files = dir(fullfile(target_path, '**', '*'));
        files = files(~[files.isdir]);
        
        freed_space = 0;
        deleted_count = 0;
        
        for i = 1:length(files)
            file_path = fullfile(files(i).folder, files(i).name);
            file_size = files(i).bytes;
            
            try
                delete(file_path);
                freed_space = freed_space + file_size;
                deleted_count = deleted_count + 1;
            catch
                fprintf('无法删除: %s\n', file_path);
            end
        end
        
        fprintf('删除 %d 个文件，释放 %s\n', deleted_count, format_file_size(freed_space));
    else
        freed_space = 0;
        fprintf('取消清理\n');
    end
end

function freed_space = cleanup_archive_files(target_path)
    % cleanup_archive_files - 清理存档文件
    %
    % 输入参数:
    %   target_path - 目标目录路径
    %
    % 输出参数:
    %   freed_space - 释放的空间大小 (bytes)
    
    fprintf('存档目录包含重要的历史结果，建议手动清理。\n');
    freed_space = 0;
end

function freed_space = cleanup_files_by_pattern(target_path, patterns, file_type)
    % cleanup_files_by_pattern - 按模式清理文件
    %
    % 输入参数:
    %   target_path - 目标目录路径
    %   patterns - 文件模式数组
    %   file_type - 文件类型描述
    %
    % 输出参数:
    %   freed_space - 释放的空间大小 (bytes)
    
    freed_space = 0;
    deleted_count = 0;
    
    for i = 1:length(patterns)
        pattern = patterns{i};
        files = dir(fullfile(target_path, '**', pattern));
        
        for j = 1:length(files)
            file_path = fullfile(files(j).folder, files(j).name);
            file_size = files(j).bytes;
            
            try
                delete(file_path);
                freed_space = freed_space + file_size;
                deleted_count = deleted_count + 1;
            catch
                fprintf('无法删除: %s\n', file_path);
            end
        end
    end
    
    if deleted_count > 0
        fprintf('删除 %d 个%s，释放 %s\n', deleted_count, file_type, format_file_size(freed_space));
    else
        fprintf('没有找到%s\n', file_type);
    end
end

function size_bytes = get_directory_size(dir_path)
    % get_directory_size - 计算目录大小
    %
    % 输入参数:
    %   dir_path - 目录路径
    %
    % 输出参数:
    %   size_bytes - 目录大小 (bytes)
    
    files = dir(fullfile(dir_path, '**', '*'));
    files = files(~[files.isdir]);
    size_bytes = sum([files.bytes]);
end

function formatted_size = format_file_size(size_bytes)
    % format_file_size - 格式化文件大小显示
    %
    % 输入参数:
    %   size_bytes - 文件大小 (bytes)
    %
    % 输出参数:
    %   formatted_size - 格式化后的字符串
    
    if size_bytes < 1024
        formatted_size = sprintf('%d B', size_bytes);
    elseif size_bytes < 1024^2
        formatted_size = sprintf('%.1f KB', size_bytes / 1024);
    elseif size_bytes < 1024^3
        formatted_size = sprintf('%.1f MB', size_bytes / 1024^2);
    else
        formatted_size = sprintf('%.1f GB', size_bytes / 1024^3);
    end
end

% 如果直接运行此脚本，进入交互模式
if ~exist('cleanup_type', 'var')
    cleanup_outputs();
end