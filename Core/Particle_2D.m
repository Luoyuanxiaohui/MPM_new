% 二维质点类
% 实现二维质点物理量管理和更新
% 基于MPM方法的质点物理量管理
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================
classdef Particle_2D
    %% # 二维质点类 - 质点物理量管理
    properties (SetAccess = public, GetAccess = public)
        % 基本几何信息
        particles_num = [];        % 质点的数量
        particles_coord = [];      % 质点坐标

        % 质点物理量
        particle_mass = [];        % 质点的质量
        particle_volume = [];      % 质点的体积
        particle_density = [];     % 质点的密度
        particle_stress = [];      % 质点的应力 [σ_xx, σ_yy, σ_xy]
        particle_strain = [];      % 质点的应变 [ε_xx, ε_yy, ε_xy]
        particle_strain_increment = []; % 质点的应变增量 [Δε_xx, Δε_yy, Δε_xy]
        particle_velocity = [];    % 质点的速度
        particle_acceleration = [];% 质点的加速度
        particle_F = [];           % 变形梯度 [F11, F12, F21, F22]
        particle_J = [];           % 雅可比行列式

        % APIC仿射矩阵
        particle_Bmatrix = [];       % APIC仿射矩阵 [B11, B12, B21, B22]
        particle_Dmatrix = [];       % APIC惯性矩阵 [D11, D12, D21, D22]
        particle_Cmatrix = [];       % APIC仿射系数矩阵 [C11, C12, C21, C22]
        particle_APIC_velocity = []; % APIC仿射速度场 [vx_APIC, vy_APIC]



        % 材料参数
        material_parameters = [];  % Material_Parameters对象数组
    end

    methods
        %% # 构造函数
        function obj = Particle_2D(particle_coords, material_parameters)
            % Particle_2D - 二维质点类构造函数
            %
            % 语法:
            %   particle = Particle_2D()
            %   particle = Particle_2D(particle_coords)
            %   particle = Particle_2D(particle_coords, material_parameters)
            %
            % 输入参数:
            %   particle_coords - 质点坐标数组 [N x 2] (可选)
            %   material_parameters - Material_Parameters对象或数组 (可选)
            %
            % 输出参数:
            %   particle - Particle_2D对象
            %
            % 说明:
            %   创建二维质点对象，初始化质点物理量

            if nargin == 0
                % 默认创建空质点集
                return
            end

            % 设置基本属性
            obj.particles_num = size(particle_coords, 1);
            obj.particles_coord = particle_coords;

            % 先初始化所有属性
            obj = obj.initialize_properties();

            % 然后设置材料参数
            if nargin >= 2
                obj.material_parameters = material_parameters;
            end
        end

        %% # 初始化物理量方法
        function obj = initialize_properties(obj)
            % 检查质点数量
            if obj.particles_num <= 0
                error('质点数量必须为正数');
            end

            % 初始化所有物理量为零数组
            obj.particle_mass = zeros(obj.particles_num, 1);
            obj.particle_volume = zeros(obj.particles_num, 1);
            obj.particle_density = zeros(obj.particles_num, 1);
            obj.particle_stress = zeros(obj.particles_num, 3);
            obj.particle_strain = zeros(obj.particles_num, 3);
            obj.particle_strain_increment = zeros(obj.particles_num, 3);
            obj.particle_velocity = zeros(obj.particles_num, 2);
            obj.particle_acceleration = zeros(obj.particles_num, 2);
            obj.particle_F = zeros(obj.particles_num, 4);
            obj.particle_J = ones(obj.particles_num, 1);
            obj.material_parameters = [];

            % 初始化APIC仿射矩阵为零矩阵
            obj.particle_Bmatrix = zeros(obj.particles_num, 4);
            obj.particle_Dmatrix = zeros(obj.particles_num, 4);
            obj.particle_Cmatrix = zeros(obj.particles_num, 4);
            obj.particle_APIC_velocity = zeros(obj.particles_num, 2);


            % 初始化变形梯度为单位矩阵 - 向量化操作
            obj.particle_F = repmat([1, 0, 0, 1], obj.particles_num, 1);
        end

        %% # 生成质点方法
        function obj = generate_particles_in_region(obj, region, grid_size, particles_per_cell)
            % generate_particles_in_region - 在指定区域内生成质点
            %
            % 语法:
            %   obj = obj.generate_particles_in_region(region, grid_size, particles_per_cell)
            %
            % 输入参数:
            %   region - 质点区域 [xmin, xmax, ymin, ymax]
            %   grid_size - 网格尺寸 [dx, dy]
            %   particles_per_cell - 每单元质点数 (1或4)
            %
            % 输出参数:
            %   obj - 更新后的Particle_2D对象
            %
            % 说明:
            %   在指定区域内按照网格尺寸和每单元质点数生成质点

            switch particles_per_cell
                case 1
                    dx = grid_size(1);
                    dy = grid_size(2);
                    % 计算x和y方向的质点数量
                    particlenum_x = floor((region(2)-region(1))/grid_size(1));
                    particlenum_y = floor((region(4)-region(3))/grid_size(2));
                case 4
                    dx = grid_size(1)/2;
                    dy = grid_size(2)/2;
                    % 计算x和y方向的质点数量
                    particlenum_x = 2 * floor((region(2)-region(1))/grid_size(1));
                    particlenum_y = 2 * floor((region(4)-region(3))/grid_size(2));
                otherwise
                    error('不支持的每单元质点数: %d', particles_per_cell);
            end

            % 生成质点坐标
            [X,Y] = meshgrid(region(1)+dx/2:dx:region(1)+dx*particlenum_x, ...
                region(3)+dy/2:dy:region(3)+dy*particlenum_y);
            obj.particles_num = particlenum_x * particlenum_y;
            obj.particles_coord = [X(:), Y(:)];

            % 初始化所有属性
            obj = obj.initialize_properties();

            % 计算并设置质点体积
            particle_volume_val = (grid_size(1)*grid_size(2)) / particles_per_cell;
            obj.particle_volume = ones(obj.particles_num, 1) * particle_volume_val;
        end

        %% # 设置材料参数方法
        function obj = set_material_parameters(obj, material_parameters)
            % set_material_parameters - 设置材料参数
            %
            % 语法:
            %   obj = obj.set_material_parameters(material_parameters)
            %
            % 输入参数:
            %   material_parameters - Material_Parameters对象或数组
            %
            % 输出参数:
            %   obj - 更新后的Particle_2D对象
            %
            % 说明:
            %   设置质点材料参数，并计算质点质量和密度

            obj.material_parameters = material_parameters;

            % 计算质点质量（基于已计算的体积和密度）- 遵循师兄的做法
            if obj.particles_num > 0 && ~isempty(obj.particle_volume) && ~isempty(obj.material_parameters)
                if isa(obj.material_parameters, 'Material_Parameters')
                    % 单个材料对象
                    rho = obj.material_parameters.rho;
                    obj.particle_mass = obj.particle_volume .* rho;
                    obj.particle_density = ones(obj.particles_num, 1) .* rho;
                else
                    % 材料对象数组 - 向量化处理
                    rho_array = zeros(obj.particles_num, 1);
                    for i = 1:obj.particles_num
                        rho_array(i) = obj.material_parameters(i).rho;
                    end
                    obj.particle_mass = obj.particle_volume .* rho_array;
                    obj.particle_density = rho_array;
                end
            end
        end


        %% # 可视化方法
        %% ## 显示质点方法
        function h = show_particles(obj, grid_limits)
            % show_particles - 显示质点
            %
            % 语法:
            %   h = obj.show_particles()
            %   h = obj.show_particles(grid_limits)
            %
            % 输入参数:
            %   grid_limits - 网格范围 [xmin, xmax, ymin, ymax] (可选)
            %
            % 输出参数:
            %   h - 图形句柄
            %
            % 说明:
            %   使用统一配置显示质点位置
            hold on;

            % 使用统一配置的质点参数
            particle_color = PlotConfig.get_particle_color();
            particle_edge_color = PlotConfig.get_particle_edge_color();
            particle_size = PlotConfig.get_particle_size();

            h = scatter(obj.particles_coord(:,1), obj.particles_coord(:,2), ...
                particle_size, particle_color, 'filled');
            axis equal;
            % 使用Grid对象的固定坐标轴范围
            if nargin >= 2
                xlim(grid_limits(1:2));
                ylim(grid_limits(3:4));
            else
                % 如果没有提供grid_limits，使用动态范围
                xlim([min(obj.particles_coord(:,1))-1, max(obj.particles_coord(:,1))+1]);
                ylim([min(obj.particles_coord(:,2))-1, max(obj.particles_coord(:,2))+1]);
            end
            h.MarkerEdgeColor = particle_edge_color;
        end

        %% ## 显示质点值方法
        function h = show_value(obj, value, grid_limits)
            % show_value - 显示质点云图
            %
            % 语法:
            %   h = obj.show_value(value)
            %   h = obj.show_value(value, grid_limits)
            %
            % 输入参数:
            %   value - 要显示的值数组
            %   grid_limits - 网格范围 [xmin, xmax, ymin, ymax] (可选)
            %
            % 输出参数:
            %   h - 图形句柄
            %
            % 说明:
            %   使用统一配置显示质点云图，支持颜色映射
            hold on;

            % 验证value参数格式
            if isempty(value)
                value = zeros(obj.particles_num, 1);
            elseif length(value) ~= obj.particles_num
                warning('value数组长度(%d)与质点数量(%d)不匹配，使用零值', length(value), obj.particles_num);
                value = zeros(obj.particles_num, 1);
            elseif size(value, 2) > 1
                % 如果是多列数组，使用第一列
                value = value(:, 1);
            end

            % 使用统一配置的云图参数
            value_size = PlotConfig.get_value_size();
            value_edge_color = PlotConfig.get_value_edge_color();
            value_edge_alpha = PlotConfig.get_value_edge_alpha();

            h = scatter(obj.particles_coord(:,1), obj.particles_coord(:,2), ...
                value_size, value, 'filled');
            h.MarkerEdgeColor = value_edge_color;
            h.MarkerEdgeAlpha = value_edge_alpha;

            % 坐标轴设置
            axis equal;
            % 使用Grid对象的固定坐标轴范围
            if nargin >= 3
                xlim(grid_limits(1:2));
                ylim(grid_limits(3:4));
            else
                % 如果没有提供grid_limits，使用动态范围
                xlim([min(obj.particles_coord(:,1))-1, max(obj.particles_coord(:,1))+1]);
                ylim([min(obj.particles_coord(:,2))-1, max(obj.particles_coord(:,2))+1]);
            end

            % 颜色映射 - 使用统一配置
            PlotConfig.apply_colormap(gca);
            colorbar;
            box on;
        end

        %% ## 显示质点值方法（使用Grid坐标轴范围）
        function h = show_value_with_grid(obj, value, grid_limits)
            % show_value_with_grid - 显示质点云图（使用Grid坐标轴范围）
            %
            % 语法:
            %   h = obj.show_value_with_grid(value, grid_limits)
            %
            % 输入参数:
            %   value - 要显示的值数组
            %   grid_limits - 网格范围 [xmin, xmax, ymin, ymax]
            %
            % 输出参数:
            %   h - 图形句柄
            %
            % 说明:
            %   使用Grid对象的固定坐标轴范围显示质点云图
            hold on;

            % 使用统一配置的云图参数
            value_size = PlotConfig.get_value_size();
            value_edge_color = PlotConfig.get_value_edge_color();
            value_edge_alpha = PlotConfig.get_value_edge_alpha();

            h = scatter(obj.particles_coord(:,1), obj.particles_coord(:,2), ...
                value_size, value, 'filled');
            h.MarkerEdgeColor = value_edge_color;
            h.MarkerEdgeAlpha = value_edge_alpha;

            % 坐标轴设置 - 使用Grid对象的固定范围
            axis equal;
            xlim(grid_limits(1:2));
            ylim(grid_limits(3:4));

            % 颜色映射 - 使用统一配置
            PlotConfig.apply_colormap(gca);
            colorbar;
            box on;
        end

        %% ## 更新绘图数据方法（用于实时动画优化）
        function update_plot_data(obj, h_scatter, value, grid_limits)
            % update_plot_data - 更新绘图数据（用于实时动画优化）
            %
            % 语法:
            %   obj.update_plot_data(h_scatter, value, grid_limits)
            %
            % 输入参数:
            %   h_scatter - scatter图形句柄
            %   value - 要显示的值数组
            %   grid_limits - 网格范围 [xmin, xmax, ymin, ymax]
            %
            % 说明:
            %   性能优化：更新现有scatter对象的数据，而不是重新创建
            %   这比重新绘制整个图形要快得多
            
            % 更新质点坐标
            set(h_scatter, 'XData', obj.particles_coord(:,1), ...
                          'YData', obj.particles_coord(:,2), ...
                          'CData', value);
            
            % 更新坐标轴范围
            xlim(grid_limits(1:2));
            ylim(grid_limits(3:4));
        end


        %% # 更新质点应力方法
        function obj = update_stress(obj)
            % update_stress - 更新所有质点的应力
            %
            % 语法:
            %   obj = obj.update_stress()
            %
            % 输出参数:
            %   obj - 更新后的Particle_2D对象
            %
            % 说明:
            %   使用本构模型计算并更新所有质点的应力
            for p = 1:obj.particles_num
                if ~isempty(obj.material_parameters)
                    if isa(obj.material_parameters, 'Material_Parameters')
                        % 单个材料对象
                        material = obj.material_parameters;
                    else
                        % 材料对象数组
                        material = obj.material_parameters(p);
                    end

                    % 使用本构模型计算应力
                    strain = obj.particle_strain(p, :);
                    deformation_gradient = obj.particle_F(p, :);
                    stress = material.compute_stress(strain, deformation_gradient);

                    % 存储应力
                    obj.particle_stress(p, :) = stress;
                end
            end
        end

        %% # 更新质点应力增量方法
        function obj = update_stress_increment(obj, strain_increment)
            % update_stress_increment - 使用应变增量更新所有质点的应力
            %
            % 语法:
            %   obj = obj.update_stress_increment(strain_increment)
            %
            % 输入参数:
            %   strain_increment - 应变增量数组 [N x 3]
            %
            % 输出参数:
            %   obj - 更新后的Particle_2D对象
            %
            % 说明:
            %   使用应力增量更新所有质点的应力，符合参考代码的应力更新方式
            for p = 1:obj.particles_num
                if ~isempty(obj.material_parameters)
                    if isa(obj.material_parameters, 'Material_Parameters')
                        % 单个材料对象
                        material = obj.material_parameters;
                    else
                        % 材料对象数组
                        material = obj.material_parameters(p);
                    end

                    % 使用应力增量更新应力
                    current_stress = obj.particle_stress(p, :);
                    material_params = material.get_constitutive_parameters();

                    % 计算应力增量
                    stress_increment = material.constitutive_model.compute_stress_increment(...
                        strain_increment(p, :), current_stress, material_params);

                    % 更新应力: σ_p^{t+Δt} = σ_p^t + Δσ_p
                    obj.particle_stress(p, :) = current_stress + stress_increment;

                    % 更新体积和密度 - 根据体积应变变化
                    % 参考代码公式: ρ^{t+Δt} = ρ^t / (1 + Δε_xx + Δε_yy)
                    % 体积变化: V^{t+Δt} = V^t × (1 + Δε_xx + Δε_yy)
                    volume_strain_increment = strain_increment(p, 1) + strain_increment(p, 2);
                    volume_change_factor = 1 + volume_strain_increment;

                    % 更新体积
                    obj.particle_volume(p) = obj.particle_volume(p) * volume_change_factor;

                    % 更新密度 (质量守恒: ρ = m/V)
                    obj.particle_density(p) = obj.particle_mass(p) / obj.particle_volume(p);
                end
            end
        end



    end

end



