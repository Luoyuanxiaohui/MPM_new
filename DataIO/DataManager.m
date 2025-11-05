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
                data.particle_F = h5read(filename, [step_group '/particle_F'])';
                data.particle_J = h5read(filename, [step_group '/particle_J'])';

                fprintf('时间步 %d 数据已加载 (维度: %dx%d)\n', step, size(data.particles_coord));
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
                        steps(end+1) = str2double(step_str);
                    end
                end
                saved_steps = sort(steps);
            catch
                % 如果直接读取失败，使用原来的方法
                try
                    total_steps = h5read(filename, '/metadata/total_steps');
                    save_interval = DataManager.get_save_interval(output_dir);
                    saved_steps = save_interval:save_interval:total_steps;
                catch
                    % 忽略错误
                end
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
    end
end