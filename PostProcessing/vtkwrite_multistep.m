function vtkwrite_multistep( filename,dataType,timesteps_data,varargin )
% VTKWRITE_MULTISTEP 将多个时间步写入单个VTK文件，ParaView兼容
%
% 语法:
%   vtkwrite_multistep(filename,'unstructured_grid',timesteps_data) 将
%   多个时间步的非结构化网格数据写入单个VTK文件
%
%  timesteps_data 应为结构数组，包含以下字段:
%    timesteps_data(i).time - 时间步i的时间值
%    timesteps_data(i).points - 点坐标 [N x 3]
%    timesteps_data(i).scalars - 标量数据结构数组
%    timesteps_data(i).vectors - 矢量数据结构数组
%
% 标量结构示例:
%    scalars(1).name = 'sigma_xx'
%    scalars(1).data = [N x 1] 数组
%    scalars(2).name = 'sigma_yy'
%    scalars(2).data = [N x 1] 数组
%
% 矢量结构示例:
%    vectors(1).name = 'velocity'
%    vectors(1).data = [N x 3] 数组
%
% 可选参数:
%    'precision' - ASCII输出精度 (默认: 6)
%    'binary' - 使用二进制格式 (默认: false)
%    'title' - 文件标题 (默认: 'MPM Multi-timestep Data')
%
% 版本 1.0
% 作者: Zi-Qi Luo, 2025
% 基于Chaoyuan Yeh的vtkwrite修改

    % Parse optional parameters
    p = inputParser;
    addParameter(p, 'precision', 6, @isnumeric);
    addParameter(p, 'binary', false, @islogical);
    addParameter(p, 'title', 'MPM Multi-timestep Data', @ischar);
    parse(p, varargin{:});
    
    precision = p.Results.precision;
    binary_flag = p.Results.binary;
    file_title = p.Results.title;
    
    % Open file
    fid = fopen(filename, 'w');
    if fid == -1
        error('Cannot open file: %s', filename);
    end
    
    % Write VTK header
    fprintf(fid, '# vtk DataFile Version 3.0\n');
    fprintf(fid, '%s\n', file_title);
    
    % Set data format
    if binary_flag
        fprintf(fid, 'BINARY\n');
    else
        fprintf(fid, 'ASCII\n');
    end
    
    % Write dataset type
    switch upper(dataType)
        case 'UNSTRUCTURED_GRID'
            fprintf(fid, 'DATASET UNSTRUCTURED_GRID\n');
        otherwise
            error('Unsupported data type: %s', dataType);
    end
    
    % Write points (use first timestep's points as reference)
    if isempty(timesteps_data)
        error('No timestep data provided');
    end
    
    points = timesteps_data(1).points;
    n_points = size(points, 1);
    
    % Ensure points are 3D
    if size(points, 2) < 3
        points = [points, zeros(n_points, 3 - size(points, 2))];
    end
    
    fprintf(fid, 'POINTS %d float\n', n_points);
    
    if binary_flag
        % Binary format: write as single precision floats
        fwrite(fid, points', 'float', 'b');
    else
        % ASCII format
        spec = sprintf('%%0.%df ', precision);
        for i = 1:n_points
            fprintf(fid, spec, points(i, :));
            fprintf(fid, '\n');
        end
    end
    fprintf(fid, '\n');
    
    % Write cells (create vertex cells for point cloud)
    fprintf(fid, 'CELLS %d %d\n', n_points, n_points * 2);
    for i = 1:n_points
        fprintf(fid, '1 %d\n', i-1); % VTK indices start from 0
    end
    fprintf(fid, '\n');
    
    fprintf(fid, 'CELL_TYPES %d\n', n_points);
    for i = 1:n_points
        fprintf(fid, '1\n'); % 1 = VTK_VERTEX
    end
    fprintf(fid, '\n');
    
    % Write point data for each timestep
    num_timesteps = length(timesteps_data);
    
    % Write FIELD data for time information (ParaView compatible)
    fprintf(fid, 'FIELD FieldData 2\n');
    
    % Write timestep information
    fprintf(fid, 'TimeValue 1 %d float\n', num_timesteps);
    time_values = [timesteps_data.time];
    if binary_flag
        fwrite(fid, time_values, 'float', 'b');
    else
        fprintf(fid, '%f\n', time_values);
    end
    fprintf(fid, '\n');
    
    % Write timestep indices
    fprintf(fid, 'TimestepIndex 1 %d int\n', num_timesteps);
    timestep_indices = 0:num_timesteps-1; % ParaView expects 0-based indices
    if binary_flag
        fwrite(fid, timestep_indices, 'int32', 'b');
    else
        fprintf(fid, '%d\n', timestep_indices);
    end
    fprintf(fid, '\n');
    
    % Write point data for each timestep
    for t = 1:num_timesteps
        current_data = timesteps_data(t);
        
        fprintf(fid, 'POINT_DATA %d\n', n_points);
        
        % Write FIELD data for this timestep
        if isfield(current_data, 'scalars') && ~isempty(current_data.scalars)
            num_scalars = length(current_data.scalars);
            fprintf(fid, 'FIELD FieldData %d\n', num_scalars);
            
            for s = 1:num_scalars
                scalar = current_data.scalars(s);
                fprintf(fid, '%s 1 %d float\n', scalar.name, n_points);
                
                if binary_flag
                    fwrite(fid, scalar.data, 'float', 'b');
                else
                    fprintf(fid, '%f\n', scalar.data);
                end
                fprintf(fid, '\n');
            end
        end
        
        % Write vectors
        if isfield(current_data, 'vectors') && ~isempty(current_data.vectors)
            for v = 1:length(current_data.vectors)
                vector = current_data.vectors(v);
                fprintf(fid, 'VECTORS %s float\n', vector.name);
                
                vector_data = vector.data;
                % Ensure vector data is 3D
                if size(vector_data, 2) < 3
                    vector_data = [vector_data, zeros(n_points, 3 - size(vector_data, 2))];
                end
                
                if binary_flag
                    fwrite(fid, vector_data', 'float', 'b');
                else
                    for i = 1:n_points
                        fprintf(fid, '%f %f %f\n', vector_data(i, :));
                    end
                end
                fprintf(fid, '\n');
            end
        end
        
        % Write individual scalars (non-FIELD format for compatibility)
        if isfield(current_data, 'scalars') && ~isempty(current_data.scalars)
            for s = 1:length(current_data.scalars)
                scalar = current_data.scalars(s);
                fprintf(fid, 'SCALARS %s float 1\n', scalar.name);
                fprintf(fid, 'LOOKUP_TABLE default\n');
                
                if binary_flag
                    fwrite(fid, scalar.data, 'float', 'b');
                else
                    fprintf(fid, '%f\n', scalar.data);
                end
                fprintf(fid, '\n');
            end
        end
    end
    
    fclose(fid);
    fprintf('Multi-timestep VTK file created: %s\n', filename);
    fprintf('Contains %d timesteps from time %.4f to %.4f\n', ...
        num_timesteps, timesteps_data(1).time, timesteps_data(end).time);
end