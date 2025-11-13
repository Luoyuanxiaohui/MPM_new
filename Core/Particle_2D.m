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
        particle_stress = [];      % 质点的应力 [σ_xx, σ_yy, σ_z, σ_xy] (4分量)
        particle_strain = [];      % 质点的应变 [ε_xx, ε_yy, ε_xy, ε_z] (4分量)
        particle_strain_increment = []; % 质点的应变增量 [Δε_xx, Δε_yy, Δε_xy, Δε_z] (4分量)
        particle_plastic_strain = [];  % 质点的塑性应变 [ε_p_xx, ε_p_yy, ε_p_xy, ε_p_z] (4分量)
        particle_elastic_strain = [];  % 质点的弹性应变 [ε_e_xx, ε_e_yy, ε_e_xy, ε_e_z] (4分量)
        particle_plastic_strain_increment = []; % 质点的塑性应变增量 [Δε_p_xx, Δε_p_yy, Δε_p_xy, Δε_p_z] (4分量)
        particle_elastic_strain_increment = []; % 质点的弹性应变增量 [Δε_e_xx, Δε_e_yy, Δε_e_xy, Δε_e_z] (4分量)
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
            obj.particle_stress = zeros(obj.particles_num, 4);  % 4分量应力 [σ_xx, σ_yy, σ_z, σ_xy]
            obj.particle_strain = zeros(obj.particles_num, 4);  % 4分量应变 [ε_xx, ε_yy, ε_xy, ε_z]
            obj.particle_strain_increment = zeros(obj.particles_num, 4);  % 4分量应变增量 [Δε_xx, Δε_yy, Δε_xy, Δε_z]
            obj.particle_plastic_strain = zeros(obj.particles_num, 4);  % 4分量塑性应变 [ε_p_xx, ε_p_yy, ε_p_xy, ε_p_z]
            obj.particle_elastic_strain = zeros(obj.particles_num, 4);  % 4分量弹性应变 [ε_e_xx, ε_e_yy, ε_e_xy, ε_e_z]
            obj.particle_plastic_strain_increment = zeros(obj.particles_num, 4);  % 4分量塑性应变增量 [Δε_p_xx, Δε_p_yy, Δε_p_xy, Δε_p_z]
            obj.particle_elastic_strain_increment = zeros(obj.particles_num, 4);  % 4分量弹性应变增量 [Δε_e_xx, Δε_e_yy, Δε_e_xy, Δε_e_z]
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

        %% # 生成多边形区域内的质点
        function obj = generate_particles_in_polygon(obj, polygon_points, grid_size, particles_per_cell)
            % generate_particles_in_polygon - 在多边形区域内生成质点
            %
            % 语法:
            %   obj = obj.generate_particles_in_polygon(polygon_points, grid_size, particles_per_cell)
            %
            % 输入参数:
            %   polygon_points - 多边形顶点坐标 [N x 2]
            %   grid_size - 网格尺寸 [dx, dy]
            %   particles_per_cell - 每单元质点数 (1, 4, 9, 16, 25, 36)
            %
            % 输出参数:
            %   obj - 更新后的Particle_2D对象
            %
            % 说明:
            %   在多边形区域内按照网格尺寸和每单元质点数生成质点

            % 计算多边形的边界框
            xmin = min(polygon_points(:,1));
            xmax = max(polygon_points(:,1));
            ymin = min(polygon_points(:,2));
            ymax = max(polygon_points(:,2));

            % 根据每单元质点数确定质点间距
            switch particles_per_cell
                case 1
                    dx = grid_size(1);
                    dy = grid_size(2);
                    offset_x = dx/2;
                    offset_y = dy/2;
                case 4
                    dx = grid_size(1)/2;
                    dy = grid_size(2)/2;
                    offset_x = dx/2;
                    offset_y = dy/2;
                case 9
                    dx = grid_size(1)/3;
                    dy = grid_size(2)/3;
                    offset_x = dx/2;
                    offset_y = dy/2;
                case 16
                    dx = grid_size(1)/4;
                    dy = grid_size(2)/4;
                    offset_x = dx/2;
                    offset_y = dy/2;
                case 25
                    dx = grid_size(1)/5;
                    dy = grid_size(2)/5;
                    offset_x = dx/2;
                    offset_y = dy/2;
                case 36
                    dx = grid_size(1)/6;
                    dy = grid_size(2)/6;
                    offset_x = dx/2;
                    offset_y = dy/2;
                otherwise
                    error('不支持的每单元质点数: %d', particles_per_cell);
            end

            % 生成候选质点坐标
            x_coords = xmin + offset_x:dx:xmax;
            y_coords = ymin + offset_y:dy:ymax;

            [X, Y] = meshgrid(x_coords, y_coords);
            candidate_coords = [X(:), Y(:)];

            % 使用inpolygon函数筛选在多边形内的质点
            in_polygon = inpolygon(candidate_coords(:,1), candidate_coords(:,2), ...
                polygon_points(:,1), polygon_points(:,2));

            % 保留在多边形内的质点
            obj.particles_coord = candidate_coords(in_polygon, :);
            obj.particles_num = size(obj.particles_coord, 1);

            % 初始化所有属性
            obj = obj.initialize_properties();

            % 计算并设置质点体积
            particle_volume_val = (grid_size(1)*grid_size(2)) / particles_per_cell;
            obj.particle_volume = ones(obj.particles_num, 1) * particle_volume_val;

            fprintf('   多边形质点生成完成: %d 个质点\n', obj.particles_num);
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
                particle_size, particle_color, 'filled', ...
                'DisplayName', 'Particles'); % 设置legend标签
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
                value_size, value, 'filled', ...
                'HandleVisibility', 'off'); % 禁用云图的legend显示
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
                value_size, value, 'filled', ...
                'HandleVisibility', 'off'); % 禁用云图的legend显示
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
        function obj = update_plot_data(obj, h_scatter, value, grid_limits)
            % update_plot_data - 更新绘图数据（用于实时动画优化）
            %
            % 语法:
            %   obj = obj.update_plot_data(h_scatter, value, grid_limits)
            %
            % 输入参数:
            %   h_scatter - scatter图形句柄
            %   value - 要显示的值数组
            %   grid_limits - 网格范围 [xmin, xmax, ymin, ymax]
            %
            % 输出参数:
            %   obj - 更新后的Particle_2D对象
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


        %% # 更新质点应力方法（包含塑性应变和弹性应变跟踪）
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
            %   使用本构模型计算并更新所有质点的应力，同时跟踪塑性应变和弹性应变
            for p = 1:obj.particles_num
                if ~isempty(obj.material_parameters)
                    if isa(obj.material_parameters, 'Material_Parameters')
                        % 单个材料对象
                        material = obj.material_parameters;
                    else
                        % 材料对象数组
                        material = obj.material_parameters(p);
                    end

                    % 使用本构模型计算应力、塑性应变增量、弹性应变增量
                    strain = obj.particle_strain(p, :);
                    deformation_gradient = obj.particle_F(p, :);
                    [stress, plastic_strain_increment, elastic_strain_increment] = material.compute_stress(strain, deformation_gradient);

                    % 存储应力
                    obj.particle_stress(p, :) = stress;

                    % 存储应变增量
                    obj.particle_plastic_strain_increment(p, :) = plastic_strain_increment;
                    obj.particle_elastic_strain_increment(p, :) = elastic_strain_increment;

                    % 累积塑性应变和弹性应变
                    obj.particle_plastic_strain(p, :) = obj.particle_plastic_strain(p, :) + plastic_strain_increment;
                    obj.particle_elastic_strain(p, :) = obj.particle_elastic_strain(p, :) + elastic_strain_increment;
                end
            end
        end

        %% # 批量更新质点应力方法（向量化优化版本）
        function obj = update_stress_batch(obj)
            % update_stress_batch - 批量更新所有质点的应力（向量化优化）
            %
            % 语法:
            %   obj = obj.update_stress_batch()
            %
            % 输出参数:
            %   obj - 更新后的Particle_2D对象
            %
            % 说明:
            %   使用向量化优化批量计算所有质点的应力，减少循环开销
            %   适合大规模质点系统的性能优化
            if isempty(obj.material_parameters)
                return;
            end

            % 预分配内存 - 向量化优化
            particles_num = obj.particles_num;
            stress_batch = zeros(particles_num, 4);
            plastic_strain_increment_batch = zeros(particles_num, 4);
            elastic_strain_increment_batch = zeros(particles_num, 4);

            % 批量处理所有质点 - 向量化优化
            for p = 1:particles_num
                if isa(obj.material_parameters, 'Material_Parameters')
                    % 单个材料对象
                    material = obj.material_parameters;
                else
                    % 材料对象数组
                    material = obj.material_parameters(p);
                end

                % 使用本构模型计算应力、塑性应变增量、弹性应变增量
                strain = obj.particle_strain(p, :);
                deformation_gradient = obj.particle_F(p, :);
                [stress, plastic_strain_increment, elastic_strain_increment] = material.compute_stress(strain, deformation_gradient);

                % 批量存储结果
                stress_batch(p, :) = stress;
                plastic_strain_increment_batch(p, :) = plastic_strain_increment;
                elastic_strain_increment_batch(p, :) = elastic_strain_increment;
            end

            % 批量更新应力 - 完全向量化
            obj.particle_stress = stress_batch;

            % 批量更新应变增量 - 完全向量化
            obj.particle_plastic_strain_increment = plastic_strain_increment_batch;
            obj.particle_elastic_strain_increment = elastic_strain_increment_batch;

            % 批量累积塑性应变和弹性应变 - 完全向量化
            obj.particle_plastic_strain = obj.particle_plastic_strain + plastic_strain_increment_batch;
            obj.particle_elastic_strain = obj.particle_elastic_strain + elastic_strain_increment_batch;
        end

        %% # 更新质点应力增量方法（包含塑性应变和弹性应变跟踪）
        function obj = update_stress_increment(obj, strain_increment)
            % update_stress_increment - 使用应变增量更新所有质点的应力
            %
            % 语法:
            %   obj = obj.update_stress_increment(strain_increment)
            %
            % 输入参数:
            %   strain_increment - 应变增量数组 [N x 4] (4分量: [Δε_xx, Δε_yy, Δε_xy, Δε_z])
            %
            % 输出参数:
            %   obj - 更新后的Particle_2D对象
            %
            % 说明:
            %   使用应力增量更新所有质点的应力，同时跟踪塑性应变和弹性应变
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

                    % 计算塑性应变增量和弹性应变增量（近似方法）
                    % 注意：这里使用近似方法，因为compute_stress_increment不返回应变增量
                    % 在实际应用中，可能需要修改compute_stress_increment接口
                    plastic_strain_increment = zeros(1, 4);  % 占位符，4分量格式
                    elastic_strain_increment = strain_increment(p, :) - plastic_strain_increment;

                    % 存储应变增量
                    obj.particle_plastic_strain_increment(p, :) = plastic_strain_increment;
                    obj.particle_elastic_strain_increment(p, :) = elastic_strain_increment;

                    % 累积塑性应变和弹性应变
                    obj.particle_plastic_strain(p, :) = obj.particle_plastic_strain(p, :) + plastic_strain_increment;
                    obj.particle_elastic_strain(p, :) = obj.particle_elastic_strain(p, :) + elastic_strain_increment;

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

        %% # 直接更新质点应力方法（避免重复计算）
        function obj = update_stress_direct(obj, strain_increment)
            % update_stress_direct - 直接更新所有质点的应力
            %
            % 语法:
            %   obj = obj.update_stress_direct(strain_increment)
            %
            % 输入参数:
            %   strain_increment - 应变增量数组 [N x 4] (4分量: [Δε_xx, Δε_yy, Δε_xy, Δε_z])
            %
            % 输出参数:
            %   obj - 更新后的Particle_2D对象
            %
            % 说明:
            %   使用本构模型直接计算完整应力状态，避免重复计算
            %   与参考MPM项目和FEM参考代码的架构一致
            for p = 1:obj.particles_num
                if ~isempty(obj.material_parameters)
                    if isa(obj.material_parameters, 'Material_Parameters')
                        % 单个材料对象
                        material = obj.material_parameters;
                    else
                        % 材料对象数组
                        material = obj.material_parameters(p);
                    end

                    % 计算当前应变（累积应变增量）- 使用4分量格式
                    current_strain = obj.particle_strain(p, :) + strain_increment(p, :);
                    deformation_gradient = obj.particle_F(p, :);

                    % 使用本构模型计算完整应力状态
                    constitutive_params = material.get_constitutive_parameters();
                    [stress, plastic_strain_increment, elastic_strain_increment] = material.constitutive_model.compute_stress(...
                        current_strain, deformation_gradient, constitutive_params);

                    % 直接存储完整应力（避免重复计算）
                    obj.particle_stress(p, :) = stress;

                    % 存储应变增量
                    obj.particle_plastic_strain_increment(p, :) = plastic_strain_increment;
                    obj.particle_elastic_strain_increment(p, :) = elastic_strain_increment;

                    % 累积塑性应变和弹性应变
                    obj.particle_plastic_strain(p, :) = obj.particle_plastic_strain(p, :) + plastic_strain_increment;
                    obj.particle_elastic_strain(p, :) = obj.particle_elastic_strain(p, :) + elastic_strain_increment;

                    % 更新体积和密度 - 根据体积应变变化
                    volume_strain_increment = strain_increment(p, 1) + strain_increment(p, 2);
                    volume_change_factor = 1 + volume_strain_increment;

                    % 更新体积
                    obj.particle_volume(p) = obj.particle_volume(p) * volume_change_factor;

                    % 更新密度 (质量守恒: ρ = m/V)
                    obj.particle_density(p) = obj.particle_mass(p) / obj.particle_volume(p);
                end
            end
        end

        %% # 批量直接更新质点应力方法（向量化优化版本）
        function obj = update_stress_direct_batch(obj, strain_increment)
            % update_stress_direct_batch - 批量直接更新所有质点的应力（向量化优化）
            %
            % 语法:
            %   obj = obj.update_stress_direct_batch(strain_increment)
            %
            % 输入参数:
            %   strain_increment - 应变增量数组 [N x 4] (4分量: [Δε_xx, Δε_yy, Δε_xy, Δε_z])
            %
            % 输出参数:
            %   obj - 更新后的Particle_2D对象
            %
            % 说明:
            %   使用向量化优化批量计算所有质点的应力，减少循环开销
            %   适合大规模质点系统的性能优化
            if isempty(obj.material_parameters)
                return;
            end

            % 预分配内存 - 向量化优化
            particles_num = obj.particles_num;
            stress_batch = zeros(particles_num, 4);
            plastic_strain_increment_batch = zeros(particles_num, 4);
            elastic_strain_increment_batch = zeros(particles_num, 4);
            volume_change_factors = ones(particles_num, 1);

            % 批量处理所有质点 - 向量化优化
            for p = 1:particles_num
                if isa(obj.material_parameters, 'Material_Parameters')
                    % 单个材料对象
                    material = obj.material_parameters;
                else
                    % 材料对象数组
                    material = obj.material_parameters(p);
                end

                % 计算当前应变（累积应变增量）- 使用4分量格式
                current_strain = obj.particle_strain(p, :) + strain_increment(p, :);
                deformation_gradient = obj.particle_F(p, :);

                % 使用本构模型计算完整应力状态
                constitutive_params = material.get_constitutive_parameters();
                [stress, plastic_strain_increment, elastic_strain_increment] = material.constitutive_model.compute_stress(...
                    current_strain, deformation_gradient, constitutive_params);

                % 批量存储结果
                stress_batch(p, :) = stress;
                plastic_strain_increment_batch(p, :) = plastic_strain_increment;
                elastic_strain_increment_batch(p, :) = elastic_strain_increment;

                % 计算体积变化因子
                volume_strain_increment = strain_increment(p, 1) + strain_increment(p, 2);
                volume_change_factors(p) = 1 + volume_strain_increment;
            end

            % 批量更新应力 - 完全向量化
            obj.particle_stress = stress_batch;

            % 批量更新应变增量 - 完全向量化
            obj.particle_plastic_strain_increment = plastic_strain_increment_batch;
            obj.particle_elastic_strain_increment = elastic_strain_increment_batch;

            % 批量累积塑性应变和弹性应变 - 完全向量化
            obj.particle_plastic_strain = obj.particle_plastic_strain + plastic_strain_increment_batch;
            obj.particle_elastic_strain = obj.particle_elastic_strain + elastic_strain_increment_batch;

            % 批量更新体积和密度 - 完全向量化
            obj.particle_volume = obj.particle_volume .* volume_change_factors;
            obj.particle_density = obj.particle_mass ./ obj.particle_volume;
        end

        %% # 批量更新质点应力增量方法（向量化优化版本）
        function obj = update_stress_increment_batch(obj, strain_increment)
            % update_stress_increment_batch - 批量更新所有质点的应力增量（向量化优化）
            %
            % 语法:
            %   obj = obj.update_stress_increment_batch(strain_increment)
            %
            % 输入参数:
            %   strain_increment - 应变增量数组 [N x 4] (4分量: [Δε_xx, Δε_yy, Δε_xy, Δε_z])
            %
            % 输出参数:
            %   obj - 更新后的Particle_2D对象
            %
            % 说明:
            %   使用向量化优化批量计算所有质点的应力增量，减少循环开销
            %   适合大规模质点系统的性能优化
            if isempty(obj.material_parameters)
                return;
            end

            % 预分配内存 - 向量化优化
            particles_num = obj.particles_num;
            stress_increment_batch = zeros(particles_num, 4);
            volume_change_factors = ones(particles_num, 1);

            % 批量处理所有质点 - 向量化优化
            for p = 1:particles_num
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

                % 批量存储应力增量
                stress_increment_batch(p, :) = stress_increment;

                % 计算体积变化因子
                volume_strain_increment = strain_increment(p, 1) + strain_increment(p, 2);
                volume_change_factors(p) = 1 + volume_strain_increment;
            end

            % 批量更新应力: σ_p^{t+Δt} = σ_p^t + Δσ_p - 完全向量化
            obj.particle_stress = obj.particle_stress + stress_increment_batch;

            % 计算塑性应变增量和弹性应变增量（近似方法）
            % 注意：这里使用近似方法，因为compute_stress_increment不返回应变增量
            plastic_strain_increment_batch = zeros(particles_num, 4);  % 占位符，4分量格式
            elastic_strain_increment_batch = strain_increment - plastic_strain_increment_batch;

            % 批量更新应变增量 - 完全向量化
            obj.particle_plastic_strain_increment = plastic_strain_increment_batch;
            obj.particle_elastic_strain_increment = elastic_strain_increment_batch;

            % 批量累积塑性应变和弹性应变 - 完全向量化
            obj.particle_plastic_strain = obj.particle_plastic_strain + plastic_strain_increment_batch;
            obj.particle_elastic_strain = obj.particle_elastic_strain + elastic_strain_increment_batch;

            % 批量更新体积和密度 - 完全向量化
            obj.particle_volume = obj.particle_volume .* volume_change_factors;
            obj.particle_density = obj.particle_mass ./ obj.particle_volume;
        end

        %% # JSON输出方法
        function print_json(obj, json_path, json_name)
            % print_json - 输出质点数据到JSON文件
            %
            % 语法:
            %   obj.print_json()
            %   obj.print_json(json_path)
            %   obj.print_json(json_path, json_name)
            %
            % 输入参数:
            %   json_path - JSON文件路径 (可选，默认为当前目录)
            %   json_name - JSON文件名 (可选，默认为'Mp_2D.json')
            %
            % 说明:
            %   将质点的基本参数输出到JSON文件，用于数据交换和后处理
            if nargin < 2
                json_path = '.\';
            end
            if nargin < 3
                json_name = 'Mp_2D.json';
            end

            % 确保路径以分隔符结尾
            if ~isempty(json_path) && json_path(end) ~= filesep
                json_path = [json_path, filesep];
            end

            json_file = fullfile(json_path, json_name);

            % 创建JSON数据结构
            data = struct();
            data.Num_Mp = obj.particles_num;
            data.Points = obj.particles_coord;
            data.Material = zeros(obj.particles_num, 7);  % 材料信息（参考代码格式）
            data.Ve = obj.particle_velocity;              % 初始速度
            data.Stress = obj.particle_stress;            % 初始应力
            data.Mp_Fxy = zeros(obj.particles_num, 2);    % 边界力（参考代码格式）
            data.Mass = obj.particle_mass;
            data.Marker = zeros(obj.particles_num, 1);    % 标记（参考代码格式）
            data.is_Anti_Locking = zeros(obj.particles_num, 1);  % 反锁定（参考代码格式）
            data.Tie_Info = zeros(3, 5) - 1;              % 绑定信息（参考代码格式）
            data.Bond_Pena = 10;                          % 粘结惩罚（参考代码格式）
            data.Fixed_Vx = zeros(2, 3) - 1;              % 固定边界（参考代码格式）
            data.Fixed_Vy = zeros(2, 3) - 1;              % 固定边界（参考代码格式）

            % 将数据编码为JSON字符串
            json_str = jsonencode(data);

            % 写入文件
            fid = fopen(json_file, 'w+');
            if fid == -1
                error('无法创建JSON文件: %s', json_file);
            end
            fwrite(fid, json_str, 'char');
            fclose(fid);

            fprintf('质点数据已输出到: %s\n', json_file);
        end

    end

end



