% 静态可视化管理器类
% 负责静态可视化功能，如初始状态、最终状态、指定时间步云图等
% 继承自VisualizerBase基类
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月
% ================================================================
classdef StaticVisualizer
    %% # 静态可视化管理器类 - 负责静态可视化功能

    methods
        %% # 构造函数
        function obj = StaticVisualizer()
            % StaticVisualizer - 静态可视化管理器构造函数
            %
            % 语法:
            %   static_visualizer = StaticVisualizer()
            %
            % 输出参数:
            %   static_visualizer - StaticVisualizer对象
        end

        %% # 初始化
        function obj = initialize(obj, config)
            % initialize - 初始化静态可视化管理器
            %
            % 语法:
            %   obj = obj.initialize(config)
            %
            % 输入参数:
            %   config - 配置结构体
            %
            % 输出参数:
            %   obj - 更新后的StaticVisualizer对象
            % 配置参数目前未使用，为未来扩展预留
        end

        %% # 显示初始状态
        function [h_fig, h_ax] = show_initial_state(obj, Grid, Particle)
            % show_initial_state - 显示初始状态
            %
            % 语法:
            %   [h_fig, h_ax] = obj.show_initial_state(Grid, Particle)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %
            % 输出参数:
            %   h_fig - figure句柄
            %   h_ax - axes句柄
            [h_fig, h_ax] = PlotConfig.create_figure();
            Grid.show_grid();
            Grid.show_boundary();
            hold on;
            Particle.show_particles(Grid.grid_limits);
            PlotConfig.add_title('Initial State');
            grid on;

            % 添加暂停确保图形显示
            pause(0.5);
        end

        %% # 显示最终状态
        function [h_fig, h_ax] = show_final_state(obj, Grid, Particle, field_name)
            % show_final_state - 显示最终状态
            %
            % 语法:
            %   [h_fig, h_ax] = obj.show_final_state(Grid, Particle)
            %   [h_fig, h_ax] = obj.show_final_state(Grid, Particle, field_name)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   field_name - 要显示的物理量名称 (可选，默认为'stress_xx')
            %
            % 输出参数:
            %   h_fig - figure句柄
            %   h_ax - axes句柄
            if nargin < 4
                field_name = 'stress_xx'; % 默认显示x方向应力
            end

            [h_fig, h_ax] = PlotConfig.create_figure();

            % 使用统一配置的云图绘制方法
            [value, color_label] = PlotConfig.get_field_value(Particle, field_name);
            title_text = PlotConfig.get_field_title(field_name);
            title_text = ['Final ' title_text];

            h = PlotConfig.plot_contour(h_ax, Particle, field_name, title_text, Grid.grid_limits);

            % 添加暂停确保图形显示
            pause(0.5);
        end

        %% # 绘制指定时间步云图
        function plot_timestep_cloud(obj, step, field_name, Grid, data_dir, case_type)
            % plot_timestep_cloud - 绘制指定时间步云图
            %
            % 语法:
            %   obj.plot_timestep_cloud(step, field_name, Grid)
            %   obj.plot_timestep_cloud(step, field_name, Grid, data_dir)
            %   obj.plot_timestep_cloud(step, field_name, Grid, data_dir, case_type)
            %
            % 输入参数:
            %   step - 时间步数
            %   field_name - 物理量名称
            %   Grid - Grid_2D对象
            %   data_dir - 数据目录 (包含HDF5文件的目录)
            %   case_type - 案例类型（可选）
            if nargin < 5
                data_dir = './output';
            end
            if nargin < 6
                case_type = DirectoryManager.CASE_BEAM; % 默认案例类型
            end

            % 创建HDF5输出管理器来加载数据
            hdf5_config = struct();
            hdf5_config.case_type = case_type;
            hdf5_manager = HDF5OutputManager(hdf5_config);
            data = hdf5_manager.load_timestep_data(step);
            if isempty(data)
                warning('无法加载时间步 %d 的数据', step);
                return;
            end

            [h_fig, h_ax] = PlotConfig.create_figure();

            % 显示网格和边界条件
            Grid.show_grid();
            h_boundary = Grid.show_boundary();
            hold on;

            % 使用统一标题构建方法
            full_title = obj.build_timestep_title(field_name, step, data.time);

            % 创建临时Particle对象用于显示云图
            temp_particle = Particle_2D();
            temp_particle.particles_coord = data.particles_coord;
            temp_particle.particle_stress = data.particle_stress;
            temp_particle.particle_velocity = data.particle_velocity;
            temp_particle.particle_strain = data.particle_strain;

            % 使用统一方法获取物理量值
            value = obj.get_field_value_from_data(data, field_name);

            % 使用与实时动画相同的show_value方法
            h_particles = temp_particle.show_value(value, Grid.grid_limits);
            PlotConfig.apply_colormap(h_ax);
            colorbar;
            title(full_title, 'FontSize', PlotConfig.Font.TitleSize, 'FontName', PlotConfig.Font.Name);

            % 添加初始区域虚线（与实时动画保持一致）
            try
                % 尝试从HDF5文件读取初始区域
                h5_file = sprintf('%s/mpm_simulation.h5', data_dir);
                particle_region = h5read(h5_file, '/metadata/particles_region');

                x_min = particle_region(1);
                x_max = particle_region(2);
                y_min = particle_region(3);
                y_max = particle_region(4);
                x_rect = [x_min, x_max, x_max, x_min, x_min];
                y_rect = [y_min, y_min, y_max, y_max, y_min];
                h_initial = plot(h_ax, x_rect, y_rect, 'k--', 'LineWidth', PlotConfig.get_boundary_line_width(), ...
                    'Color', PlotConfig.get_boundary_color(), 'DisplayName', 'Initial Region');

                % 添加完整图例（边界条件、质点、初始区域）
                legend_entries = {};
                legend_handles = [];

                % 添加边界条件图例 - 显示Fixed X Y/Fixed X/Fixed Y信息
                if ~isempty(h_boundary)
                    for i = 1:length(h_boundary)
                        if isvalid(h_boundary(i))
                            legend_handles(end+1) = h_boundary(i);
                            switch h_boundary(i).DisplayName
                                case 'Fixed XY'
                                    legend_entries{end+1} = 'Fixed XY';
                                case 'Fixed X'
                                    legend_entries{end+1} = 'Fixed X';
                                case 'Fixed Y'
                                    legend_entries{end+1} = 'Fixed Y';
                                otherwise
                                    legend_entries{end+1} = 'Boundary';
                            end
                        end
                    end
                end

                % 添加质点图例
                if ~isempty(h_particles) && isvalid(h_particles)
                    legend_handles(end+1) = h_particles;
                    legend_entries{end+1} = 'Particles';
                end

                % 添加初始区域图例
                if ~isempty(h_initial) && isvalid(h_initial)
                    legend_handles(end+1) = h_initial;
                    legend_entries{end+1} = 'Initial Region';
                end

                if ~isempty(legend_handles)
                    legend(legend_handles, legend_entries, 'Location', 'northeast', 'AutoUpdate', 'off');
                end
            catch
                % 如果无法读取初始区域，跳过
            end

            % 保存图片到后处理目录的images文件夹
            after_processing_dir = sprintf('%s/after_processing', data_dir);
            images_dir = sprintf('%s/images', after_processing_dir);
            if ~exist(images_dir, 'dir')
                mkdir(images_dir);
            end

            saveas(gcf, sprintf('%s/cloud_%s_step%06d.png', images_dir, field_name, step));
            fprintf('已保存云图: %s/cloud_%s_step%06d.png\n', images_dir, field_name, step);

            % 添加暂停确保图形显示
            pause(0.2);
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
        %% # 使用预加载数据绘制指定时间步云图
        function plot_timestep_cloud_with_data(obj, step, field_name, Grid, data_dir, data, case_type)
            % plot_timestep_cloud_with_data - 使用预加载数据绘制指定时间步云图
            %
            % 语法:
            %   obj.plot_timestep_cloud_with_data(step, field_name, Grid, data_dir, data)
            %   obj.plot_timestep_cloud_with_data(step, field_name, Grid, data_dir, data, case_type)
            %
            % 输入参数:
            %   step - 时间步数
            %   field_name - 物理量名称
            %   Grid - Grid_2D对象
            %   data_dir - 数据目录 (用于保存路径)
            %   data - 预加载的数据结构
            %   case_type - 案例类型（可选）
            %
            % 说明:
            %   与plot_timestep_cloud功能相同，但使用预加载数据避免重复读取HDF5文件
            if isempty(data)
                warning('预加载数据为空，无法绘制云图');
                return;
            end

            [h_fig, h_ax] = PlotConfig.create_figure();

            % 显示网格和边界条件
            Grid.show_grid();
            h_boundary = Grid.show_boundary();
            hold on;

            % 使用统一标题构建方法
            full_title = obj.build_timestep_title(field_name, step, data.time);

            % 创建临时Particle对象用于显示云图
            temp_particle = Particle_2D();
            temp_particle.particles_coord = data.particles_coord;
            temp_particle.particle_stress = data.particle_stress;
            temp_particle.particle_velocity = data.particle_velocity;
            temp_particle.particle_strain = data.particle_strain;

            % 使用统一方法获取物理量值
            value = obj.get_field_value_from_data(data, field_name);

            % 使用与实时动画相同的show_value方法
            h_particles = temp_particle.show_value(value, Grid.grid_limits);
            PlotConfig.apply_colormap(h_ax);
            colorbar;
            title(full_title, 'FontSize', PlotConfig.Font.TitleSize, 'FontName', PlotConfig.Font.Name);

            % 添加初始区域虚线（与实时动画保持一致）
            try
                % 尝试从HDF5文件读取初始区域
                h5_file = sprintf('%s/mpm_simulation.h5', data_dir);
                particle_region = h5read(h5_file, '/metadata/particles_region');

                x_min = particle_region(1);
                x_max = particle_region(2);
                y_min = particle_region(3);
                y_max = particle_region(4);
                x_rect = [x_min, x_max, x_max, x_min, x_min];
                y_rect = [y_min, y_min, y_max, y_max, y_min];
                h_initial = plot(h_ax, x_rect, y_rect, 'k--', 'LineWidth', PlotConfig.get_boundary_line_width(), ...
                    'Color', PlotConfig.get_boundary_color(), 'DisplayName', 'Initial Region');

                % 添加完整图例（边界条件、质点、初始区域）
                legend_entries = {};
                legend_handles = [];

                % 添加边界条件图例 - 显示Fixed X Y/Fixed X/Fixed Y信息
                if ~isempty(h_boundary)
                    for i = 1:length(h_boundary)
                        if isvalid(h_boundary(i))
                            legend_handles(end+1) = h_boundary(i);
                            switch h_boundary(i).DisplayName
                                case 'Fixed XY'
                                    legend_entries{end+1} = 'Fixed XY';
                                case 'Fixed X'
                                    legend_entries{end+1} = 'Fixed X';
                                case 'Fixed Y'
                                    legend_entries{end+1} = 'Fixed Y';
                                otherwise
                                    legend_entries{end+1} = 'Boundary';
                            end
                        end
                    end
                end

                % 添加质点图例
                if ~isempty(h_particles) && isvalid(h_particles)
                    legend_handles(end+1) = h_particles;
                    legend_entries{end+1} = 'Particles';
                end

                % 添加初始区域图例
                if ~isempty(h_initial) && isvalid(h_initial)
                    legend_handles(end+1) = h_initial;
                    legend_entries{end+1} = 'Initial Region';
                end

                if ~isempty(legend_handles)
                    legend(legend_handles, legend_entries, 'Location', 'northeast', 'AutoUpdate', 'off');
                end
            catch
                % 如果无法读取初始区域，跳过
            end

            % 保存图片到后处理目录的images文件夹
            after_processing_dir = sprintf('%s/after_processing', data_dir);
            images_dir = sprintf('%s/images', after_processing_dir);
            if ~exist(images_dir, 'dir')
                mkdir(images_dir);
            end

            saveas(gcf, sprintf('%s/cloud_%s_step%06d.png', images_dir, field_name, step));
            fprintf('已保存云图: %s/cloud_%s_step%06d.png\n', images_dir, field_name, step);

            % 添加暂停确保图形显示
            pause(0.2);
        end
    end
end