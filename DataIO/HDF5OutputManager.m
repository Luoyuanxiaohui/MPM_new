% HDF5输出管理器类
% 专门处理HDF5格式的数据存储和检索
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================

classdef HDF5OutputManager < OutputManagerBase
    %% # HDF5输出管理器类 - 专门处理HDF5数据存储
    
    properties (Constant)
        HDF5_FILENAME = 'mpm_simulation.h5';
        DEFAULT_SAVE_INTERVAL = 1000;
    end
    
    methods
        %% # 构造函数
        function obj = HDF5OutputManager(config)
            % HDF5OutputManager - 构造函数
            %
            % 语法:
            %   obj = HDF5OutputManager(config)
            %
            % 输入参数:
            %   config - 配置结构体
            
            % 调用父类构造函数
            obj = obj@OutputManagerBase(config);
            
            % 简化输出信息
            if isfield(config, 'verbose') && config.verbose
                fprintf('创建 hdf5 输出管理器: 案例类型=%s, 保存间隔=%d\n', ...
                    obj.case_type, obj.save_interval);
            end
        end
        
        %% # 保存模拟配置
        function save_simulation_config(obj, solver, Grid, Particle)
            % save_simulation_config - 保存模拟配置到HDF5文件
            %
            % 输入参数:
            %   solver - 求解器对象
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            
            filename = obj.get_output_file(obj.HDF5_FILENAME, 'output_type', 'hdf5');

            % 确保目录存在
            [output_dir, ~, ~] = fileparts(filename);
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
                if ~isempty(solver)
                    h5create(filename, '/metadata/solver_dtime', 1);
                    h5write(filename, '/metadata/solver_dtime', solver.dtime);

                    h5create(filename, '/metadata/solver_gravity', size(solver.gravity));
                    h5write(filename, '/metadata/solver_gravity', solver.gravity);

                    h5create(filename, '/metadata/solver_type', length(solver.solver_type));
                    h5write(filename, '/metadata/solver_type', uint8(solver.solver_type));
                end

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
        function save_timestep_data(obj, step, Grid, Particle)
            % save_timestep_data - 保存单个时间步的数据
            %
            % 输入参数:
            %   step - 当前步数
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            
            filename = obj.get_output_file(obj.HDF5_FILENAME, 'output_type', 'hdf5');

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
            current_time = step * obj.get_solver_dtime();

            h5create(filename, [step_group '/time'], 1);
            h5write(filename, [step_group '/time'], current_time);

            h5create(filename, [step_group '/particles_coord'], size(Particle.particles_coord'));
            h5write(filename, [step_group '/particles_coord'], Particle.particles_coord');

            % 根据配置保存物理量
            if obj.output_quantities.velocity
                h5create(filename, [step_group '/particle_velocity'], size(Particle.particle_velocity'));
                h5write(filename, [step_group '/particle_velocity'], Particle.particle_velocity');
            end

            if obj.output_quantities.stress_xx || obj.output_quantities.stress_yy || obj.output_quantities.stress_xy
                h5create(filename, [step_group '/particle_stress'], size(Particle.particle_stress'));
                h5write(filename, [step_group '/particle_stress'], Particle.particle_stress');
            end

            h5create(filename, [step_group '/particle_strain'], size(Particle.particle_strain'));
            h5write(filename, [step_group '/particle_strain'], Particle.particle_strain');

            % 保存塑性应变数据
            if obj.output_quantities.equivalent_plastic_strain
                h5create(filename, [step_group '/particle_plastic_strain'], size(Particle.particle_plastic_strain'));
                h5write(filename, [step_group '/particle_plastic_strain'], Particle.particle_plastic_strain');
            end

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

        %% # 保存数据
        function save_data(obj, step, Grid, Particle)
            % save_data - 保存HDF5数据
            %
            % 输入参数:
            %   step - 当前步数
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            
            % 检查是否应该保存
            if ~obj.should_save_data(step)
                return;
            end
            
            try
                % 第一次保存时先保存模拟配置
                if step == obj.save_interval
                    obj.save_simulation_config([], Grid, Particle);
                end
                
                % 保存时间步数据
                obj.save_timestep_data(step, Grid, Particle);
                
                % 减少输出频率，避免I/O阻塞
                if rem(step, obj.save_interval * 10) == 0
                    fprintf('HDF5数据已保存: 时间步 %d\n', step);
                end
                
            catch ME
                warning('HDF5保存失败 (时间步 %d): %s', step, ME.message);
            end
        end
        
        
        %% # 加载时间步数据
        function data = load_timestep_data(obj, step)
            % load_timestep_data - 加载指定时间步的数据
            %
            % 输入参数:
            %   step - 时间步数
            %
            % 输出参数:
            %   data - 加载的数据
            
            filename = obj.get_output_file(obj.HDF5_FILENAME, 'output_type', 'hdf5');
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
        function saved_steps = get_saved_timesteps(obj)
            % get_saved_timesteps - 获取所有保存的时间步
            %
            % 输出参数:
            %   saved_steps - 保存的时间步数组
            
            filename = obj.get_output_file(obj.HDF5_FILENAME, 'output_type', 'hdf5');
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
        
        %% # 导出为MAT文件
        function export_to_mat(obj, mat_filename)
            % export_to_mat - 将HDF5数据导出为MAT文件
            %
            % 输入参数:
            %   mat_filename - MAT文件名（可选）
            
            if nargin < 2
                mat_filename = 'mpm_simulation_data.mat';
            end

            h5_file = obj.get_output_file(obj.HDF5_FILENAME, 'output_type', 'hdf5');
            mat_file = obj.get_output_file(mat_filename, 'output_type', 'hdf5');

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
            saved_steps = obj.get_saved_timesteps();
            simulation_data.timesteps = [];

            for i = 1:length(saved_steps)
                step = saved_steps(i);
                step_data = obj.load_timestep_data(step);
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
        
        %% # 获取求解器时间步长
        function dtime = get_solver_dtime(obj)
            % get_solver_dtime - 获取求解器时间步长
            %
            % 输出参数:
            %   dtime - 时间步长
            
            filename = obj.get_output_file(obj.HDF5_FILENAME, 'output_type', 'hdf5');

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
        function save_interval = get_save_interval(obj)
            % get_save_interval - 获取保存间隔
            %
            % 输出参数:
            %   save_interval - 保存间隔
            
            filename = obj.get_output_file(obj.HDF5_FILENAME, 'output_type', 'hdf5');

            if ~exist(filename, 'file')
                save_interval = obj.DEFAULT_SAVE_INTERVAL;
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
                        save_interval = obj.DEFAULT_SAVE_INTERVAL;
                    end
                else
                    save_interval = obj.DEFAULT_SAVE_INTERVAL;
                end
            catch
                save_interval = obj.DEFAULT_SAVE_INTERVAL;
            end
        end
    end
end