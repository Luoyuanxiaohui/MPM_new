
% 数据管理器类
% 实现MPM方法中模拟数据的保存、加载和管理
% 负责HDF5文件操作和数据导出功能
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月5日
% ================================================================

classdef DataManager
    %% # 数据管理器类 - 负责模拟数据的保存、加载和管理
    % 这个类专门处理与数据相关的操作，与求解器逻辑分离

    properties (Constant)
        DEFAULT_OUTPUT_DIR = './output';
        DEFAULT_SAVE_INTERVAL = 1000;
        HDF5_FILENAME = 'mpm_simulation.h5';
        VTK_OUTPUT_DIR = 'vtk_output';
    end

    methods (Static)
        %% # 保存模拟配置
        function save_simulation_config(solver, Grid, Particle, output_dir)
            % 保存模拟配置到HDF5文件
            if nargin < 4
                output_dir = DataManager.DEFAULT_OUTPUT_DIR;
            end

            filename = fullfile(output_dir, DataManager.HDF5_FILENAME);

            % 确保目录存在
            if ~exist(output_dir, 'dir')
                mkdir(output_dir);
            end

            % 创建或打开HDF5文件
            if ~exist(filename, 'file')
                h5create(filename, '/metadata/total_steps', 1);
                h5write(filename, '/metadata/total_steps', 1);

                % 保存网格信息
                h5create(filename, '/metadata/grid_limits', size(Grid.grid_limits));
                h5write(filename, '/metadata/grid_limits', Grid.grid_limits);

                h5create(filename, '/metadata/grid_size', size(Grid.grid_size));
                h5write(filename, '/metadata/grid_size', Grid.grid_size);

                % 保存求解器配置
                h5create(filename, '/metadata/solver_dtime', 1);
                h5write(filename, '/metadata/solver_dtime', solver.dtime);

                h5create(filename, '/metadata/solver_gravity', size(solver.gravity));
                h5write(filename, '/metadata/solver_gravity', solver.gravity);

                h5create(filename, '/metadata/solver_type', length(solver.solver_type));
                h5write(filename, '/metadata/solver_type', uint8(solver.solver_type));

                % 保存质点初始信息
                h5create(filename, '/metadata/particles_num', 1);
                h5write(filename, '/metadata/particles_num', Particle.particles_num);

                % 保存初始质点坐标 - 使用转置确保维度一致性
                h5create(filename, '/initial/particles_coord', size(Particle.particles_coord'));
                h5write(filename, '/initial/particles_coord', Particle.particles_coord');

                fprintf('模拟配置已保存到: %s\n', filename);
            end
        end

        %% # 保存时间步数据
        function save_timestep_data(step, Grid, Particle, output_dir)
            % 保存单个时间步的数据
            if nargin < 4
                output_dir = DataManager.DEFAULT_OUTPUT_DIR;
            end

            filename = fullfile(output_dir, DataManager.HDF5_FILENAME);

            if ~exist(filename, 'file')
                error('HDF5文件不存在，请先保存模拟配置');
            end

            % 创建时间步组
            step_group = sprintf('/timestep_%06d', step);

            % 检查并删除已存在的组
            try
                file_id = H5F.open(filename, 'H5F_ACC_RDWR', 'H5P_DEFAULT');
                if H5L.exists(file_id, step_group, 'H5P_DEFAULT')
                    H5L.delete(file_id, step_group, 'H5P_DEFAULT');
                end
                H5F.close(file_id);
            catch
                % 忽略错误
            end

            % 保存时间步数据 - 使用转置确保维度一致性
            current_time = step * DataManager.get_solver_dtime(output_dir);

            h5create(filename, [step_group '/time'], 1);
            h5write(filename, [step_group '/time'], current_time);

            h5create(filename, [step_group '/particles_coord'], size(Particle.particles_coord'));
            h5write(filename, [step_group '/particles_coord'], Particle.particles_coord');

            h5create(filename, [step_group '/particle_velocity'], size(Particle.particle_velocity'));
            h5write(filename, [step_group '/particle_velocity'], Particle.particle_velocity');

            h5create(filename, [step_group '/particle_stress'], size(Particle.particle_stress'));
            h5write(filename, [step_group '/particle_stress'], Particle.particle_stress');

            h5create(filename, [step_group '/particle_strain'], size(Particle.particle_strain'));
            h5write(filename, [step_group '/particle_strain'], Particle.particle_strain');

            % 保存塑性应变数据
            h5create(filename, [step_group '/particle_plastic_strain'], size(Particle.particle_plastic_strain'));
            h5write(filename, [step_group '/particle_plastic_strain'], Particle.particle_plastic_strain');

            % 保存弹性应变数据
            h5create(filename, [step_group '/particle_elastic_strain'], size(Particle.particle_elastic_strain'));
            h5write(filename, [step_group '/particle_elastic_strain'], Particle.particle_elastic_strain');

            h5create(filename, [step_group '/particle_F'], size(Particle.particle_F'));
            h5write(filename, [step_group '/particle_F'], Particle.particle_F');

            h5create(filename, [step_group '/particle_J'], size(Particle.particle_J'));
            h5write(filename, [step_group '/particle_J'], Particle.particle_J');

            % 更新总步数
            if step > 1
                total_steps = h5read(filename, '/metadata/total_steps');
                h5write(filename, '/metadata/total_steps', max(total_steps, step));
            end

            % 减少输出频率，避免I/O阻塞
            if rem(step, 100) == 0
                fprintf('时间步 %d 数据已保存\n', step);
            end
        end

        %% # 加载时间步数据
        function data = load_timestep_data(step, output_dir)
            % 加载指定时间步的数据
            if nargin < 2
                output_dir = DataManager.DEFAULT_OUTPUT_DIR;
            end

            filename = fullfile(output_dir, DataManager.HDF5_FILENAME);
            data = [];

            if ~exist(filename, 'file')
                warning('HDF5文件不存在: %s', filename);
                return;
            end

            try
                step_group = sprintf('/timestep_%06d', step);

                data.step = step;
                data.time = h5read(filename, [step_group '/time']);
                % 使用转置确保维度一致性
                data.particles_coord = h5read(filename, [step_group '/particles_coord'])';
                data.particle_velocity = h5read(filename, [step_group '/particle_velocity'])';
                data.particle_stress = h5read(filename, [step_group '/particle_stress'])';
                data.particle_strain = h5read(filename, [step_group '/particle_strain'])';
                % 加载塑性应变数据
                data.particle_plastic_strain = h5read(filename, [step_group '/particle_plastic_strain'])';
                % 加载弹性应变数据
                data.particle_elastic_strain = h5read(filename, [step_group '/particle_elastic_strain'])';
                data.particle_F = h5read(filename, [step_group '/particle_F'])';
                data.particle_J = h5read(filename, [step_group '/particle_J'])';

            catch ME
                warning('无法读取时间步 %d 数据: %s', step, ME.message);
            end
        end

        %% # 获取保存的时间步
        function saved_steps = get_saved_timesteps(output_dir)
            % 获取所有保存的时间步
            if nargin < 1
                output_dir = DataManager.DEFAULT_OUTPUT_DIR;
            end

            filename = fullfile(output_dir, DataManager.HDF5_FILENAME);
            saved_steps = [];

            if ~exist(filename, 'file')
                return;
            end

            try
                % 直接从HDF5文件读取所有时间步组
                info = h5info(filename);
                steps = [];
                for i = 1:length(info.Groups)
                    group_name = info.Groups(i).Name;
                    if startsWith(group_name, '/timestep_')
                        step_str = extractAfter(group_name, '/timestep_');
                        step_num = str2double(step_str);
                        if ~isnan(step_num)
                            steps(end+1) = step_num;
                        end
                    end
                end
                saved_steps = sort(steps);
            catch
                saved_steps = [];
            end
        end

        %% # 获取求解器时间步长
        function dtime = get_solver_dtime(output_dir)
            % 从HDF5文件获取求解器时间步长
            if nargin < 1
                output_dir = DataManager.DEFAULT_OUTPUT_DIR;
            end

            filename = fullfile(output_dir, DataManager.HDF5_FILENAME);

            if exist(filename, 'file')
                try
                    dtime = h5read(filename, '/metadata/solver_dtime');
                catch
                    dtime = 1e-4; % 默认值
                end
            else
                dtime = 1e-4; % 默认值
            end
        end

        %% # 获取保存间隔
        function save_interval = get_save_interval(output_dir)
            % 获取保存间隔
            if nargin < 1
                output_dir = DataManager.DEFAULT_OUTPUT_DIR;
            end

            filename = fullfile(output_dir, DataManager.HDF5_FILENAME);

            if ~exist(filename, 'file')
                save_interval = DataManager.DEFAULT_SAVE_INTERVAL;
                return;
            end

            % 尝试从HDF5文件检测实际的保存间隔
            try
                % 获取所有时间步组
                info = h5info(filename);
                timestep_groups = {};
                for i = 1:length(info.Groups)
                    group_name = info.Groups(i).Name;
                    if startsWith(group_name, '/timestep_')
                        timestep_groups{end+1} = group_name;
                    end
                end

                if length(timestep_groups) >= 2
                    % 从组名提取步数
                    steps = [];
                    for i = 1:length(timestep_groups)
                        step_str = extractAfter(timestep_groups{i}, '/timestep_');
                        steps(end+1) = str2double(step_str);
                    end
                    steps = sort(steps);

                    % 计算保存间隔
                    if length(steps) >= 2
                        intervals = diff(steps);
                        save_interval = min(intervals); % 取最小间隔
                    else
                        save_interval = DataManager.DEFAULT_SAVE_INTERVAL;
                    end
                else
                    save_interval = DataManager.DEFAULT_SAVE_INTERVAL;
                end
            catch
                save_interval = DataManager.DEFAULT_SAVE_INTERVAL;
            end
        end

        %% # 清理输出目录
        function clean_output_directory(output_dir)
            % 清理输出目录
            if nargin < 1
                output_dir = DataManager.DEFAULT_OUTPUT_DIR;
            end

            if ~exist(output_dir, 'dir')
                mkdir(output_dir);
                fprintf('创建输出目录: %s\n', output_dir);
                return;
            end

            % 删除HDF5文件
            h5_file = fullfile(output_dir, DataManager.HDF5_FILENAME);
            if exist(h5_file, 'file')
                delete(h5_file);
                fprintf('已删除HDF5文件: %s\n', h5_file);
            end

            % 删除图片文件
            image_files = dir(fullfile(output_dir, '*.png'));
            for i = 1:length(image_files)
                delete(fullfile(output_dir, image_files(i).name));
                fprintf('已删除图片文件: %s\n', image_files(i).name);
            end

            % 删除视频文件
            video_files = dir(fullfile(output_dir, '*.avi'));
            for i = 1:length(video_files)
                delete(fullfile(output_dir, video_files(i).name));
                fprintf('已删除视频文件: %s\n', video_files(i).name);
            end

            fprintf('输出目录清理完成\n');
        end

        %% # 导出数据为MAT文件
        function export_to_mat(output_dir, mat_filename)
            % 将HDF5数据导出为MAT文件
            if nargin < 1
                output_dir = DataManager.DEFAULT_OUTPUT_DIR;
            end
            if nargin < 2
                mat_filename = 'mpm_simulation_data.mat';
            end

            h5_file = fullfile(output_dir, DataManager.HDF5_FILENAME);
            mat_file = fullfile(output_dir, mat_filename);

            if ~exist(h5_file, 'file')
                warning('HDF5文件不存在: %s', h5_file);
                return;
            end

            % 读取所有数据
            simulation_data = struct();

            % 读取元数据
            simulation_data.metadata.total_steps = h5read(h5_file, '/metadata/total_steps');
            simulation_data.metadata.grid_limits = h5read(h5_file, '/metadata/grid_limits');
            simulation_data.metadata.grid_size = h5read(h5_file, '/metadata/grid_size');
            simulation_data.metadata.solver_dtime = h5read(h5_file, '/metadata/solver_dtime');
            simulation_data.metadata.particles_num = h5read(h5_file, '/metadata/particles_num');

            % 读取所有时间步数据
            saved_steps = DataManager.get_saved_timesteps(output_dir);
            simulation_data.timesteps = [];

            for i = 1:length(saved_steps)
                step = saved_steps(i);
                step_data = DataManager.load_timestep_data(step, output_dir);
                if ~isempty(step_data)
                    if isempty(simulation_data.timesteps)
                        simulation_data.timesteps = step_data;
                    else
                        simulation_data.timesteps(i) = step_data;
                    end
                end
            end

            % 保存为MAT文件
            save(mat_file, 'simulation_data');
            fprintf('数据已导出到: %s\n', mat_file);
        end

        %% # 导出数据为VTK格式
        function export_to_vtk( output_dir,case_type,step,varargin )
            % export_to_vtk - 将HDF5数据导出为VTK格式
            %
            % 语法:
            %   DataManager.export_to_vtk(output_dir,case_type,step)
            %   DataManager.export_to_vtk(output_dir,case_type,step,'filename','mpm_multistep.vtk')
            %
            % 输入参数:
            %   output_dir - HDF5文件所在目录
            %   case_type - 案例类型
            %   step - 时间步数 (可选，如果为空则导出所有时间步)
            %   varargin - 可选参数:
            %       'filename' - 输出文件名
            %
            % 说明:
            %   将HDF5文件中的数据导出为VTK格式，便于在ParaView等软件中可视化
            %   使用多时间步模式，生成单个VTK文件包含所有时间步数据

            % 解析可选参数
            p = inputParser;
            addParameter(p, 'filename', 'mpm_multistep.vtk', @ischar);
            parse(p, varargin{:});
            
            filename = p.Results.filename;

            if nargin < 1
                output_dir = DataManager.DEFAULT_OUTPUT_DIR;
            end
            if nargin < 2
                case_type = 'default';
            end
            if nargin < 3
                step = []; % 导出所有时间步
            end

            h5_file = fullfile(output_dir, DataManager.HDF5_FILENAME);

            if ~exist(h5_file, 'file')
                warning('HDF5文件不存在: %s', h5_file);
                return;
            end

            % 获取要导出的时间步
            if isempty(step)
                saved_steps = DataManager.get_saved_timesteps(output_dir);
            else
                saved_steps = step;
            end

            if isempty(saved_steps)
                warning('没有找到可导出的时间步数据');
                return;
            end

            % 使用多时间步模式
            DataManager.export_multistep_vtk(output_dir, case_type, saved_steps, ...
                'filename', filename);
        end

        %% # 导出网格为VTK格式
        function export_grid_to_vtk(Grid, output_dir)
            % export_grid_to_vtk - 导出网格为VTK格式
            %
            % 语法:
            %   DataManager.export_grid_to_vtk(Grid, output_dir)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   output_dir - 输出目录
            %
            % 说明:
            %   将背景网格导出为VTK格式

            if nargin < 2
                output_dir = DataManager.DEFAULT_OUTPUT_DIR;
            end

            vtk_output_dir = fullfile(output_dir, DataManager.VTK_OUTPUT_DIR);
            if ~exist(vtk_output_dir, 'dir')
                mkdir(vtk_output_dir);
            end

            % 生成网格VTK文件名
            grid_filename = 'background_grid.vtk';
            grid_filepath = fullfile(vtk_output_dir, grid_filename);

            % 获取网格节点坐标
            [X, Y] = meshgrid(Grid.grid_x, Grid.grid_y);
            coord = [X(:), Y(:)];

            % 调用现有的网格VTK生成函数
            makeVtk(coord, grid_filepath);

            fprintf('背景网格已导出: %s\n', grid_filepath);
        end

        %% # 导出多时间步VTK数据
        function export_multistep_vtk(output_dir, case_type, steps, varargin)
            % export_multistep_vtk - 导出多时间步VTK数据到单个文件
            %
            % 语法:
            %   DataManager.export_multistep_vtk(output_dir, case_type, steps)
            %   DataManager.export_multistep_vtk(output_dir, case_type, steps, 'filename', 'mpm_multistep.vtk')
            %
            % 输入参数:
            %   output_dir - HDF5文件所在目录
            %   case_type - 案例类型
            %   steps - 要导出的时间步数组
            %   varargin - 可选参数
            %
            % 说明:
            %   将多个时间步的数据导出到单个VTK文件中，ParaView兼容

            % 解析可选参数
            p = inputParser;
            addParameter(p, 'filename', 'mpm_multistep.vtk', @ischar);
            parse(p, varargin{:});
            
            filename = p.Results.filename;

            h5_file = fullfile(output_dir, DataManager.HDF5_FILENAME);

            if ~exist(h5_file, 'file')
                warning('HDF5文件不存在: %s', h5_file);
                return;
            end

            if isempty(steps)
                warning('没有指定要导出的时间步');
                return;
            end

            fprintf('开始导出多时间步VTK数据...\n');
            fprintf('案例类型: %s\n', case_type);
            fprintf('时间步数: %d\n', length(steps));
            fprintf('时间步范围: %d 到 %d\n', min(steps), max(steps));

            % 加载多时间步数据
            timesteps_data = DataManager.load_multistep_data(output_dir, steps);

            if isempty(timesteps_data)
                warning('没有成功加载任何时间步数据');
                return;
            end

            % 使用新的多时间步VTK生成函数
            try
                makeVtkMP_MultiStep(output_dir, case_type, timesteps_data, ...
                    'filename', filename);
                
                fprintf('多时间步VTK数据导出成功！\n');
                fprintf('共导出 %d 个时间步数据\n', length(timesteps_data));
                
            catch ME
                error('多时间步VTK导出失败: %s', ME.message);
            end
        end

        %% # 加载多时间步数据
        function timesteps_data = load_multistep_data(output_dir, steps)
            % load_multistep_data - 加载多个时间步的数据
            %
            % 输入:
            %   output_dir - 输出目录
            %   steps - 时间步数组
            %
            % 输出:
            %   timesteps_data - 时间步数据结构数组

            num_steps = length(steps);
            timesteps_data = struct();
            valid_count = 0;

            fprintf('加载多时间步数据...\n');

            for i = 1:num_steps
                step = steps(i);
                try
                    % 加载时间步数据
                    step_data = DataManager.load_timestep_data(step, output_dir);
                    
                    if isempty(step_data)
                        warning('时间步 %d 数据为空，跳过', step);
                        continue;
                    end

                    valid_count = valid_count + 1;
                    
                    % 填充数据结构
                    timesteps_data(valid_count).step = step;
                    timesteps_data(valid_count).time = step_data.time;
                    timesteps_data(valid_count).mpC = step_data.particles_coord;
                    timesteps_data(valid_count).sig = step_data.particle_stress;
                    timesteps_data(valid_count).uvw = step_data.particle_velocity;
                    
                    % 计算压力和密度
                    sig = step_data.particle_stress;
                    if size(sig, 2) >= 3
                        % 计算压力（平均应力）
                        timesteps_data(valid_count).p = -(sig(:,1) + sig(:,2) + sig(:,3)) / 3;
                    else
                        timesteps_data(valid_count).p = -(sig(:,1) + sig(:,2)) / 2;
                    end
                    
                    % 使用默认密度
                    timesteps_data(valid_count).rho = 1000 * ones(size(step_data.particles_coord, 1), 1);
                    
                    if rem(i, 10) == 0 || i == num_steps
                        fprintf('  已加载时间步 %d/%d\n', i, num_steps);
                    end
                    
                catch ME
                    warning('加载时间步 %d 失败: %s', step, ME.message);
                end
            end

            % 确保数据结构正确
            if valid_count > 0
                timesteps_data = timesteps_data(1:valid_count);
            else
                timesteps_data = [];
            end

            fprintf('成功加载 %d 个时间步数据\n', valid_count);
        end

        %% # 批量导出VTK数据
        function batch_export_vtk( output_dir,steps_per_file,case_type )
            % batch_export_vtk - 批量导出VTK数据
            %
            % 语法:
            %   DataManager.batch_export_vtk(output_dir,steps_per_file,case_type)
            %
            % 输入参数:
            %   output_dir - HDF5文件所在目录
            %   steps_per_file - 每个VTK文件包含的时间步数
            %   case_type - 案例类型
            %
            % 说明:
            %   批量导出多时间步VTK数据

            if nargin < 2
                steps_per_file = 100; % 默认每文件100个时间步
            end
            if nargin < 3
                case_type = 'default';
            end

            % 获取所有保存的时间步
            saved_steps = DataManager.get_saved_timesteps(output_dir);
            if isempty(saved_steps)
                warning('没有找到可导出的时间步数据');
                return;
            end

            fprintf('批量导出多时间步VTK数据...\n');
            fprintf('总时间步数: %d, 每文件步数: %d\n', length(saved_steps), steps_per_file);
            
            % 按批次导出多时间步文件
            num_batches = ceil(length(saved_steps) / steps_per_file);
            
            for batch = 1:num_batches
                start_idx = (batch - 1) * steps_per_file + 1;
                end_idx = min(batch * steps_per_file, length(saved_steps));
                batch_steps = saved_steps(start_idx:end_idx);
                
                filename = sprintf('mpm_multistep_batch_%03d.vtk', batch);
                
                DataManager.export_multistep_vtk(output_dir, case_type, batch_steps, ...
                    'filename', filename);
                
                fprintf('批次 %d/%d 导出完成\n', batch, num_batches);
            end
            
            fprintf('批量多时间步导出完成！\n');
        end
    end
end
                               