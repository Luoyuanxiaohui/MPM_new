% 可视化基类
% 包含可视化功能的通用方法和工具函数
% 所有可视化管理器的基类
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月
% ================================================================
classdef VisualizerBase
    %% # 可视化基类 - 包含通用可视化功能
    
    methods
        %% # 构造函数
        function obj = VisualizerBase()
            % VisualizerBase - 可视化基类构造函数
            %
            % 语法:
            %   visualizer_base = VisualizerBase()
            %
            % 输出参数:
            %   visualizer_base - VisualizerBase对象
        end
        
        %% # 初始化方法（子类可重写）
        function obj = initialize(obj, config)
            % initialize - 初始化可视化管理器
            %
            % 语法:
            %   obj = obj.initialize(config)
            %
            % 输入参数:
            %   config - 配置结构体
            %
            % 输出参数:
            %   obj - 更新后的可视化管理器对象
            % 基类实现为空，子类可重写
        end
        
        %% # 获取物理量值（统一方法）
        function value = get_field_value_from_data(obj, data, field_name)
            % get_field_value_from_data - 从数据中获取指定物理量的值
            %
            % 语法:
            %   value = obj.get_field_value_from_data(data, field_name)
            %
            % 输入参数:
            %   data - 从HDF5加载的数据结构
            %   field_name - 物理量名称
            %
            % 输出参数:
            %   value - 物理量值数组
            switch field_name
                case 'stress_xx'
                    value = data.particle_stress(:, 1);
                case 'stress_yy'
                    value = data.particle_stress(:, 2);
                case 'stress_z'
                    value = data.particle_stress(:, 3);  % σ_z现在是第3分量
                case 'stress_xy'
                    value = data.particle_stress(:, 4);  % σ_xy现在是第4分量
                case 'velocity_x'
                    value = data.particle_velocity(:, 1);
                case 'velocity_y'
                    value = data.particle_velocity(:, 2);
                case 'strain_xx'
                    value = data.particle_strain(:, 1);
                case 'strain_yy'
                    value = data.particle_strain(:, 2);
                case 'strain_xy'
                    value = data.particle_strain(:, 3);
                case 'plastic_strain_xx'
                    value = data.particle_plastic_strain(:, 1);
                case 'plastic_strain_yy'
                    value = data.particle_plastic_strain(:, 2);
                case 'plastic_strain_xy'
                    value = data.particle_plastic_strain(:, 3);
                case 'plastic_strain_z'
                    value = data.particle_plastic_strain(:, 4);
                case 'plastic_strain_equivalent'
                    % 计算等效塑性应变: ε_p_eq = √(2/3 * ε_p_ij : ε_p_ij)
                    plastic_strain = data.particle_plastic_strain;
                    value = sqrt(2/3 * (plastic_strain(:,1).^2 + plastic_strain(:,2).^2 + ...
                                       plastic_strain(:,3).^2 + plastic_strain(:,4).^2));
                case 'elastic_strain_xx'
                    value = data.particle_elastic_strain(:, 1);
                case 'elastic_strain_yy'
                    value = data.particle_elastic_strain(:, 2);
                case 'elastic_strain_xy'
                    value = data.particle_elastic_strain(:, 3);
                otherwise
                    value = data.particle_stress(:, 1);
            end
        end
        
        %% # 统一标题构建方法
        function full_title = build_timestep_title(obj, field_name, step, time_value)
            % build_timestep_title - 统一构建时间步标题
            %
            % 语法:
            %   full_title = obj.build_timestep_title(field_name, step, time_value)
            %
            % 输入参数:
            %   field_name - 物理量名称
            %   step - 时间步编号
            %   time_value - 时间值
            %
            % 输出参数:
            %   full_title - 完整的标题字符串
            full_title = sprintf('%s (Step: %d, Time: %.4fs)', ...
                PlotConfig.get_field_title(field_name), step, time_value);
        end
        
        %% # 检查数据有效性
        function is_valid = check_data_validity(obj, data)
            % check_data_validity - 检查数据有效性
            %
            % 语法:
            %   is_valid = obj.check_data_validity(data)
            %
            % 输入参数:
            %   data - 数据结构
            %
            % 输出参数:
            %   is_valid - 数据是否有效
            is_valid = ~isempty(data) && ...
                      isfield(data, 'particles_coord') && ...
                      isfield(data, 'particle_stress') && ...
                      isfield(data, 'time');
        end
        
        %% # 获取保存的时间步
        function saved_steps = get_saved_timesteps(obj, data_dir, case_type)
            % get_saved_timesteps - 获取保存的时间步
            %
            % 语法:
            %   saved_steps = obj.get_saved_timesteps(data_dir)
            %   saved_steps = obj.get_saved_timesteps(data_dir, case_type)
            %
            % 输入参数:
            %   data_dir - 数据目录
            %   case_type - 案例类型（可选）
            %
            % 输出参数:
            %   saved_steps - 保存的时间步数组
            try
                hdf5_config = struct();
                if nargin >= 3 && ~isempty(case_type)
                    hdf5_config.case_type = case_type;
                else
                    hdf5_config.case_type = DirectoryManager.CASE_BEAM; % 默认案例类型
                end
                hdf5_manager = HDF5OutputManager(hdf5_config);
                saved_steps = hdf5_manager.get_saved_timesteps();
            catch
                saved_steps = [];
            end
        end
    end
end