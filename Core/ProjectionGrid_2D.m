% 投影网格类
% 实现投影网格的创建和管理，用于体积锁死问题的投影方案
% 基于HE(2025)论文中的投影方法
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================
classdef ProjectionGrid_2D
    %% # 投影网格类 - 投影网格管理和投影数据存储
    properties (SetAccess = public, GetAccess = public)
        % 基本几何信息
        grid_size = [];        % 投影网格尺寸 [dx, dy]
        grid_limits = [];      % 投影网格区域 [xmin, xmax, ymin, ymax]
        gridnum_x = [];        % x方向网格数量
        gridnum_y = [];        % y方向网格数量
        grid_node_num = [];    % 总网格节点数
        grid_nodes = [];       % 投影网格节点坐标
        
        % 投影物理量数据
        nodal_dilatational_strain = []; % 节点体积应变数据
    end
    
    methods
        %% # 构造函数
        function obj = ProjectionGrid_2D(background_grid, gamma_ratio)
            % ProjectionGrid_2D - 投影网格类构造函数
            %
            % 语法:
            %   projection_grid = ProjectionGrid_2D(background_grid, gamma_ratio)
            %
            % 输入参数:
            %   background_grid - 背景Grid_2D对象
            %   gamma_ratio - 投影网格间距比 (dx_projection/dx_background)
            %
            % 输出参数:
            %   projection_grid - ProjectionGrid_2D对象
            %
            % 说明:
            %   基于背景网格和间距比创建投影网格
            %   根据HE(2025)论文，投影网格通常比背景网格稀疏
            
            if nargin < 2
                gamma_ratio = 2.0;  % 默认间距比
            end
            
            % 计算投影网格尺寸
            obj.grid_size = background_grid.grid_size * gamma_ratio;
            
            % 使用相同的网格范围（整个计算域）
            obj.grid_limits = background_grid.grid_limits;
            
            % 输出调试信息
            fprintf('创建投影网格: 间距比=%.1f, 网格尺寸=[%.4f, %.4f], 范围=[%.2f, %.2f, %.2f, %.2f]\n', ...
                gamma_ratio, obj.grid_size(1), obj.grid_size(2), ...
                obj.grid_limits(1), obj.grid_limits(2), obj.grid_limits(3), obj.grid_limits(4));
            
            % 初始化投影网格
            obj = obj.initialize_grid();
        end
        
        %% # 初始化网格方法
        function obj = initialize_grid(obj)
            % initialize_grid - 初始化投影网格几何
            %
            % 语法:
            %   obj = obj.initialize_grid()
            %
            % 输出参数:
            %   obj - 更新后的ProjectionGrid_2D对象
            
            % 计算网格数量
            obj.gridnum_x = floor((obj.grid_limits(2)-obj.grid_limits(1))/obj.grid_size(1));
            obj.gridnum_y = floor((obj.grid_limits(4)-obj.grid_limits(3))/obj.grid_size(2));
            
            % 总网格节点数
            obj.grid_node_num = (obj.gridnum_x+1)*(obj.gridnum_y+1);
            
            % 生成投影网格节点坐标
            [X,Y] = meshgrid(obj.grid_limits(1):obj.grid_size(1):obj.grid_limits(1)+obj.grid_size(1)*obj.gridnum_x, ...
                obj.grid_limits(3):obj.grid_size(2):obj.grid_limits(3)+obj.grid_size(2)*obj.gridnum_y);
            obj.grid_nodes = [X(:), Y(:)];
            
            % 初始化投影数据
            obj.nodal_dilatational_strain = zeros(obj.grid_node_num, 1, 'double');
        end
        
        %% # 重置投影数据方法
        function obj = reset_projection_data(obj)
            % reset_projection_data - 重置投影数据
            %
            % 语法:
            %   obj = obj.reset_projection_data()
            %
            % 输出参数:
            %   obj - 更新后的ProjectionGrid_2D对象
            %
            % 说明:
            %   在每个时间步开始时重置投影数据
            
            obj.nodal_dilatational_strain(:) = 0;
        end
        
        %% # 质点到投影网格映射方法 (HE(2025)公式30)
        function obj = map_particles_to_grid(obj, particles, dilatational_strain, shape_function_type)
            % map_particles_to_grid - 将质点体积应变映射到投影网格
            %
            % 语法:
            %   obj = obj.map_particles_to_grid(particles, dilatational_strain)
            %   obj = obj.map_particles_to_grid(particles, dilatational_strain, shape_function_type)
            %
            % 输入参数:
            %   particles - Particle_2D对象
            %   dilatational_strain - 质点体积应变数组 [N x 1]
            %   shape_function_type - 形函数类型 (可选，默认为'bspline_linear')
            %
            % 输出参数:
            %   obj - 更新后的ProjectionGrid_2D对象
            %
            % 说明:
            %   实现HE(2025)公式30的投影算子:
            %   $\mathscr{H}\left(\Delta\boldsymbol{\varepsilon}_{\mathcal{H}I}^{\mathrm{dil}}(\boldsymbol{u})\right)=\frac{\sum_{p}\boldsymbol{N}_{I}^{\mathcal{H}}\left(\boldsymbol{x}_{p}\right)\Delta\boldsymbol{\varepsilon}_{p}^{\mathrm{dil}}(\boldsymbol{u})m_{p}}{\sum_{p}\boldsymbol{N}_{I}^{\mathcal{H}}\left(\boldsymbol{x}_{p}\right)m_{p}}$
            %   使用质量作为权重，与标准MPM映射保持一致
            
            if nargin < 4
                shape_function_type = 'bspline_linear';  % 投影网格默认使用线性形函数
            end
            
            % 重置投影数据
            obj = obj.reset_projection_data();
            
            % 创建分子和分母数组
            numerator = zeros(obj.grid_node_num, 1);
            denominator = zeros(obj.grid_node_num, 1);
            
            % 使用形函数工厂创建形函数
            shape_func = ShapeFunction_Factory.create(shape_function_type);
            
            % 计算所有质点在投影网格中的基坐标
            particles_num = particles.particles_num;
            Xp_all = (particles.particles_coord - [obj.grid_limits(1), obj.grid_limits(3)]) ./ obj.grid_size;
            
            % 确定每个质点对应的基节点
            base_all = floor(Xp_all - 0.5);
            fx_all = Xp_all - base_all;
            
            % 计算形状函数权重
            [weight_table, ~] = shape_func.compute(particles_num, fx_all, obj.grid_size);
            
            % 使用形函数权重进行映射
            for p = 1:particles_num
                % 获取质点质量
                Mp = particles.particle_mass(p);
                
                % 获取当前质点的基坐标
                base_x = base_all(p, 1);
                base_y = base_all(p, 2);
                
                % 获取当前质点的权重表
                weight_row = weight_table(p, :);
                weight_idx = 1;
                
                % 计算影响该质点的投影网格节点
                support_size = sqrt(shape_func.SUPPORT_NODES);  % 计算支持区域大小
                for i = 0:support_size-1
                    for j = 0:support_size-1
                        node_x = base_x + i;
                        node_y = base_y + j;
                        
                        % 检查节点是否在网格范围内
                        if node_x >= 0 && node_x <= obj.gridnum_x && ...
                           node_y >= 0 && node_y <= obj.gridnum_y
                            
                            % 计算节点索引
                            node_idx = node_y * (obj.gridnum_x + 1) + node_x + 1;
                            
                            % 获取形函数权重
                            weight = weight_row(weight_idx);
                            
                            % 累加分子和分母（使用质量作为权重）
                            if weight > 0
                                numerator(node_idx) = numerator(node_idx) + weight * dilatational_strain(p) * Mp;
                                denominator(node_idx) = denominator(node_idx) + weight * Mp;
                            end
                        end
                        weight_idx = weight_idx + 1;
                    end
                end
            end
            
            % 计算加权平均
            for node_idx = 1:obj.grid_node_num
                if denominator(node_idx) > 0
                    obj.nodal_dilatational_strain(node_idx) = numerator(node_idx) / denominator(node_idx);
                else
                    obj.nodal_dilatational_strain(node_idx) = 0;
                end
            end
            
        end
        
        %% # 投影网格到质点映射方法 (HE(2025)公式31)
        function projected_strain = map_grid_to_particles(obj, particles, shape_function_type)
            % map_grid_to_particles - 将投影网格数据映射回质点
            %
            % 语法:
            %   projected_strain = obj.map_grid_to_particles(particles)
            %   projected_strain = obj.map_grid_to_particles(particles, shape_function_type)
            %
            % 输入参数:
            %   particles - Particle_2D对象
            %   shape_function_type - 形函数类型 (可选，默认为'bspline_linear')
            %
            % 输出参数:
            %   projected_strain - 投影后的质点体积应变 [N x 1]
            %
            % 说明:
            %   实现HE(2025)公式31的重新插值:
            %   $\Delta\overline{\boldsymbol{\varepsilon}}_{p}^{\mathrm{dil}}(\boldsymbol{u})=\sum_{I}N_{I}^{\mathcal{H}}\left(\boldsymbol{x}_{p}\right)\mathcal{H}\left(\Delta\boldsymbol{\varepsilon}_{I}^{\mathrm{dil}}(\boldsymbol{u})\right)$
            
            if nargin < 3
                shape_function_type = 'bspline_linear';  % 投影网格默认使用线性形函数
            end
            
            projected_strain = zeros(particles.particles_num, 1);
            
            % 使用形函数工厂创建形函数
            shape_func = ShapeFunction_Factory.create(shape_function_type);
            
            % 计算所有质点在投影网格中的基坐标
            particles_num = particles.particles_num;
            Xp_all = (particles.particles_coord - [obj.grid_limits(1), obj.grid_limits(3)]) ./ obj.grid_size;
            
            % 确定每个质点对应的基节点
            base_all = floor(Xp_all - 0.5);
            fx_all = Xp_all - base_all;
            
            % 计算形状函数权重
            [weight_table, ~] = shape_func.compute(particles_num, fx_all, obj.grid_size);
            
            % 使用形函数权重进行映射
            for p = 1:particles_num
                % 获取当前质点的基坐标
                base_x = base_all(p, 1);
                base_y = base_all(p, 2);
                
                % 获取当前质点的权重表
                weight_row = weight_table(p, :);
                weight_idx = 1;
                
                % 累加投影网格节点贡献
                strain_sum = 0;
                weight_sum = 0;
                
                % 计算影响该质点的投影网格节点
                support_size = sqrt(shape_func.SUPPORT_NODES);  % 计算支持区域大小
                for i = 0:support_size-1
                    for j = 0:support_size-1
                        node_x = base_x + i;
                        node_y = base_y + j;
                        
                        % 检查节点是否在网格范围内
                        if node_x >= 0 && node_x <= obj.gridnum_x && ...
                           node_y >= 0 && node_y <= obj.gridnum_y
                            
                            % 计算节点索引
                            node_idx = node_y * (obj.gridnum_x + 1) + node_x + 1;
                            
                            % 获取形函数权重
                            weight = weight_row(weight_idx);
                            
                            % 累加贡献
                            if weight > 0
                                strain_sum = strain_sum + weight * obj.nodal_dilatational_strain(node_idx);
                                weight_sum = weight_sum + weight;
                            end
                        end
                        weight_idx = weight_idx + 1;
                    end
                end
                
                % 计算加权平均
                if weight_sum > 0
                    projected_strain(p) = strain_sum / weight_sum;
                else
                    projected_strain(p) = 0;
                end
            end
        end
        
        %% # 显示投影网格方法
        function h = show_projection_grid(obj)
            % show_projection_grid - 显示投影网格
            %
            % 语法:
            %   h = obj.show_projection_grid()
            %
            % 输出参数:
            %   h - 图形句柄数组
            %
            % 说明:
            %   使用深红色粗线显示投影网格，与背景网格区分
            %   所有网格线都禁用legend显示，避免重复条目
            
            hold on;
            
            % 输出调试信息
            fprintf('投影网格参数: 范围=[%.2f, %.2f, %.2f, %.2f], 尺寸=[%.4f, %.4f], 网格数=[%d, %d]\n', ...
                obj.grid_limits(1), obj.grid_limits(2), obj.grid_limits(3), obj.grid_limits(4), ...
                obj.grid_size(1), obj.grid_size(2), obj.gridnum_x, obj.gridnum_y);
            
            % 使用深红色细线显示投影网格
            grid_color = [0.8, 0.2, 0.2];  % 深红色
            grid_line_width = 1.5;  % 比背景网格稍粗，但不要太粗
            
            % 初始化句柄数组
            h_lines = gobjects(0);  % 使用gobjects创建空图形对象数组
            
            % 绘制所有垂直线
            xmin = obj.grid_limits(1);
            xmax = obj.grid_limits(2);
            ymin = obj.grid_limits(3);
            ymax = obj.grid_limits(4);
            
            % 计算实际的网格节点位置
            x_nodes = xmin:obj.grid_size(1):xmax;
            y_nodes = ymin:obj.grid_size(2):ymax;
            
            % 绘制垂直线
            for i = 1:length(x_nodes)
                x = x_nodes(i);
                h_line = plot([x, x], [ymin, ymax], ...
                    '-', 'Color', grid_color, 'LineWidth', grid_line_width, ...
                    'HandleVisibility', 'off');
                h_lines = [h_lines, h_line];
            end
            
            % 绘制水平线
            for j = 1:length(y_nodes)
                y = y_nodes(j);
                h_line = plot([xmin, xmax], [y, y], ...
                    '-', 'Color', grid_color, 'LineWidth', grid_line_width, ...
                    'HandleVisibility', 'off');
                h_lines = [h_lines, h_line];
            end
            
            axis equal;
            xlim(obj.grid_limits(1:2));
            ylim(obj.grid_limits(3:4));
            
            % 确保图形刷新
            drawnow;
            
            fprintf('投影网格已绘制 %d 条线\n', length(h_lines));
            
            % 不添加任何legend条目，由MPM_Simulation统一管理
            h = h_lines;
        end
    end
end