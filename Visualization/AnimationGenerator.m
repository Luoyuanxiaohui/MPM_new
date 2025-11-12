% 动画生成管理器类
% 负责生成GIF动画等动态可视化内容
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月
% ================================================================
classdef AnimationGenerator
    %% # 动画生成管理器类 - 负责生成动态可视化内容
    
    methods
        %% # 构造函数
        function obj = AnimationGenerator()
            % AnimationGenerator - 动画生成管理器构造函数
            %
            % 语法:
            %   animation_generator = AnimationGenerator()
            %
            % 输出参数:
            %   animation_generator - AnimationGenerator对象
        end
        
        %% # 初始化
        function obj = initialize(obj, config)
            % initialize - 初始化动画生成管理器
            %
            % 语法:
            %   obj = obj.initialize(config)
            %
            % 输入参数:
            %   config - 配置结构体
            %
            % 输出参数:
            %   obj - 更新后的AnimationGenerator对象
            % 配置参数目前未使用，为未来扩展预留
        end
        
        %% # 生成动画
        function generate_animation(obj, field_name, Grid, data_dir, fps)
            % generate_animation - 生成动画
            %
            % 语法:
            %   obj.generate_animation(field_name, Grid)
            %   obj.generate_animation(field_name, Grid, data_dir)
            %   obj.generate_animation(field_name, Grid, data_dir, fps)
            %
            % 输入参数:
            %   field_name - 物理量名称
            %   Grid - Grid_2D对象
            %   data_dir - 数据目录 (包含HDF5文件的目录)
            %   fps - 帧率 (可选，默认为10)
            if nargin < 4
                data_dir = './output';
            end
            if nargin < 5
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
            
            % 获取所有保存的时间步（使用HDF5输出管理器检测保存间隔）
            hdf5_config = struct();
            hdf5_config.output_dir = data_dir;
            hdf5_manager = HDF5OutputManager(hdf5_config);
            save_interval = hdf5_manager.get_save_interval();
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
                % 创建HDF5输出管理器来加载数据
                hdf5_config = struct();
                hdf5_config.output_dir = data_dir;
                hdf5_manager = HDF5OutputManager(hdf5_config);
                data = hdf5_manager.load_timestep_data(saved_steps(i));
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
                full_title = obj.build_timestep_title(field_name, saved_steps(i), data.time);
                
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
                    value = data.particle_stress(:, 3);
                case 'stress_xy'
                    value = data.particle_stress(:, 4);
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
    end
end