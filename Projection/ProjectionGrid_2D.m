% 投影网格类
% 实现投影网格的创建和管理，用于体积锁死问题的投影方案
% 基于HE(2025)论文中的投影方法
% 继承自Grid_2D类，复用网格基本功能
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================
classdef ProjectionGrid_2D < Grid_2D
    %% # 投影网格类 - 投影网格管理和投影数据存储
    properties (SetAccess = public, GetAccess = public)
        % 投影物理量数据
        nodal_dilatational_strain = []; % 节点体积应变数据
        
        % 形函数优化缓存
        cached_weight_table = [];       % 预计算的形函数权重表
        cached_base_all = [];           % 预计算的基节点索引
        cached_fx_all = [];             % 预计算的相对坐标
        shape_function_type = 'bspline_linear'; % 默认形函数类型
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
            projection_grid_size = background_grid.grid_size * gamma_ratio;
            
            % 使用相同的网格范围（整个计算域）
            grid_limits = background_grid.grid_limits;
            
            % 计算网格数量
            gridnum_x = floor((grid_limits(2)-grid_limits(1))/projection_grid_size(1));
            gridnum_y = floor((grid_limits(4)-grid_limits(3))/projection_grid_size(2));
            
            % 调用父类构造函数
            obj = obj@Grid_2D(grid_limits, projection_grid_size, gridnum_x, gridnum_y);
            
            % 输出调试信息
            fprintf('创建投影网格: 间距比=%.1f, 网格尺寸=[%.4f, %.4f], 范围=[%.2f, %.2f, %.2f, %.2f]\n', ...
                gamma_ratio, obj.grid_size(1), obj.grid_size(2), ...
                obj.grid_limits(1), obj.grid_limits(2), obj.grid_limits(3), obj.grid_limits(4));
            
            % 初始化投影数据
            obj.nodal_dilatational_strain = zeros(obj.grid_node_num, 1, 'double');
            
            % 初始化形函数缓存
            obj.cached_weight_table = [];
            obj.cached_base_all = [];
            obj.cached_fx_all = [];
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
        
        %% # 计算形函数方法（每步更新）
        function obj = compute_shape_functions(obj, particles, shape_function_type)
            % compute_shape_functions - 计算形函数权重表（每步更新）
            %
            % 语法:
            %   obj = obj.compute_shape_functions(particles, shape_function_type)
            %
            % 输入参数:
            %   particles - Particle_2D对象
            %   shape_function_type - 形函数类型
            %
            % 输出参数:
            %   obj - 更新后的ProjectionGrid_2D对象
            %
            % 说明:
            %   每个时间步重新计算形函数权重表，确保粒子位置变化时形函数正确
            %   投影网格使用自身的网格尺寸计算形函数
            
            if nargin < 3
                shape_function_type = obj.shape_function_type;
            end
            
            % 使用形函数工厂创建形函数
            shape_func = ShapeFunction_Factory.create(shape_function_type);
            
            % 计算所有质点在投影网格中的基坐标
            % 关键：使用投影网格自身的尺寸，不是背景网格尺寸
            particles_num = particles.particles_num;
            Xp_all = (particles.particles_coord - [obj.grid_limits(1), obj.grid_limits(3)]) ./ obj.grid_size;
            
            % 确定每个质点对应的基节点
            obj.cached_base_all = floor(Xp_all - 0.5);
            obj.cached_fx_all = Xp_all - obj.cached_base_all;
            
            % 计算形状函数权重 - 使用投影网格尺寸
            [obj.cached_weight_table, ~] = shape_func.compute(particles_num, obj.cached_fx_all, obj.grid_size);
            
            % 存储形函数类型
            obj.shape_function_type = shape_function_type;
        end
        
        %% # 质点到投影网格映射方法 (HE(2025)公式30) - 向量化版本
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
            %   注意：形函数预计算应在初始化阶段完成，此处假设已预计算
            
            if nargin < 4
                shape_function_type = 'bspline_linear';  % 投影网格默认使用线性形函数
            end
            
            % 重置投影数据
            obj = obj.reset_projection_data();
            
            % 验证形函数已计算（每个时间步都会重新计算）
            if isempty(obj.cached_weight_table)
                error('投影网格形函数未计算，请在每个时间步调用compute_shape_functions方法');
            end
            
            % 验证形函数类型一致性
            if ~strcmp(obj.shape_function_type, shape_function_type)
                warning('投影网格形函数类型不匹配: 缓存类型=%s, 请求类型=%s', ...
                    obj.shape_function_type, shape_function_type);
            end
            
            particles_num = particles.particles_num;
            
            % 创建分子和分母数组
            numerator = zeros(obj.grid_node_num, 1);
            denominator = zeros(obj.grid_node_num, 1);
            
            % 使用预计算的形函数权重进行向量化映射
            for p = 1:particles_num
                % 获取质点质量
                Mp = particles.particle_mass(p);
                
                % 获取当前质点的基坐标
                base_x = obj.cached_base_all(p, 1);
                base_y = obj.cached_base_all(p, 2);
                
                % 获取当前质点的权重表
                weight_row = obj.cached_weight_table(p, :);
                weight_idx = 1;
                
                % 使用形函数工厂获取支持区域大小
                shape_func = ShapeFunction_Factory.create(shape_function_type);
                support_size = sqrt(shape_func.SUPPORT_NODES);
                
                % 计算影响该质点的投影网格节点
                for i = 0:support_size-1
                    for j = 0:support_size-1
                        node_x = base_x + i;
                        node_y = base_y + j;
                        
                        % 检查节点是否在网格范围内
                        if node_x >= 0 && node_x <= obj.gridnum_x && ...
                           node_y >= 0 && node_y <= obj.gridnum_y
                            
                            % 计算节点索引 - 与普通映射保持一致
                            % index(1) * (gridnum_y + 1) + index(2) + 1
                            node_idx = node_x * (obj.gridnum_y + 1) + node_y + 1;
                            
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
            
            % 计算加权平均 - 向量化操作
            valid_nodes = denominator > 0;
            obj.nodal_dilatational_strain(valid_nodes) = numerator(valid_nodes) ./ denominator(valid_nodes);
            
        end
        
        %% # 投影网格到质点映射方法 (HE(2025)公式31) - 向量化版本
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
            %   注意：形函数预计算应在初始化阶段完成，此处假设已预计算
            
            if nargin < 3
                shape_function_type = 'bspline_linear';  % 投影网格默认使用线性形函数
            end
            
            particles_num = particles.particles_num;
            projected_strain = zeros(particles_num, 1);
            
            % 验证形函数已计算（每个时间步都会重新计算）
            if isempty(obj.cached_weight_table)
                error('投影网格形函数未计算，请在每个时间步调用compute_shape_functions方法');
            end
            
            % 验证形函数类型一致性
            if ~strcmp(obj.shape_function_type, shape_function_type)
                warning('投影网格形函数类型不匹配: 缓存类型=%s, 请求类型=%s', ...
                    obj.shape_function_type, shape_function_type);
            end
            
            % 使用预计算的形函数权重进行向量化映射
            for p = 1:particles_num
                % 获取当前质点的基坐标
                base_x = obj.cached_base_all(p, 1);
                base_y = obj.cached_base_all(p, 2);
                
                % 获取当前质点的权重表
                weight_row = obj.cached_weight_table(p, :);
                weight_idx = 1;
                
                % 累加投影网格节点贡献
                strain_sum = 0;
                weight_sum = 0;
                
                % 使用形函数工厂获取支持区域大小
                shape_func = ShapeFunction_Factory.create(shape_function_type);
                support_size = sqrt(shape_func.SUPPORT_NODES);
                
                % 计算影响该质点的投影网格节点
                for i = 0:support_size-1
                    for j = 0:support_size-1
                        node_x = base_x + i;
                        node_y = base_y + j;
                        
                        % 检查节点是否在网格范围内
                        if node_x >= 0 && node_x <= obj.gridnum_x && ...
                           node_y >= 0 && node_y <= obj.gridnum_y
                            
                            % 计算节点索引 - 与普通映射保持一致
                            % index(1) * (gridnum_y + 1) + index(2) + 1
                            node_idx = node_x * (obj.gridnum_y + 1) + node_y + 1;
                            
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
            %   h - 图形句柄
            %
            % 说明:
            %   调用父类的show_grid函数显示投影网格，使用红色显示
            
            h = obj.show_grid('projection');
        end
    end
end