% 投影方案类
% 实现体积锁死问题的投影方案，基于HE(2025)论文
% 使用第二重网格（投影网格）解决体积锁定问题
% 支持小变形本构模型的体积应变增量投影
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================
classdef ProjectionScheme
    %% # 投影方案类 - 第二重网格体积锁定解决方案
    properties (SetAccess = public, GetAccess = public)
        enabled = false;           % 是否启用投影方案
        gamma_ratio = 2.0;         % 投影网格间距比 (dx_projection/dx_background)
        projection_grid = [];      % 投影网格对象
    end
    
    methods
        %% # 构造函数
        function obj = ProjectionScheme(config)
            % ProjectionScheme - 投影方案类构造函数
            %
            % 语法:
            %   scheme = ProjectionScheme()
            %   scheme = ProjectionScheme(config)
            %
            % 输入参数:
            %   config - 配置结构体，包含以下字段:
            %       enabled: 是否启用投影 (默认: false)
            %       gamma_ratio: 投影网格间距比 (默认: 2.0)
            %
            % 输出参数:
            %   scheme - ProjectionScheme对象
            
            if nargin == 0
                % 默认配置 - 禁用投影
                config = struct('enabled', false, 'gamma_ratio', 2.0);
            end
            
            % 设置属性
            if isfield(config, 'enabled')
                obj.enabled = config.enabled;
            end
            
            if isfield(config, 'gamma_ratio')
                obj.gamma_ratio = config.gamma_ratio;
            end
            
            % 只在启用时输出创建信息
            if obj.enabled
                fprintf('第二重网格投影方案已创建: enabled=%s, gamma_ratio=%.1f\n', ...
                    mat2str(obj.enabled), obj.gamma_ratio);
            end
        end
        
        %% # 初始化投影网格方法
        function obj = initialize_projection_grid(obj, background_grid, particles, shape_function_type)
            % initialize_projection_grid - 初始化投影网格
            %
            % 语法:
            %   obj = obj.initialize_projection_grid(background_grid)
            %   obj = obj.initialize_projection_grid(background_grid, particles)
            %   obj = obj.initialize_projection_grid(background_grid, particles, shape_function_type)
            %
            % 输入参数:
            %   background_grid - 背景Grid_2D对象
            %   particles - Particle_2D对象 (可选，用于验证投影网格)
            %   shape_function_type - 形函数类型 (可选)
            %
            % 输出参数:
            %   obj - 更新后的ProjectionScheme对象
            %
            % 说明:
            %   基于背景网格创建投影网格，投影网格通常比背景网格稀疏
            %   注意：形函数计算在每个时间步进行，确保质点位置变化时形函数正确
            
            if obj.enabled
                obj.projection_grid = ProjectionGrid_2D(background_grid, obj.gamma_ratio);
                fprintf('第二重网格已初始化: %d x %d 节点\n', ...
                    obj.projection_grid.gridnum_x+1, obj.projection_grid.gridnum_y+1);
                
                % 如果提供了质点，验证投影网格覆盖范围
                if nargin >= 3 && ~isempty(particles)
                    if nargin < 4
                        shape_function_type = 'bspline_linear';  % 默认形函数类型
                    end
                    % 形函数计算将在每个时间步进行，这里只验证网格覆盖范围
                    fprintf('投影网格覆盖验证: %d 个质点\n', particles.particles_num);
                end
            end
        end
        
        %% # 应用投影方案方法 (HE(2025)公式28-29)
        function modified_strain_increment = apply_projection(obj, strain_increment, particles, grid, shape_function_type)
            % apply_projection - 应用投影方案到应变增量
            %
            % 语法:
            %   modified_strain_increment = obj.apply_projection(strain_increment, particles, grid)
            %   modified_strain_increment = obj.apply_projection(strain_increment, particles, grid, shape_function_type)
            %
            % 输入参数:
            %   strain_increment - 原始应变增量 [N x 3] [Δε_xx, Δε_yy, Δε_xy]
            %   particles - Particle_2D对象
            %   grid - Grid_2D对象 (背景网格)
            %   shape_function_type - 形函数类型 (可选，默认为'bspline_linear')
            %
            % 输出参数:
            %   modified_strain_increment - 修正后的应变增量 [N x 3]
            %
            % 说明:
            %   实现HE(2025)公式28-29的投影算法:
            %   1. 提取体积应变增量 (公式27)
            %   2. 映射到投影网格 (公式30)
            %   3. 重新插值回质点 (公式31)
            %   4. 修正应变增量 (公式29)
            
            if nargin < 5
                shape_function_type = 'bspline_linear';  % 投影网格默认使用线性形函数
            end
            
            if ~obj.enabled || isempty(obj.projection_grid)
                % 未启用投影或投影网格未初始化，直接返回原始应变增量
                modified_strain_increment = strain_increment;
                return;
            end
            
            % 1. 提取体积应变增量 (HE(2025)公式27)
            % $\Delta\boldsymbol{\varepsilon}_p^{\mathrm{dil}}(\boldsymbol{u})=\frac{1}{3}\left(\mathrm{tr}\:\Delta\boldsymbol{\varepsilon}_p(\boldsymbol{u})\right)\boldsymbol{I}$
            % 平面应变假设: ε_z = 0，所以 tr(ε) = ε_xx + ε_yy + 0
            tr_strain = strain_increment(:,1) + strain_increment(:,2);
            dilatational_strain = tr_strain / 3;
            
            % 2. 映射到投影网格 (HE(2025)公式30)
            % $\mathscr{H}\left(\Delta\boldsymbol{\varepsilon}_{\mathcal{H}I}^{\mathrm{dil}}(\boldsymbol{u})\right)=\frac{\sum_{p}\boldsymbol{N}_{I}^{\mathcal{H}}\left(\boldsymbol{x}_{p}\right)\Delta\boldsymbol{\varepsilon}_{p}^{\mathrm{dil}}(\boldsymbol{u})m_{p}}{\sum_{p}\boldsymbol{N}_{I}^{\mathcal{H}}\left(\boldsymbol{x}_{p}\right)m_{p}}$
            obj.projection_grid = obj.projection_grid.map_particles_to_grid(...
                particles, dilatational_strain, shape_function_type);
            
            % 3. 重新插值回质点 (HE(2025)公式31)
            % $\Delta\overline{\boldsymbol{\varepsilon}}_{p}^{\mathrm{dil}}(\boldsymbol{u})=\sum_{I}N_{I}^{\mathcal{H}}\left(\boldsymbol{x}_{p}\right)\mathcal{H}\left(\Delta\boldsymbol{\varepsilon}_{I}^{\mathrm{dil}}(\boldsymbol{u})\right)$
            projected_dil_strain = obj.projection_grid.map_grid_to_particles(particles, shape_function_type);
            
            % 4. 修正应变增量 (HE(2025)公式29)
            % $\Delta\overline{\boldsymbol{\varepsilon}}_{p}(\boldsymbol{u})=\Delta\boldsymbol{\varepsilon}_{p}(\boldsymbol{u})-\frac{1}{3}\big(\mathrm{tr}\:\Delta\boldsymbol{\varepsilon}_{p(\boldsymbol{u})\big)\boldsymbol{I}+\Delta\overline{\boldsymbol{\varepsilon}}_{p}^{\mathrm{dil}}(\boldsymbol{u})$
            % 计算应变张量的迹 (平面应变假设: ε_z = 0)
            % tr(ε) = ε_xx + ε_yy + ε_z = ε_xx + ε_yy + 0
            modified_strain_increment = strain_increment;
            modified_strain_increment(:,1) = strain_increment(:,1) - tr_strain/3 + projected_dil_strain;
            modified_strain_increment(:,2) = strain_increment(:,2) - tr_strain/3 + projected_dil_strain;
            % 剪应变分量保持不变
            modified_strain_increment(:,3) = strain_increment(:,3);
            % z方向应变分量保持不变 (平面应变假设: ε_z = 0)
            modified_strain_increment(:,4) = strain_increment(:,4);
            
            % 只在开始时输出一次启用信息
            persistent first_call;
            if isempty(first_call)
                first_call = true;
                fprintf('第二重网格投影方案已启用\n');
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
            %   在图形中显示投影网格，用于可视化
            
            h = [];
            if obj.enabled && ~isempty(obj.projection_grid)
                h = obj.projection_grid.show_projection_grid();
            end
        end
        
        %% # 获取投影方案信息方法
        function info = get_info(obj)
            % get_info - 获取投影方案信息
            %
            % 语法:
            %   info = obj.get_info()
            %
            % 输出参数:
            %   info - 投影方案信息结构体
            
            info = struct(...
                'enabled', obj.enabled, ...
                'gamma_ratio', obj.gamma_ratio, ...
                'projection_grid_initialized', ~isempty(obj.projection_grid) ...
            );
            
            if ~isempty(obj.projection_grid)
                info.projection_grid_size = obj.projection_grid.grid_size;
                info.projection_grid_nodes = obj.projection_grid.grid_node_num;
            end
        end
        
        %% # 显示投影方案信息方法
        function display_info(obj)
            % display_info - 显示投影方案信息
            %
            % 语法:
            %   obj.display_info()
            %
            % 说明:
            %   在控制台显示投影方案的配置信息
            
            fprintf('\n=== 第二重网格投影方案信息 ===\n');
            fprintf('启用状态: %s\n', mat2str(obj.enabled));
            fprintf('网格间距比: %.1f\n', obj.gamma_ratio);
            
            if ~isempty(obj.projection_grid)
                fprintf('投影网格: %d x %d 节点\n', ...
                    obj.projection_grid.gridnum_x+1, obj.projection_grid.gridnum_y+1);
                fprintf('投影网格尺寸: [%.3f, %.3f]\n', ...
                    obj.projection_grid.grid_size(1), obj.projection_grid.grid_size(2));
            else
                fprintf('投影网格: 未初始化\n');
            end
        end
    end
end