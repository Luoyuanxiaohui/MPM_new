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
            pause(1);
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

            % 根据选择的物理量显示相应的云图
            switch field_name
                case 'stress_xx'
                    value = Particle.particle_stress(:, 1);
                    title_text = 'Final Stress XX Contour';
                    color_label = 'Stress (Pa)';
                case 'stress_yy'
                    value = Particle.particle_stress(:, 2);
                    title_text = 'Final Stress YY Contour';
                    color_label = 'Stress (Pa)';
                case 'stress_xy'
                    value = Particle.particle_stress(:, 3);
                    title_text = 'Final Shear Stress Contour';
                    color_label = 'Stress (Pa)';
                case 'velocity_x'
                    value = Particle.particle_velocity(:, 1);
                    title_text = 'Final Velocity X Contour';
                    color_label = 'Velocity (m/s)';
                case 'velocity_y'
                    value = Particle.particle_velocity(:, 2);
                    title_text = 'Final Velocity Y Contour';
                    color_label = 'Velocity (m/s)';
                case 'strain_xx'
                    value = Particle.particle_strain(:, 1);
                    title_text = 'Final Strain XX Contour';
                    color_label = 'Strain';
                otherwise
                    value = Particle.particle_stress(:, 1);
                    title_text = 'Final Stress Contour';
                    color_label = 'Stress (Pa)';
            end

            % 使用统一配置的云图绘制方法
            h = PlotConfig.plot_contour(h_ax, Particle, field_name, title_text, Grid.grid_limits);

            % 添加暂停确保图形显示
            pause(1);
        end

        %% # 绘制指定时间步云图
        function plot_timestep_cloud(step, field_name, Grid, output_dir)
            % plot_timestep_cloud - 绘制指定时间步云图
            %
            % 语法:
            %   Visualizer.plot_timestep_cloud(step, field_name, Grid)
            %   Visualizer.plot_timestep_cloud(step, field_name, Grid, output_dir)
            %
            % 输入参数:
            %   step - 时间步数
            %   field_name - 物理量名称
            %   Grid - Grid_2D对象
            %   output_dir - 输出目录 (可选，默认为'./output')
            if nargin < 4
                output_dir = './output';
            end

            data = DataManager.load_timestep_data(step, output_dir);
            if isempty(data)
                return;
            end

            [h_fig, h_ax] = PlotConfig.create_figure();

            % 显示网格和边界条件
            Grid.show_grid();
            Grid.show_boundary();
            hold on;

            switch field_name
                case 'stress_xx'
                    value = data.particle_stress(:, 1);
                    title_text = 'Stress XX Contour';
                    color_label = 'Stress (Pa)';
                case 'stress_yy'
                    value = data.particle_stress(:, 2);
                    title_text = 'Stress YY Contour';
                    color_label = 'Stress (Pa)';
                case 'stress_xy'
                    value = data.particle_stress(:, 3);
                    title_text = 'Shear Stress Contour';
                    color_label = 'Stress (Pa)';
                case 'velocity_x'
                    value = data.particle_velocity(:, 1);
                    title_text = 'Velocity X Contour';
                    color_label = 'Velocity (m/s)';
                case 'velocity_y'
                    value = data.particle_velocity(:, 2);
                    title_text = 'Velocity Y Contour';
                    color_label = 'Velocity (m/s)';
                case 'strain_xx'
                    value = data.particle_strain(:, 1);
                    title_text = 'Strain XX Contour';
                    color_label = 'Strain';
                otherwise
                    value = data.particle_stress(:, 1);
                    title_text = 'Stress Contour';
                    color_label = 'Stress (Pa)';
            end

            % 使用统一配置的云图绘制方法
            full_title = sprintf('%s (Step: %d, Time: %.4fs)', title_text, step, data.time);
            h = PlotConfig.plot_contour(h_ax, data, field_name, full_title, Grid.grid_limits);

            % 保存图片
            saveas(gcf, sprintf('%s/cloud_%s_step%06d.png', output_dir, field_name, step));
            fprintf('已保存云图: %s/cloud_%s_step%06d.png\n', output_dir, field_name, step);

            % 添加暂停确保图形显示
            pause(0.5);
        end

        %% # 生成动画
        function generate_animation(field_name, Grid, output_dir, fps)
            % generate_animation - 生成动画
            %
            % 语法:
            %   Visualizer.generate_animation(field_name, Grid)
            %   Visualizer.generate_animation(field_name, Grid, output_dir)
            %   Visualizer.generate_animation(field_name, Grid, output_dir, fps)
            %
            % 输入参数:
            %   field_name - 物理量名称
            %   Grid - Grid_2D对象
            %   output_dir - 输出目录 (可选，默认为'./output')
            %   fps - 帧率 (可选，默认为10)
            if nargin < 3
                output_dir = './output';
            end
            if nargin < 4
                fps = 10;
            end

            % 检查HDF5文件
            filename = sprintf('%s/mpm_simulation.h5', output_dir);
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

            % 获取所有保存的时间步（从HDF5文件元数据读取保存间隔）
            try
                % 尝试读取保存间隔信息
                save_interval = h5read(filename, '/metadata/save_interval');
            catch
                % 如果不存在，使用默认值1000
                save_interval = 1000;
            end
            saved_steps = save_interval:save_interval:total_steps;
            if isempty(saved_steps)
                warning('HDF5文件中没有保存的时间步数据');
                return;
            end

            fprintf('正在生成动画，共 %d 帧...\n', length(saved_steps));

            % 创建GIF文件
            gif_filename = sprintf('%s/animation_%s.gif', output_dir, field_name);

            % 创建图窗
            [h_fig, h_ax] = PlotConfig.create_figure();

            for i = 1:length(saved_steps)
                data = DataManager.load_timestep_data(saved_steps(i), output_dir);
                if isempty(data)
                    continue;
                end

                % 清除当前图窗内容但不重置图窗设置
                cla(h_ax);

                % 显示网格和边界条件 - 与实时动画保持一致
                Grid.show_grid();
                Grid.show_boundary();
                hold(h_ax, 'on');

                % 使用统一配置的云图绘制方法
                full_title = sprintf('%s (Step: %d, Time: %.4fs)', ...
                    PlotConfig.get_field_title(field_name), saved_steps(i), data.time);
                h = PlotConfig.plot_contour(h_ax, data, field_name, full_title, Grid.grid_limits);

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

        %% # 计算力-位移曲线
        function [force_displacement] = calculate_force_displacement(Grid, Particle, output_dir)
            % calculate_force_displacement - 计算力-位移曲线
            %
            % 语法:
            %   force_displacement = Visualizer.calculate_force_displacement(Grid, Particle)
            %   force_displacement = Visualizer.calculate_force_displacement(Grid, Particle, output_dir)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   output_dir - 输出目录 (可选，默认为'./output')
            %
            % 输出参数:
            %   force_displacement - 力-位移数据 [时间, 位移, 反力]
            if nargin < 3
                output_dir = './output';
            end

            % 使用辅助函数获取保存的时间步
            saved_steps = DataManager.get_saved_timesteps(output_dir);
            if isempty(saved_steps)
                force_displacement = [];
                fprintf('没有找到保存的时间步数据\n');
                return;
            end

            force_displacement = zeros(length(saved_steps), 3); % [时间, 位移, 反力]

            fprintf('计算力-位移曲线，共 %d 个时间步...\n', length(saved_steps));

            % 从HDF5文件读取初始质点坐标 - 尝试多个可能的时间步
            h5_file = sprintf('%s/mpm_simulation.h5', output_dir);
            initial_coords = [];
            try
                % 尝试读取第一个保存的时间步
                first_step = saved_steps(1);
                step_group = sprintf('/timestep_%06d', first_step);
                initial_coords = h5read(h5_file, [step_group '/particles_coord'])';
                % 成功读取初始坐标
            catch ME1
                try
                    % 尝试读取时间步000001
                    initial_coords = h5read(h5_file, '/timestep_000001/particles_coord')';
                    % 从时间步000001读取初始坐标
                catch ME2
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
                        % 使用近似坐标
                        warning('无法读取初始质点坐标，使用近似坐标');
                    catch ME3
                        warning('无法读取任何初始质点坐标信息，使用零坐标');
                        particles_num = h5read(h5_file, '/metadata/particles_num');
                        initial_coords = zeros(particles_num, 2);
                        % 使用零坐标
                    end
                end
            end

            for i = 1:length(saved_steps)
                data = DataManager.load_timestep_data(saved_steps(i), output_dir);
                if isempty(data)
                    % 时间步数据为空，跳过
                    continue;
                end

                % 计算右端质点的平均位移（相对于初始位置）
                if ~isempty(initial_coords) && ~isempty(data.particles_coord) && size(initial_coords, 1) == size(data.particles_coord, 1)
                    right_threshold = max(initial_coords(:,1)) * 0.8;
                    right_particles = data.particles_coord(:,1) > right_threshold;
                    if any(right_particles)
                        % 找到对应的初始质点坐标
                        initial_right_particles = initial_coords(:,1) > right_threshold;
                        if sum(initial_right_particles) == sum(right_particles)
                            avg_displacement = mean(data.particles_coord(right_particles,2)) - ...
                                mean(initial_coords(initial_right_particles,2));
                        else
                            avg_displacement = 0;
                            % 右端质点数量不匹配
                        end
                    else
                        avg_displacement = 0;
                        % 没有右端质点
                    end
                else
                    avg_displacement = 0;
                    if isempty(initial_coords)
                        % 初始坐标为空
                    elseif isempty(data.particles_coord)
                        % 当前坐标为空
                    else
                        % 坐标大小不匹配
                    end
                end

                % 计算固定边界的反力 - 简化方法
                % 在后处理中，Grid对象没有实际的动量数据，所以使用简化方法
                reaction_force = 0;
                try
                    % 安全地访问Fixed_Vx属性
                    if ~isempty(Grid.Fixed_Vx) && size(Grid.Fixed_Vx, 1) > 0
                        fixed_nodes = Grid.Fixed_Vx(:,1);
                        % 简化方法：使用应力积分估计反力
                        % 这里可以添加更精确的反力计算方法
                    end
                catch
                    % 如果无法访问Fixed_Vx，使用默认值0
                    reaction_force = 0;
                end

                force_displacement(i, :) = [data.time, avg_displacement, reaction_force];
            end

            fprintf('力-位移曲线计算完成\n');
        end

        %% # 绘制力-位移曲线
        function plot_force_displacement(Grid, Particle, output_dir)
            % plot_force_displacement - 绘制力-位移曲线
            %
            % 语法:
            %   Visualizer.plot_force_displacement(Grid, Particle)
            %   Visualizer.plot_force_displacement(Grid, Particle, output_dir)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   output_dir - 输出目录 (可选，默认为'./output')
            if nargin < 3
                output_dir = './output';
            end

            % 如果Particle为空，创建一个空的Particle对象
            if isempty(Particle)
                Particle = Particle_2D();
            end

            force_displacement = Visualizer.calculate_force_displacement(Grid, Particle, output_dir);
            if isempty(force_displacement)
                return;
            end

            [h_fig, h_ax] = PlotConfig.create_figure();
            % 使用统一配置的绘图参数
            plot_line_width = PlotConfig.get_plot_line_width();

            plot(force_displacement(:,2), force_displacement(:,3), 'b-', ...
                'LineWidth', plot_line_width);
            PlotConfig.add_labels('Displacement (m)', 'Reaction Force (N)');
            PlotConfig.add_title('Force-Displacement Curve');
            grid on;

            % 保存图片
            saveas(gcf, sprintf('%s/force_displacement_curve.png', output_dir));
            fprintf('Force-displacement curve saved: %s/force_displacement_curve.png\n', output_dir);

            % 添加暂停确保图形显示
            pause(0.5);
        end

        %% # 更新实时动画
        function update_realtime_animation(Grid, Particle, title_text, h_fig, h_ax, particle_region)
            % update_realtime_animation - 更新实时动画显示
            %
            % 语法:
            %   Visualizer.update_realtime_animation(Grid, Particle, title_text)
            %   Visualizer.update_realtime_animation(Grid, Particle, title_text, h_fig, h_ax)
            %   Visualizer.update_realtime_animation(Grid, Particle, title_text, h_fig, h_ax, particle_region)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   title_text - 标题文本
            %   h_fig - figure句柄 (可选)
            %   h_ax - axes句柄 (可选)
            %   particle_region - 初始质点区域 [xmin, xmax, ymin, ymax] (可选，用于绘制初始构型虚线)
            %
            % 说明:
            %   更新实时动画显示，使用与初始化相同的配置
            if nargin < 4
                h_fig = gcf;
            end
            if nargin < 5
                h_ax = gca;
            end
            
            % 确保使用正确的figure和axes
            figure(h_fig);
            axes(h_ax);
            
            % 清除当前图窗内容但不重置图窗设置
            cla(h_ax);
            
            % 显示网格和边界条件
            Grid.show_grid();
            Grid.show_boundary();
            hold(h_ax, 'on');
            
            % 绘制初始构型虚线
            if nargin >= 6 && ~isempty(particle_region)
                x_min = particle_region(1);
                x_max = particle_region(2);
                y_min = particle_region(3);
                y_max = particle_region(4);
                x_rect = [x_min, x_max, x_max, x_min, x_min];
                y_rect = [y_min, y_min, y_max, y_max, y_min];
                plot(x_rect, y_rect, 'k--', 'LineWidth', PlotConfig.get_boundary_line_width(), ...
                    'Color', PlotConfig.get_boundary_color(), 'DisplayName', 'Initial Region');
            end
            
            % 获取当前应力值
            current_stress = Particle.particle_stress(:,1);
            
            
            % 重新绘制质点云图 - 使用与初始化相同的方法
            h_particles = Particle.show_value(current_stress, Grid.grid_limits);
            
            % 更新颜色映射范围以反映当前应力值
            if ~isempty(current_stress) && ~all(isnan(current_stress))
                caxis(h_ax, [min(current_stress), max(current_stress)]);
            end
            
            % 应用颜色映射
            PlotConfig.apply_colormap();
            colorbar;
            
            % 更新标题
            title(h_ax, title_text, 'FontSize', PlotConfig.Font.TitleSize);
            
            % 强制刷新显示
            drawnow;
        end
    end
end