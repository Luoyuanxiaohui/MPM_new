% MAT输出管理器类
% 专门处理MAT格式的数据输出
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================

classdef MATOutputManager < OutputManagerBase
    %% # MAT输出管理器类 - 专门处理MAT数据输出
    
    methods
        %% # 构造函数
        function obj = MATOutputManager(config)
            % MATOutputManager - 构造函数
            %
            % 语法:
            %   obj = MATOutputManager(config)
            %
            % 输入参数:
            %   config - 配置结构体
            
            % 修改输出目录为子目录
            if isfield(config, 'output_dir')
                config.output_dir = fullfile(config.output_dir, 'mat');
            end
            
            % 调用父类构造函数
            obj = obj@OutputManagerBase(config);
        end
        
        %% # 保存数据
        function save_data(obj, step, Grid, Particle)
            % save_data - 保存MAT数据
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
                % 准备MAT数据
                mat_data = obj.prepare_mat_data(step, Grid, Particle);
                
                % 生成MAT文件名
                mat_filename = sprintf('step_%d.mat', step);
                mat_filepath = obj.get_output_file(mat_filename, 'output_type', 'mat');
                
                % 保存MAT文件
                save(mat_filepath, 'mat_data');
                
                % 减少输出频率
                if rem(step, obj.save_interval * 10) == 0
                    fprintf('MAT数据已保存: 时间步 %d, 文件: %s\n', step, mat_filepath);
                end
                
            catch ME
                warning('MAT保存失败 (时间步 %d): %s', step, ME.message);
            end
        end
        
        
        %% # 准备MAT数据
        function mat_data = prepare_mat_data(obj, step, Grid, Particle)
            % prepare_mat_data - 准备MAT格式的数据
            %
            % 输入参数:
            %   step - 当前步数
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %
            % 输出参数:
            %   mat_data - MAT数据结构体
            
            mat_data = struct();
            
            % 基本信息
            mat_data.step = step;
            mat_data.time = step * 1e-4; % 默认时间步长
            mat_data.particles_num = Particle.particles_num;
            
            % 质点数据
            mat_data.particles_coord = Particle.particles_coord;
            
            % 根据配置保存物理量
            if obj.output_quantities.velocity
                mat_data.particle_velocity = Particle.particle_velocity;
            end
            
            if obj.output_quantities.stress_xx || obj.output_quantities.stress_yy || obj.output_quantities.stress_xy
                mat_data.particle_stress = Particle.particle_stress;
            end
            
            mat_data.particle_strain = Particle.particle_strain;
            
            if obj.output_quantities.equivalent_plastic_strain
                mat_data.particle_plastic_strain = Particle.particle_plastic_strain;
                
                % 计算等效塑性应变 (von Mises等效塑性应变)
                plastic_strain = Particle.particle_plastic_strain;
                if ~isempty(plastic_strain)
                    plastic_strain_xx = plastic_strain(:, 1);
                    plastic_strain_yy = plastic_strain(:, 2);
                    plastic_strain_xy = plastic_strain(:, 3);
                    plastic_strain_z = plastic_strain(:, 4);
                    
                    mat_data.equivalent_plastic_strain = sqrt(2/3 * (plastic_strain_xx.^2 + plastic_strain_yy.^2 + ...
                                                                    plastic_strain_xy.^2 + plastic_strain_z.^2));
                end
            end
            
            mat_data.particle_elastic_strain = Particle.particle_elastic_strain;
            mat_data.particle_F = Particle.particle_F;
            mat_data.particle_J = Particle.particle_J;
            
            % 剪应力 (σ_xy)
            if obj.output_quantities.shear_stress
                if size(Particle.particle_stress, 2) >= 4
                    mat_data.shear_stress = Particle.particle_stress(:, 4);
                else
                    mat_data.shear_stress = zeros(Particle.particles_num, 1);
                end
            end
            
            % 垂直应力 (σ_yy)
            if obj.output_quantities.vertical_stress
                mat_data.vertical_stress = Particle.particle_stress(:, 2);
            end
            
            % 网格数据
            mat_data.grid_limits = Grid.grid_limits;
            mat_data.grid_size = Grid.grid_size;
            mat_data.gridnum_x = Grid.gridnum_x;
            mat_data.gridnum_y = Grid.gridnum_y;
            mat_data.grid_nodes = Grid.grid_nodes;
            
            % 材料参数
            if ~isempty(Particle.material_parameters)
                mat_data.material_parameters = Particle.material_parameters;
            end
            
            % 时间信息
            mat_data.dtime = 1e-4; % 默认时间步长
            mat_data.total_time = step * 1e-4; % 默认时间步长
        end
        
        %% # 导出完整模拟数据
        function export_complete_simulation(obj, Grid, Particle, simulation_obj)
            % export_complete_simulation - 导出完整模拟数据
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   simulation_obj - MPM_Simulation对象
            
            try
                % 准备完整模拟数据
                simulation_data = struct();
                
                % 模拟配置
                simulation_data.simulation_config = struct();
                simulation_data.simulation_config.dtime = simulation_obj.dtime;
                simulation_data.simulation_config.gravity = simulation_obj.gravity;
                simulation_data.simulation_config.solver_type = simulation_obj.solver_type;
                simulation_data.simulation_config.boundary_type = simulation_obj.boundary_type;
                simulation_data.simulation_config.constitutive_model = simulation_obj.constitutive_model;
                simulation_data.simulation_config.shape_function_type = simulation_obj.shape_function_type;
                simulation_data.simulation_config.mapping_type = simulation_obj.mapping_type;
                
                % 网格数据
                simulation_data.grid_data = struct();
                simulation_data.grid_data.grid_limits = Grid.grid_limits;
                simulation_data.grid_data.grid_size = Grid.grid_size;
                simulation_data.grid_data.gridnum_x = Grid.gridnum_x;
                simulation_data.grid_data.gridnum_y = Grid.gridnum_y;
                simulation_data.grid_data.grid_nodes = Grid.grid_nodes;
                
                % 质点初始数据
                simulation_data.initial_particle_data = struct();
                simulation_data.initial_particle_data.particles_coord = Particle.particles_coord;
                simulation_data.initial_particle_data.particles_num = Particle.particles_num;
                
                % 材料参数
                if ~isempty(Particle.material_parameters)
                    simulation_data.material_parameters = Particle.material_parameters;
                end
                
                % 性能统计
                if ~isempty(simulation_obj.performance_manager)
                    simulation_data.performance_stats = simulation_obj.performance_manager.performance_stats;
                end
                
                % 生成文件名
                mat_filename = 'complete_simulation_data.mat';
                mat_filepath = obj.get_output_file(mat_filename, 'output_type', 'mat');
                
                % 保存完整模拟数据
                save(mat_filepath, 'simulation_data');
                
                fprintf('完整模拟数据已导出: %s\n', mat_filepath);
                
            catch ME
                warning('完整模拟数据导出失败: %s', ME.message);
            end
        end
        
        %% # 从HDF5导出为MAT
        function export_hdf5_to_mat(obj, mat_filename)
            % export_hdf5_to_mat - 从HDF5数据导出为MAT文件
            %
            % 输入参数:
            %   mat_filename - MAT文件名（可选）
            
            if nargin < 2
                mat_filename = 'mpm_simulation_data.mat';
            end
            
            % 创建HDF5输出管理器来导出数据
            hdf5_config = struct();
            hdf5_config.output_dir = obj.output_dir;
            hdf5_manager = HDF5OutputManager(hdf5_config);
            hdf5_manager.export_to_mat(mat_filename);
        end
        
        %% # 加载MAT数据
        function data = load_mat_data(obj, step)
            % load_mat_data - 加载MAT数据
            %
            % 输入参数:
            %   step - 时间步数
            %
            % 输出参数:
            %   data - 加载的数据
            
            mat_filename = sprintf('step_%d.mat', step);
            mat_filepath = obj.get_output_file(mat_filename, 'output_type', 'mat');
            
            if ~exist(mat_filepath, 'file')
                error('MAT文件不存在: %s', mat_filepath);
            end
            
            % 加载数据
            loaded_data = load(mat_filepath);
            data = loaded_data.mat_data;
        end
        
        %% # 批量导出时间步数据
        function batch_export_timesteps(obj, steps, Grid, Particle)
            % batch_export_timesteps - 批量导出时间步数据
            %
            % 输入参数:
            %   steps - 时间步数组
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            
            fprintf('批量导出 %d 个时间步的MAT数据...\n', length(steps));
            
            for i = 1:length(steps)
                step = steps(i);
                try
                    obj.save_data(step, Grid, Particle);
                catch ME
                    warning('时间步 %d 导出失败: %s', step, ME.message);
                end
            end
            
            fprintf('批量导出完成\n');
        end
        
        %% # 创建数据摘要
        function create_data_summary(obj, Grid, Particle, simulation_obj)
            % create_data_summary - 创建数据摘要
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   simulation_obj - MPM_Simulation对象
            
            try
                % 创建数据摘要
                data_summary = struct();
                
                % 模拟信息
                data_summary.simulation_info = struct();
                data_summary.simulation_info.total_steps = simulation_obj.current_step;
                data_summary.simulation_info.total_time = simulation_obj.total_time;
                data_summary.simulation_info.dtime = simulation_obj.dtime;
                data_summary.simulation_info.solver_type = simulation_obj.solver_type;
                
                % 网格信息
                data_summary.grid_info = struct();
                data_summary.grid_info.grid_size = Grid.grid_size;
                data_summary.grid_info.grid_limits = Grid.grid_limits;
                data_summary.grid_info.gridnum_x = Grid.gridnum_x;
                data_summary.grid_info.gridnum_y = Grid.gridnum_y;
                
                % 质点信息
                data_summary.particle_info = struct();
                data_summary.particle_info.particles_num = Particle.particles_num;
                data_summary.particle_info.coord_range = [...
                    min(Particle.particles_coord(:,1)), max(Particle.particles_coord(:,1)); ...
                    min(Particle.particles_coord(:,2)), max(Particle.particles_coord(:,2))];
                
                % 材料信息
                if ~isempty(Particle.material_parameters)
                    data_summary.material_info = Particle.material_parameters;
                end
                
                % 生成文件名
                summary_filename = 'data_summary.mat';
                summary_filepath = obj.get_output_file(summary_filename, 'output_type', 'mat');
                
                % 保存数据摘要
                save(summary_filepath, 'data_summary');
                
                fprintf('数据摘要已创建: %s\n', summary_filepath);
                
            catch ME
                warning('数据摘要创建失败: %s', ME.message);
            end
        end
    end
end