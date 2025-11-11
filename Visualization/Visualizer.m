% 可视化类
% 实现MPM方法中的各种可视化功能
% 包括云图绘制、动画生成、曲线分析等
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================
classdef Visualizer
    %% # 可视化类 - 负责各种可视化功能
    methods (Static)
        %% # 显示初始状态
        function [h_fig, h_ax] = show_initial_state(Grid, Particle)
            % show_initial_state - 显示初始状态
            %
            % 语法:
            %   [h_fig, h_ax] = Visualizer.show_initial_state(Grid, Particle)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %
            % 输出参数:
            %   h_fig - figure句柄
            %   h_ax - axes句柄
            %
            % 说明:
            %   显示网格、边界条件和质点的初始状态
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
        function [h_fig, h_ax] = show_final_state(Grid, Particle, field_name)
            % show_final_state - 显示最终状态
            %
            % 语法:
            %   [h_fig, h_ax] = Visualizer.show_final_state(Grid, Particle)
            %   [h_fig, h_ax] = Visualizer.show_final_state(Grid, Particle, field_name)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   field_name - 要显示的物理量名称 (可选，默认为'stress_xx')
            %
            % 输出参数:
            %   h_fig - figure句柄
            %   h_ax - axes句柄
            %
            % 说明:
            %   显示模拟结束时的状态，支持多种物理量显示

            if nargin < 3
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

        %% # 获取物理量值（统一方法）
        function value = get_field_value_from_data(data, field_name)
            % get_field_value_from_data - 从数据中获取指定物理量的值
            %
            % 语法:
            %   value = Visualizer.get_field_value_from_data(data, field_name)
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

        %% # 绘制指定时间步云图
        function plot_timestep_cloud(step, field_name, Grid, data_dir)
            % plot_timestep_cloud - 绘制指定时间步云图
            %
            % 语法:
            %   Visualizer.plot_timestep_cloud(step, field_name, Grid)
            %   Visualizer.plot_timestep_cloud(step, field_name, Grid, data_dir)
            %
            % 输入参数:
            %   step - 时间步数
            %   field_name - 物理量名称
            %   Grid - Grid_2D对象
            %   data_dir - 数据目录 (包含HDF5文件的目录)
            if nargin < 4
                data_dir = './output';
            end

            data = DataManager.load_timestep_data(step, data_dir);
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
            full_title = Visualizer.build_timestep_title(field_name, step, data.time);
            
            % 创建临时Particle对象用于显示云图
            temp_particle = Particle_2D();
            temp_particle.particles_coord = data.particles_coord;
            temp_particle.particle_stress = data.particle_stress;
            temp_particle.particle_velocity = data.particle_velocity;
            temp_particle.particle_strain = data.particle_strain;
            
            % 使用统一方法获取物理量值
            value = Visualizer.get_field_value_from_data(data, field_name);
            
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

        %% # 使用预加载数据绘制指定时间步云图
        function plot_timestep_cloud_with_data(step, field_name, Grid, data_dir, data)
            % plot_timestep_cloud_with_data - 使用预加载数据绘制指定时间步云图
            %
            % 语法:
            %   Visualizer.plot_timestep_cloud_with_data(step, field_name, Grid, data_dir, data)
            %
            % 输入参数:
            %   step - 时间步数
            %   field_name - 物理量名称
            %   Grid - Grid_2D对象
            %   data_dir - 数据目录 (用于保存路径)
            %   data - 预加载的数据结构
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
            full_title = Visualizer.build_timestep_title(field_name, step, data.time);
            
            % 创建临时Particle对象用于显示云图
            temp_particle = Particle_2D();
            temp_particle.particles_coord = data.particles_coord;
            temp_particle.particle_stress = data.particle_stress;
            temp_particle.particle_velocity = data.particle_velocity;
            temp_particle.particle_strain = data.particle_strain;
            
            % 使用统一方法获取物理量值
            value = Visualizer.get_field_value_from_data(data, field_name);
            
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

        %% # 生成动画
        function generate_animation(field_name, Grid, data_dir, fps)
            % generate_animation - 生成动画
            %
            % 语法:
            %   Visualizer.generate_animation(field_name, Grid)
            %   Visualizer.generate_animation(field_name, Grid, data_dir)
            %   Visualizer.generate_animation(field_name, Grid, data_dir, fps)
            %
            % 输入参数:
            %   field_name - 物理量名称
            %   Grid - Grid_2D对象
            %   data_dir - 数据目录 (包含HDF5文件的目录)
            %   fps - 帧率 (可选，默认为10)
            if nargin < 3
                data_dir = './output';
            end
            if nargin < 4
                fps = 10;
            end

            % 检查HDF5文件
            filename = sprintf('%s/mpm_simulation.h5', data_dir);
            if ~exist(filename, 'file')
                warning('未找到时间步数据文件，请先运行模拟');
                return;
            end

            % 从HDF5文件获取总步数
            try
                total_steps = h5read(filename, '/metadata/total_steps');
            catch
                warning('无法读取HDF5文件中的总步数信息');
                return;
            end

            % 获取所有保存的时间步（使用DataManager检测保存间隔）
            save_interval = DataManager.get_save_interval(data_dir);
            saved_steps = save_interval:save_interval:total_steps;
            if isempty(saved_steps)
                warning('HDF5文件中没有保存的时间步数据');
                return;
            end

            fprintf('正在生成动画，共 %d 帧...\n', length(saved_steps));

            % 创建动画保存目录
            after_processing_dir = sprintf('%s/after_processing', data_dir);
            animations_dir = sprintf('%s/animations', after_processing_dir);
            if ~exist(animations_dir, 'dir')
                mkdir(animations_dir);
            end

            % 创建GIF文件
            gif_filename = sprintf('%s/animation_%s.gif', animations_dir, field_name);

            % 创建图窗
            [h_fig, h_ax] = PlotConfig.create_figure();

            for i = 1:length(saved_steps)
                data = DataManager.load_timestep_data(saved_steps(i), data_dir);
                if isempty(data)
                    continue;
                end

                % 清除当前图窗内容但不重置图窗设置
                cla(h_ax);

                % 显示网格和边界条件
                Grid.show_grid();
                h_boundary = Grid.show_boundary();
                hold(h_ax, 'on');

                % 使用统一标题构建方法
                full_title = Visualizer.build_timestep_title(field_name, saved_steps(i), data.time);
                
                % 创建临时Particle对象用于显示云图
                temp_particle = Particle_2D();
                temp_particle.particles_coord = data.particles_coord;
                temp_particle.particle_stress = data.particle_stress;
                temp_particle.particle_velocity = data.particle_velocity;
                temp_particle.particle_strain = data.particle_strain;
                
                % 使用统一方法获取物理量值
                value = Visualizer.get_field_value_from_data(data, field_name);
                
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
                        for j = 1:length(h_boundary)
                            if isvalid(h_boundary(j))
                                legend_handles(end+1) = h_boundary(j);
                                switch h_boundary(j).DisplayName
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

                % 捕获帧并保存为GIF
                frame = getframe(h_fig);
                im = frame2im(frame);
                [imind, cm] = rgb2ind(im, 256);

                % 写入GIF文件
                if i == 1
                    imwrite(imind, cm, gif_filename, 'gif', 'Loopcount', inf, 'DelayTime', 1/fps);
                else
                    imwrite(imind, cm, gif_filename, 'gif', 'WriteMode', 'append', 'DelayTime', 1/fps);
                end

                if rem(i, 10) == 0
                    fprintf('已处理 %d/%d 帧\n', i, length(saved_steps));
                end
            end

            fprintf('GIF动画已保存: %s\n', gif_filename);

            % 保持图窗打开，显示最后一帧
            fprintf('动画生成完成，最后一帧保持显示\n');
        end


        %% # 更新实时动画（改进版本）
        function update_realtime_animation(Grid, Particle, title_text, particle_region, time_value)
            % update_realtime_animation - 更新实时动画显示（改进版本）
            %
            % 语法:
            %   Visualizer.update_realtime_animation(Grid, Particle, title_text)
            %   Visualizer.update_realtime_animation(Grid, Particle, title_text, particle_region)
            %   Visualizer.update_realtime_animation(Grid, Particle, title_text, particle_region, time_value)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   title_text - 标题文本
            %   particle_region - 初始质点区域 [xmin, xmax, ymin, ymax] (可选)
            %   time_value - 时间值 (可选)
            %
            % 说明:
            %   改进版本：每次更新完全重绘，同时显示初始构型虚线框和当前质点填充云图
            %   修复图例缺失、图例遮挡、多图窗等问题
            if nargin < 4
                particle_region = [];
            end
            
            % 获取当前图窗和坐标轴
            h_fig = gcf;
            h_ax = gca;
            
            % 清除所有内容（完全重绘）
            cla(h_ax);
            
            % 重新绘制背景网格
            Grid.show_grid();
            hold on;
            
            % 重新绘制边界条件 - 显示Fixed X Y/Fixed X/Fixed Y信息
            h_boundary = Grid.show_boundary();
            
            % 重新绘制初始区域虚线（如果提供）
            if ~isempty(particle_region)
                x_min = particle_region(1);
                x_max = particle_region(2);
                y_min = particle_region(3);
                y_max = particle_region(4);
                x_rect = [x_min, x_max, x_max, x_min, x_min];
                y_rect = [y_min, y_min, y_max, y_max, y_min];
                
                % 只绘制黑色虚线边界，没有填充
                h_initial = plot(x_rect, y_rect, 'k--', 'LineWidth', PlotConfig.get_boundary_line_width(), ...
                    'Color', PlotConfig.get_boundary_color(), 'DisplayName', 'Initial Region');
            end
            
            % 重新绘制质点云图（填充显示）
            current_stress = Particle.particle_stress(:,1); % 默认显示x方向应力
            
            % 使用统一配置的云图参数
            value_size = PlotConfig.get_value_size();
            value_edge_color = PlotConfig.get_value_edge_color();
            value_edge_alpha = PlotConfig.get_value_edge_alpha();
            
            % 启用质点的图例显示
            h_particles = scatter(Particle.particles_coord(:,1), Particle.particles_coord(:,2), ...
                value_size, current_stress, 'filled', ...
                'DisplayName', 'Particles'); % 启用云图的legend显示
            h_particles.MarkerEdgeColor = value_edge_color;
            h_particles.MarkerEdgeAlpha = value_edge_alpha;
            
            % 坐标轴设置 - 使用Grid对象的固定范围
            axis('equal');
            xlim(Grid.grid_limits(1:2));
            ylim(Grid.grid_limits(3:4));
            
            % 颜色映射 - 使用统一配置
            PlotConfig.apply_colormap(gca);
            colorbar;
            box on;
            
            % 更新颜色映射范围以反映当前应力值
            if ~isempty(current_stress) && ~all(isnan(current_stress))
                stress_min = min(current_stress);
                stress_max = max(current_stress);
                % 确保颜色映射范围有效
                if stress_min == stress_max
                    % 如果所有值相同，设置一个小的范围
                    caxis([stress_min - 1e-6, stress_max + 1e-6]);
                else
                    caxis([stress_min, stress_max]);
                end
            end
            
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
            if exist('h_initial', 'var') && ~isempty(h_initial) && isvalid(h_initial)
                legend_handles(end+1) = h_initial;
                legend_entries{end+1} = 'Initial Region';
            end
            
            if ~isempty(legend_handles)
                % 使用最佳位置，避免遮挡图形内容
                legend(legend_handles, legend_entries, 'Location', 'best', 'AutoUpdate', 'off');
            end
            
            % 更新标题和时间显示
            if nargin >= 5 && ~isempty(time_value)
                % 添加时间显示
                PlotConfig.add_time_text(gca, time_value, [0.02, 0.98]);
                title(title_text, 'FontSize', PlotConfig.Font.TitleSize);
            else
                title(title_text, 'FontSize', PlotConfig.Font.TitleSize);
            end
            
            % 强制刷新显示
            drawnow;
        end


        %% # 计算中性轴竖向变形
        function [neutral_axis_data] = calculate_neutral_axis_deformation(Grid, Particle, data_dir, selected_steps)
            % calculate_neutral_axis_deformation - 计算中性轴竖向变形
            %
            % 语法:
            %   neutral_axis_data = Visualizer.calculate_neutral_axis_deformation(Grid, Particle)
            %   neutral_axis_data = Visualizer.calculate_neutral_axis_deformation(Grid, Particle, data_dir)
            %   neutral_axis_data = Visualizer.calculate_neutral_axis_deformation(Grid, Particle, data_dir, selected_steps)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   data_dir - 数据目录 (可选，默认为'./output')
            %   selected_steps - 选择的时间步数组 (可选，默认为所有保存的时间步)
            %
            % 输出参数:
            %   neutral_axis_data - 中性轴变形数据 [时间, x坐标, 竖向位移]
            %
            % 说明:
            %   计算梁中性轴（高度一半位置）沿梁长度方向的竖向变形
            %   基于初始位置在中性轴的质点索引，跟踪这些质点的变形
            %   横坐标：梁长度方向（X坐标）
            %   纵坐标：中性轴质点的竖向位移
            %   结果：中性轴在不同时间步的竖向变形曲线
            if nargin < 3
                data_dir = './output';
            end
            if nargin < 4
                % 如果没有指定时间步，使用所有保存的时间步
                selected_steps = DataManager.get_saved_timesteps(data_dir);
            end

            if isempty(selected_steps)
                neutral_axis_data = [];
                fprintf('没有找到保存的时间步数据\n');
                return;
            end

            fprintf('计算中性轴竖向变形，共 %d 个时间步...\n', length(selected_steps));

            % 从HDF5文件读取初始质点坐标 - 优先使用initial组的数据
            h5_file = sprintf('%s/mpm_simulation.h5', data_dir);
            initial_coords = [];
            try
                % 尝试从initial组读取初始坐标
                initial_coords = h5read(h5_file, '/initial/particles_coord')';
                fprintf('   从initial组读取初始坐标\n');
            catch ME1
                try
                    % 尝试读取第一个保存的时间步
                    first_step = selected_steps(1);
                    step_group = sprintf('/timestep_%06d', first_step);
                    initial_coords = h5read(h5_file, [step_group '/particles_coord'])';
                    fprintf('   从时间步 %d 读取初始坐标\n', first_step);
                catch ME2
                    try
                        % 尝试读取时间步000001
                        initial_coords = h5read(h5_file, '/timestep_000001/particles_coord')';
                        fprintf('   从时间步000001读取初始坐标\n');
                    catch ME3
                        try
                            % 尝试从metadata读取初始区域并生成近似坐标
                            particles_region = h5read(h5_file, '/metadata/particles_region');
                            particles_num = h5read(h5_file, '/metadata/particles_num');
                            % 生成均匀分布的初始坐标
                            x_range = linspace(particles_region(1), particles_region(2), ceil(sqrt(particles_num)));
                            y_range = linspace(particles_region(3), particles_region(4), ceil(sqrt(particles_num)));
                            [X, Y] = meshgrid(x_range, y_range);
                            initial_coords = [X(:), Y(:)];
                            initial_coords = initial_coords(1:particles_num, :); % 截取到实际质点数量
                            fprintf('   使用近似初始坐标\n');
                        catch ME4
                            warning('无法读取任何初始质点坐标信息，使用零坐标');
                            particles_num = h5read(h5_file, '/metadata/particles_num');
                            initial_coords = zeros(particles_num, 2);
                        end
                    end
                end
            end

            % 计算中性轴位置（梁高度的一半）
            if isempty(initial_coords) || all(initial_coords(:) == 0)
                warning('初始坐标无效，无法计算中性轴');
                neutral_axis_data = [];
                return;
            end
            
            beam_height = max(initial_coords(:,2)) - min(initial_coords(:,2));
            if beam_height <= 0
                warning('梁高度无效，无法计算中性轴');
                neutral_axis_data = [];
                return;
            end
            
            neutral_axis_y = min(initial_coords(:,2)) + beam_height / 2;
            
            % 找到初始位置在中性轴附近的质点索引
            neutral_axis_tolerance = beam_height * 0.05; % 5% 容差，更精确
            neutral_particle_indices = find(abs(initial_coords(:,2) - neutral_axis_y) < neutral_axis_tolerance);
            
            if isempty(neutral_particle_indices)
                warning('未找到初始位置在中性轴附近的质点，尝试扩大容差范围');
                neutral_axis_tolerance = beam_height * 0.1; % 扩大容差到10%
                neutral_particle_indices = find(abs(initial_coords(:,2) - neutral_axis_y) < neutral_axis_tolerance);
                
                if isempty(neutral_particle_indices)
                    warning('仍然未找到初始位置在中性轴附近的质点');
                    neutral_axis_data = [];
                    return;
                end
            end

            fprintf('   找到 %d 个初始位置在中性轴附近的质点\n', length(neutral_particle_indices));

            % 为每个时间步存储中性轴变形数据
            neutral_axis_data = cell(length(selected_steps), 1);
            valid_steps = 0;

            for i = 1:length(selected_steps)
                data = DataManager.load_timestep_data(selected_steps(i), data_dir);
                if isempty(data)
                    continue;
                end

                % 计算中性轴质点的竖向位移 - 基于质点索引跟踪
                current_coords = data.particles_coord;
                if size(current_coords, 1) ~= size(initial_coords, 1)
                    warning('时间步 %d 的质点数量不匹配，跳过', selected_steps(i));
                    continue;
                end

                % 计算竖向位移 - 使用相同的质点索引
                vertical_displacement = current_coords(neutral_particle_indices, 2) - initial_coords(neutral_particle_indices, 2);
                x_coords = initial_coords(neutral_particle_indices, 1); % 使用初始x坐标
                
                % 按x坐标排序
                [sorted_x, sort_idx] = sort(x_coords);
                sorted_displacement = vertical_displacement(sort_idx);
                
                neutral_axis_data{i} = [data.time * ones(size(sorted_x)), sorted_x, sorted_displacement];
                valid_steps = valid_steps + 1;
            end

            if valid_steps == 0
                neutral_axis_data = [];
                warning('没有有效的时间步数据可用于中性轴变形计算');
            else
                fprintf('中性轴竖向变形计算完成，处理了 %d/%d 个有效时间步\n', valid_steps, length(selected_steps));
            end
        end

        %% # 绘制中性轴竖向变形曲线
        function plot_neutral_axis_deformation(Grid, Particle, output_dir, selected_steps)
            % plot_neutral_axis_deformation - 绘制中性轴竖向变形曲线
            %
            % 语法:
            %   Visualizer.plot_neutral_axis_deformation(Grid, Particle)
            %   Visualizer.plot_neutral_axis_deformation(Grid, Particle, output_dir)
            %   Visualizer.plot_neutral_axis_deformation(Grid, Particle, output_dir, selected_steps)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   output_dir - 输出目录 (可选，默认为'./output')
            %   selected_steps - 选择的时间步数组 (可选，默认为关键时间步)
            if nargin < 3
                output_dir = './output';
            end
            if nargin < 4
                % 如果没有指定时间步，使用间隔时间步：每10个时间步选择一个
                saved_steps = DataManager.get_saved_timesteps(output_dir);
                if ~isempty(saved_steps)
                    % 选择间隔时间步：初始、每10步、最终
                    step_interval = 10;
                    selected_steps = saved_steps(1:step_interval:end);
                    % 确保包含最终时间步
                    if selected_steps(end) ~= saved_steps(end)
                        selected_steps(end+1) = saved_steps(end);
                    end
                    % 限制最多显示10条曲线
                    if length(selected_steps) > 10
                        selected_steps = selected_steps(1:10);
                    end
                else
                    selected_steps = [];
                end
            end

            % 如果Particle为空，创建一个空的Particle对象
            if isempty(Particle)
                Particle = Particle_2D();
            end

            neutral_axis_data = Visualizer.calculate_neutral_axis_deformation(Grid, Particle, output_dir, selected_steps);
            if isempty(neutral_axis_data)
                warning('无法计算中性轴变形数据');
                return;
            end

            [h_fig, h_ax] = PlotConfig.create_figure();

            % 绘制所有有效时间步的中性轴变形
            total_steps = length(neutral_axis_data);
            valid_steps = 0;
            
            % 定义丰富的颜色、线型和标记组合
            colors = {'b', 'r', 'g', 'm', 'c', 'k', [0.5 0.5 0.5], [0.8 0.2 0.2], [0.2 0.8 0.2], [0.2 0.2 0.8]};
            line_styles = {'-', '--', ':', '-.'};
            markers = {'o', 's', '^', 'd', 'v', '>', '<', 'p', 'h', '*'};
            
            legend_entries = {};
            plot_handles = [];
            
            % 绘制所有有效的时间步
            for step_idx = 1:total_steps
                if ~isempty(neutral_axis_data{step_idx})
                    data = neutral_axis_data{step_idx};
                    valid_steps = valid_steps + 1;
                    
                    % 为每个时间步选择不同的样式组合
                    color_idx = mod(valid_steps-1, length(colors)) + 1;
                    line_idx = mod(valid_steps-1, length(line_styles)) + 1;
                    marker_idx = mod(valid_steps-1, length(markers)) + 1;
                    
                    % 绘制曲线并保存句柄
                    h = plot(data(:,2), data(:,3), ...
                         [colors{color_idx} line_styles{line_idx}], ...
                         'LineWidth', PlotConfig.get_plot_line_width(), ...
                         'Marker', markers{marker_idx}, ...
                         'MarkerSize', 4, ...
                         'MarkerFaceColor', colors{color_idx}, ...
                         'MarkerEdgeColor', colors{color_idx});
                    
                    plot_handles(end+1) = h;
                    
                    time_value = data(1,1);
                    if time_value == 0
                        legend_entries{end+1} = 'Initial State';
                    elseif step_idx == total_steps
                        legend_entries{end+1} = sprintf('Final State (t=%.2fs)', time_value);
                    else
                        legend_entries{end+1} = sprintf('t=%.2fs', time_value);
                    end
                    hold on;
                end
            end
            
            % 确保图例条目数量与有效步数匹配
            if length(legend_entries) ~= valid_steps
                fprintf('   警告: 图例条目数量(%d)与有效步数(%d)不匹配，重新创建图例\n', length(legend_entries), valid_steps);
                legend_entries = cell(1, valid_steps);
                for i = 1:valid_steps
                    if i == 1
                        legend_entries{i} = 'Initial State';
                    elseif i == valid_steps
                        legend_entries{i} = sprintf('Final State');
                    else
                        legend_entries{i} = sprintf('Time Step %d', i);
                    end
                end
                
                % 使用统一配置设置专业绘图样式
                xlabel('Beam Length (m)', 'FontSize', PlotConfig.Font.LabelSize, 'FontName', PlotConfig.Font.Name);
                ylabel('Neutral Axis Vertical Displacement (m)', 'FontSize', PlotConfig.Font.LabelSize, 'FontName', PlotConfig.Font.Name);
                title('Neutral Axis Vertical Deformation', 'FontSize', PlotConfig.Font.TitleSize, 'FontName', PlotConfig.Font.Name);
                grid on;
                
                % 添加专业框线（上框线和右框线）
                PlotConfig.add_professional_box(h_ax);
                
                % 简化图例处理 - 只显示关键时间步
                if valid_steps > 0
                    % 选择关键时间步：初始、1/4、1/2、3/4、最终
                    key_indices = [1, max(1, floor(valid_steps/4)), floor(valid_steps/2), ...
                                  min(valid_steps, floor(3*valid_steps/4)), valid_steps];
                    key_indices = unique(key_indices); % 确保不重复
                    key_indices = key_indices(key_indices <= valid_steps); % 确保不超出范围
                    
                    % 创建关键时间步的图例句柄和标签
                    key_handles = plot_handles(key_indices);
                    key_legend = legend_entries(key_indices);
                    
                    % 添加图例 - 确保句柄和标签数量匹配
                    if ~isempty(key_legend) && length(key_handles) == length(key_legend)
                        legend(key_handles, key_legend, 'Location', 'best');
                    else
                        % 如果数量不匹配，使用所有有效步数
                        legend(plot_handles, legend_entries, 'Location', 'best');
                    end
                end
            end
            
            % 使用统一配置设置专业绘图样式
            xlabel('Beam Length (m)', 'FontSize', PlotConfig.Font.LabelSize, 'FontName', PlotConfig.Font.Name);
            ylabel('Neutral Axis Vertical Displacement (m)', 'FontSize', PlotConfig.Font.LabelSize, 'FontName', PlotConfig.Font.Name);
            title('Neutral Axis Vertical Deformation', 'FontSize', PlotConfig.Font.TitleSize, 'FontName', PlotConfig.Font.Name);
            grid on;
            
            % 添加专业框线（上框线和右框线）
            PlotConfig.add_professional_box(h_ax);
            
            % 简化图例处理 - 只显示关键时间步
            if valid_steps > 0
                % 选择关键时间步：初始、1/4、1/2、3/4、最终
                key_indices = [1, max(1, floor(valid_steps/4)), floor(valid_steps/2), ...
                              min(valid_steps, floor(3*valid_steps/4)), valid_steps];
                key_indices = unique(key_indices); % 确保不重复
                key_indices = key_indices(key_indices <= valid_steps); % 确保不超出范围
                
                % 创建关键时间步的图例句柄和标签
                key_handles = plot_handles(key_indices);
                key_legend = legend_entries(key_indices);
                
                % 添加图例 - 确保句柄和标签数量匹配
                if ~isempty(key_legend) && length(key_handles) == length(key_legend)
                    legend(key_handles, key_legend, 'Location', 'best');
                else
                    % 如果数量不匹配，使用所有有效步数
                    legend(plot_handles, legend_entries, 'Location', 'best');
                end
            end

            % 保存图片
            saveas(gcf, sprintf('%s/neutral_axis_deformation.png', output_dir));
            fprintf('中性轴竖向变形曲线已保存: %s/neutral_axis_deformation.png\n', output_dir);

            % 添加暂停确保图形显示
            pause(0.2);
        end

        %% # 统一标题构建方法（消除重复代码）
        function full_title = build_timestep_title(field_name, step, time_value)
            % build_timestep_title - 统一构建时间步标题
            %
            % 语法:
            %   full_title = Visualizer.build_timestep_title(field_name, step, time_value)
            %
            % 输入参数:
            %   field_name - 物理量名称
            %   step - 时间步编号
            %   time_value - 时间值
            %
            % 输出参数:
            %   full_title - 完整的标题字符串
            %
            % 说明:
            %   消除重复的标题构建代码，统一标题格式
            
            full_title = sprintf('%s (Step: %d, Time: %.4fs)', ...
                PlotConfig.get_field_title(field_name), step, time_value);
        end
    end
end