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
        particle_velocity = [];    % 质点的速度
        particle_acceleration = [];% 质点的加速度
        particle_F = [];           % 变形梯度 [F11, F12, F21, F22]
        particle_J = [];           % 雅可比行列式

        % APIC仿射矩阵
        particle_Bmatrix = [];       % APIC仿射矩阵 [B11, B12, B21, B22]


        % 材料参数
        material_parameters = [];  % Material_Parameters对象数组
    end

    methods
        %% # 构造函数
        function obj = Particle_2D(particle_coords, material_parameters)
            % 独立构造函数 - 基于质点坐标和材料参数
            % 输入:
            %   particle_coords: [N x 2] 质点坐标数组
            %   material_parameters: Material_Parameters对象或数组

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
            obj.particle_velocity = zeros(obj.particles_num, 2);
            obj.particle_acceleration = zeros(obj.particles_num, 2);
            obj.particle_F = zeros(obj.particles_num, 4);
            obj.particle_J = ones(obj.particles_num, 1);
            obj.material_parameters = [];

            % 初始化APIC仿射矩阵为零矩阵
            obj.particle_Bmatrix = zeros(obj.particles_num, 4);

            % 初始化变形梯度为单位矩阵
            for i = 1:obj.particles_num
                obj.particle_F(i, :) = [1, 0, 0, 1];
            end
        end

        %% # 生成质点方法
        function obj = generate_particles_in_region(obj, region, grid_size, particles_per_cell)
            % 在指定区域内生成质点
            % 输入:
            %   region: [xmin, xmax, ymin, ymax] 质点区域
            %   grid_size: [dx, dy] 网格尺寸
            %   particles_per_cell: 每单元质点数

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
            % 设置材料参数
            % 输入:
            %   material_parameters: Material_Parameters对象或数组

            obj.material_parameters = material_parameters;

            % 计算质点质量（基于已计算的体积和密度）- 遵循师兄的做法
            if obj.particles_num > 0 && ~isempty(obj.particle_volume) && ~isempty(obj.material_parameters)
                if isa(obj.material_parameters, 'Material_Parameters')
                    % 单个材料对象
                    rho = obj.material_parameters.rho;
                    obj.particle_mass = obj.particle_volume .* rho;
                    obj.particle_density = ones(obj.particles_num, 1) .* rho;
                else
                    % 材料对象数组
                    for i = 1:obj.particles_num
                        rho = obj.material_parameters(i).rho;
                        obj.particle_mass(i) = obj.particle_volume(i) .* rho;
                        obj.particle_density(i) = rho;
                    end
                end
            end
        end


        %% # 可视化方法
        %% ## 显示质点方法
        function h = show_particles(obj, grid_limits)
            % 显示质点 - 与MPM_2D保持一致，使用统一配置
            % 输入: grid_limits - 网格范围 [xmin, xmax, ymin, ymax]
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
            % 显示质点云图 - 与MPM_2D保持一致，使用统一配置
            % 输入: grid_limits - 网格范围 [xmin, xmax, ymin, ymax]
            hold on;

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
            PlotConfig.apply_colormap();
            colorbar;
            box on;
        end

        %% ## 显示质点值方法（使用Grid坐标轴范围）
        function h = show_value_with_grid(obj, value, grid_limits)
            % 显示质点云图，使用Grid对象的坐标轴范围 - 与MPM_2D保持一致，使用统一配置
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
            PlotConfig.apply_colormap();
            colorbar;
            box on;
        end


        %% # 更新质点应力方法
        function obj = update_stress(obj)
            % 更新所有质点的应力 - 使用本构模型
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



    end

end



