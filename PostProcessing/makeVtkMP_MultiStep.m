function makeVtkMP_MultiStep( output_dir,case_type,timesteps_data,varargin )
% MAKEVTKMP_MULTISTEP 生成包含多个时间步的MPM质点VTK文件
%
% 语法:
%   makeVtkMP_MultiStep(output_dir,case_type,timesteps_data)
%   makeVtkMP_MultiStep(output_dir,case_type,timesteps_data,'filename','mpm_multistep.vtk')
%   makeVtkMP_MultiStep(output_dir,case_type,timesteps_data,'subfolder','vtk_output')
%
% 输入参数:
%   output_dir - 输出目录
%   case_type - 案例类型 ('beam', 'slope', 'granular', etc.)
%   timesteps_data - 时间步数据结构数组，包含以下字段:
%       timesteps_data(i).step - 时间步编号
%       timesteps_data(i).time - 时间值
%       timesteps_data(i).mpC - 质点坐标 [N x 2]
%       timesteps_data(i).sig - 应力数据 [N x 6]
%       timesteps_data(i).uvw - 速度数据 [N x 2]
%       timesteps_data(i).p - 压力数据 [N x 1] (可选)
%       timesteps_data(i).rho - 密度数据 [N x 1] (可选)
%   varargin - 可选参数:
%       'filename' - 输出文件名 (默认: 'mpm_multistep.vtk')
%       'subfolder' - 子文件夹名称 (默认: 'vtk_output')
%       'precision' - 输出精度 (默认: 6)
%       'binary' - 使用二进制格式 (默认: false)
%
% 输出:
%   生成单个VTK文件，包含所有时间步的数据，ParaView兼容
%
% 作者: Zi-Qi Luo
% 创建时间: 2025年11月
% 基于makeVtkMP和vtkwrite_multistep实现

    % 解析可选参数
    p = inputParser;
    addParameter(p, 'filename', 'mpm_multistep.vtk', @ischar);
    addParameter(p, 'subfolder', 'vtk_output', @ischar);
    addParameter(p, 'precision', 6, @isnumeric);
    addParameter(p, 'binary', false, @islogical);
    parse(p, varargin{:});
    
    filename = p.Results.filename;
    subfolder = p.Results.subfolder;
    precision = p.Results.precision;
    binary_flag = p.Results.binary;
    
    % 使用OutputManager获取标准输出目录
    try
        output_path = OutputManager.get_output_file(case_type, filename, ...
            'subfolder', subfolder, 'timestamp', false);
    catch
        % 如果OutputManager不可用，使用传统方式
        output_path = fullfile(output_dir, subfolder, filename);
        % 确保目录存在
        if ~exist(fullfile(output_dir, subfolder), 'dir')
            mkdir(fullfile(output_dir, subfolder));
        end
    end
    
    % 准备多时间步数据
    num_timesteps = length(timesteps_data);
    if num_timesteps == 0
        error('没有提供时间步数据');
    end
    
    % 验证数据一致性
    n_points = size(timesteps_data(1).mpC, 1);
    for t = 2:num_timesteps
        if size(timesteps_data(t).mpC, 1) ~= n_points
            error('时间步 %d 的质点数量 (%d) 与时间步 1 (%d) 不一致', ...
                t, size(timesteps_data(t).mpC, 1), n_points);
        end
    end
    
    fprintf('开始生成多时间步VTK文件...\n');
    fprintf('输出文件: %s\n', output_path);
    fprintf('时间步数: %d\n', num_timesteps);
    fprintf('质点数: %d\n', n_points);
    
    % 创建VTK数据结构
    vtk_timesteps_data = struct();
    
    for t = 1:num_timesteps
        current_data = timesteps_data(t);
        
        % 准备点数据 (确保3D坐标)
        points = current_data.mpC;
        if size(points, 2) < 3
            points = [points, zeros(n_points, 3 - size(points, 2))];
        end
        
        vtk_timesteps_data(t).time = current_data.time;
        vtk_timesteps_data(t).points = points;
        
        % 准备标量数据
        scalars = struct();
        
        % 应力分量
        if isfield(current_data, 'sig') && ~isempty(current_data.sig)
            sig_data = current_data.sig;
            if size(sig_data, 2) < 6
                sig_data = [sig_data, zeros(n_points, 6 - size(sig_data, 2))];
            end
            
            stress_scalars = {
                'sigma_xx', 1;
                'sigma_yy', 2; 
                'sigma_zz', 3;
                'sigma_xy', 4;
                'sigma_yz', 5;
                'sigma_zx', 6
            };
            
            for i = 1:size(stress_scalars, 1)
                scalar_name = stress_scalars{i, 1};
                col_idx = stress_scalars{i, 2};
                scalars(i).name = scalar_name;
                scalars(i).data = sig_data(:, col_idx);
            end
            scalar_count = size(stress_scalars, 1);
        else
            scalar_count = 0;
        end
        
        % 压力数据
        if isfield(current_data, 'p') && ~isempty(current_data.p)
            scalar_count = scalar_count + 1;
            scalars(scalar_count).name = 'P';
            scalars(scalar_count).data = current_data.p;
        end
        
        % 密度数据
        if isfield(current_data, 'rho') && ~isempty(current_data.rho)
            scalar_count = scalar_count + 1;
            scalars(scalar_count).name = 'rho';
            scalars(scalar_count).data = current_data.rho;
        end
        
        % 时间步编号（用于调试）
        scalar_count = scalar_count + 1;
        scalars(scalar_count).name = 'timestep';
        scalars(scalar_count).data = ones(n_points, 1) * current_data.step;
        
        vtk_timesteps_data(t).scalars = scalars;
        
        % 准备矢量数据
        vectors = struct();
        
        % 速度矢量
        if isfield(current_data, 'uvw') && ~isempty(current_data.uvw)
            vectors(1).name = 'velocity';
            velocity_data = current_data.uvw;
            if size(velocity_data, 2) < 3
                velocity_data = [velocity_data, zeros(n_points, 3 - size(velocity_data, 2))];
            end
            vectors(1).data = velocity_data;
        end
        
        vtk_timesteps_data(t).vectors = vectors;
    end
    
    % 调用多时间步VTK写入函数
    try
        vtkwrite_multistep(output_path, 'unstructured_grid', vtk_timesteps_data, ...
            'precision', precision, 'binary', binary_flag, ...
            'title', sprintf('MPM Multi-timestep Data - %s', case_type));
        
        fprintf('多时间步VTK文件生成成功！\n');
        fprintf('文件位置: %s\n', output_path);
        fprintf('时间范围: %.4f s 到 %.4f s\n', ...
            timesteps_data(1).time, timesteps_data(end).time);
        fprintf('时间步范围: %d 到 %d\n', ...
            timesteps_data(1).step, timesteps_data(end).step);
            
    catch ME
        error('VTK文件生成失败: %s', ME.message);
    end
end