% SlopeConfig - 边坡失稳案例专用配置类
% 提供边坡失稳模拟的专用配置参数
%
% 作者: Zi-Qi Luo
% 创建时间: 2025年11月13日
% ================================================================
classdef SlopeConfig < DefaultConfig
    properties
        % 边坡几何参数
        slope_points = [0, 0; 60, 0; 60, 5; 40, 5; 20, 15; 0, 15]; % 边坡控制点
        slope_height = 10;                % 边坡高度 (m)
        
        % 材料参数 (Mohr-Coulomb)
        unit_weight = 20;                 % 单位重量 (kN/m³)
        youngs_modulus = 100e6;           % 杨氏模量 (Pa)
        poissons_ratio = 0.3;             % 泊松比
        friction_angle = 20;              % 内摩擦角 (°)
        cohesion = 10e3;                  % 粘聚力 (Pa)
        dilation_angle = 0;               % 剪胀角 (°)
        
        % 网格参数
        grid_cell_size = [1.0, 1.0];      % 网格单元尺寸 [dx, dy] (m)
        grid_limits = [-5, 65, -5, 20];   % 网格范围 [xmin, xmax, ymin, ymax]
        particles_per_cell = 4;           % 每单元质点数量
        
        % 地应力平衡参数
        K0_method = 'jaky';               % K0计算方法: 'jaky', 'specified'
        K0_value = 0.658;                 % K0值 (当使用specified时)
        
        % 边界条件参数
        boundary_thickness = 3;           % 边界厚度 (网格单元数)
        bottom_boundary = 'fixed';        % 底部边界: 'fixed', 'roller'
        left_boundary = 'roller';         % 左侧边界: 'fixed', 'roller'
        right_boundary = 'roller';        % 右侧边界: 'fixed', 'roller'
        
        % 后处理参数
        enable_plastic_strain_analysis = true; % 启用塑性应变分析
        enable_stress_analysis = true;         % 启用应力分析
        animation_fps = 10;               % 动画帧率
    end
    
    methods
        %% # 构造函数
        function obj = SlopeConfig(varargin)
            % SlopeConfig - 边坡失稳案例配置构造函数
            %
            % 语法:
            %   config = SlopeConfig()
            %   config = SlopeConfig('slope_height', 10, 'friction_angle', 20)
            %
            % 输入参数:
            %   varargin - 参数名值对，支持所有属性设置
            
            % 调用父类构造函数
            obj = obj@DefaultConfig();
            
            % 设置边坡案例的默认参数
            obj.target_total_time = 20.0;
            obj.dtime = 1e-4;
            obj.gravity = [0, -10];
            obj.constitutive_model = 'mohrcoulomb';
            obj.shape_function_type = 'gimp';
            obj.mapping_type = 'apic';
            obj.enable_CFL = true;
            obj.CFL_number = 0.1;
            
            % 处理输入参数
            if nargin > 0
                for i = 1:2:length(varargin)
                    param_name = varargin{i};
                    param_value = varargin{i+1};
                    if isprop(obj, param_name)
                        obj.(param_name) = param_value;
                    else
                        warning('未知边坡配置参数: %s', param_name);
                    end
                end
            end
        end
        
        %% # 配置验证方法
        function [is_valid, issues] = validate_config(obj)
            % validate_config - 验证边坡配置参数的有效性
            %
            % 输出参数:
            %   is_valid - 配置是否有效
            %   issues - 问题描述数组
            
            % 先调用父类验证
            [is_valid, issues] = validate_config@DefaultConfig(obj);
            
            % 验证几何参数
            if size(obj.slope_points, 2) ~= 2
                issues{end+1} = '边坡控制点必须是N×2矩阵';
            end
            
            if obj.slope_height <= 0
                issues{end+1} = '边坡高度必须大于0';
            end
            
            % 验证材料参数
            if obj.unit_weight <= 0
                issues{end+1} = '单位重量必须大于0';
            end
            
            if obj.youngs_modulus <= 0
                issues{end+1} = '杨氏模量必须大于0';
            end
            
            if obj.poissons_ratio < 0 || obj.poissons_ratio >= 0.5
                issues{end+1} = '泊松比必须在[0, 0.5)范围内';
            end
            
            if obj.friction_angle < 0 || obj.friction_angle > 90
                issues{end+1} = '内摩擦角必须在[0, 90]范围内';
            end
            
            if obj.cohesion < 0
                issues{end+1} = '粘聚力不能为负';
            end
            
            if obj.dilation_angle < 0 || obj.dilation_angle > obj.friction_angle
                issues{end+1} = '剪胀角必须在[0, 内摩擦角]范围内';
            end
            
            % 验证网格参数
            if any(obj.grid_cell_size <= 0)
                issues{end+1} = '网格单元尺寸必须大于0';
            end
            
            if length(obj.grid_limits) ~= 4
                issues{end+1} = '网格范围必须是4元素向量';
            end
            
            if obj.particles_per_cell <= 0
                issues{end+1} = '每单元质点数量必须大于0';
            end
            
            % 验证K0方法
            valid_K0_methods = {'jaky', 'specified'};
            if ~ismember(obj.K0_method, valid_K0_methods)
                issues{end+1} = sprintf('K0计算方法必须是: %s', strjoin(valid_K0_methods, ', '));
            end
            
            if obj.K0_value <= 0
                issues{end+1} = 'K0值必须大于0';
            end
            
            % 验证边界条件
            valid_boundary_types = {'fixed', 'roller'};
            if ~ismember(obj.bottom_boundary, valid_boundary_types)
                issues{end+1} = sprintf('底部边界类型必须是: %s', strjoin(valid_boundary_types, ', '));
            end
            
            if ~ismember(obj.left_boundary, valid_boundary_types)
                issues{end+1} = sprintf('左侧边界类型必须是: %s', strjoin(valid_boundary_types, ', '));
            end
            
            if ~ismember(obj.right_boundary, valid_boundary_types)
                issues{end+1} = sprintf('右侧边界类型必须是: %s', strjoin(valid_boundary_types, ', '));
            end
            
            % 更新验证结果
            is_valid = isempty(issues);
        end
        
        %% # 计算K0值方法
        function K0 = calculate_K0(obj)
            % calculate_K0 - 计算K0值
            %
            % 输出参数:
            %   K0 - 静止土压力系数
            
            if strcmp(obj.K0_method, 'jaky')
                phi_rad = obj.friction_angle * pi / 180;
                K0 = 1 - sin(phi_rad);
            else
                K0 = obj.K0_value;
            end
        end
        
        %% # 计算密度方法
        function density = calculate_density(obj)
            % calculate_density - 计算材料密度
            %
            % 输出参数:
            %   density - 密度 (kg/m³)
            
            density = obj.unit_weight * 1000 / 10;  % kN/m³ → kg/m³
        end
        
        %% # 获取边坡范围方法
        function [x_range, y_range] = get_slope_range(obj)
            % get_slope_range - 获取边坡范围
            %
            % 输出参数:
            %   x_range - x范围 [xmin, xmax]
            %   y_range - y范围 [ymin, ymax]
            
            x_range = [min(obj.slope_points(:,1)), max(obj.slope_points(:,1))];
            y_range = [min(obj.slope_points(:,2)), max(obj.slope_points(:,2))];
        end
        
        %% # 计算边坡面积方法
        function area = calculate_slope_area(obj)
            % calculate_slope_area - 计算边坡面积
            %
            % 输出参数:
            %   area - 边坡面积 (m²)
            
            % 使用多边形面积公式
            x = obj.slope_points(:,1);
            y = obj.slope_points(:,2);
            area = 0.5 * abs(sum(x(1:end-1).*y(2:end) + x(end)*y(1) - sum(y(1:end-1).*x(2:end) - y(end)*x(1)));
        end
        
        %% # 获取边界条件坐标方法
        function [bottom_coords, left_coords, right_coords] = get_boundary_coordinates(obj)
            % get_boundary_coordinates - 获取边界条件坐标
            %
            % 输出参数:
            %   bottom_coords - 底部边界坐标 [xmin, xmax, ymin, ymax]
            %   left_coords - 左侧边界坐标 [xmin, xmax, ymin, ymax]
            %   right_coords - 右侧边界坐标 [xmin, xmax, ymin, ymax]
            
            [x_range, y_range] = obj.get_slope_range();
            
            % 底部边界
            bottom_coords = [x_range(1), x_range(2), y_range(1), y_range(1)];
            
            % 左侧边界
            left_coords = [x_range(1), x_range(1), y_range(1), y_range(2)];
            
            % 右侧边界
            right_coords = [x_range(2), x_range(2), y_range(1), y_range(2)];
        end
        
        %% # 显示边坡配置信息方法
        function display_config(obj)
            % display_config - 显示边坡配置信息
            %
            % 语法:
            %   config.display_config()
            
            fprintf('\n=== 边坡失稳案例配置信息 ===\n');
            
            % 显示父类配置
            display_config@DefaultConfig(obj);
            
            % 几何参数
            fprintf('几何参数:\n');
            fprintf('  边坡高度: %.1f m\n', obj.slope_height);
            fprintf('  边坡控制点: %d 个点\n', size(obj.slope_points, 1));
            fprintf('  边坡面积: %.1f m²\n', obj.calculate_slope_area());
            [x_range, y_range] = obj.get_slope_range();
            fprintf('  边坡范围: x=[%.1f, %.1f], y=[%.1f, %.1f]\n', ...
                x_range(1), x_range(2), y_range(1), y_range(2));
            
            % 材料参数
            fprintf('材料参数:\n');
            fprintf('  单位重量: %.1f kN/m³\n', obj.unit_weight);
            fprintf('  杨氏模量: %.2e Pa\n', obj.youngs_modulus);
            fprintf('  泊松比: %.2f\n', obj.poissons_ratio);
            fprintf('  内摩擦角: %.1f°\n', obj.friction_angle);
            fprintf('  粘聚力: %.1f kPa\n', obj.cohesion/1000);
            fprintf('  剪胀角: %.1f°\n', obj.dilation_angle);
            fprintf('  计算密度: %.1f kg/m³\n', obj.calculate_density());
            
            % 网格参数
            fprintf('网格参数:\n');
            fprintf('  网格单元尺寸: [%.1f, %.1f] m\n', obj.grid_cell_size(1), obj.grid_cell_size(2));
            fprintf('  网格范围: [%.1f, %.1f, %.1f, %.1f]\n', obj.grid_limits);
            fprintf('  每单元质点数量: %d\n', obj.particles_per_cell);
            
            % 地应力平衡参数
            fprintf('地应力平衡参数:\n');
            fprintf('  K0计算方法: %s\n', obj.K0_method);
            fprintf('  计算K0值: %.3f\n', obj.calculate_K0());
            
            % 边界条件参数
            fprintf('边界条件参数:\n');
            fprintf('  边界厚度: %d 网格单元\n', obj.boundary_thickness);
            fprintf('  底部边界: %s\n', obj.bottom_boundary);
            fprintf('  左侧边界: %s\n', obj.left_boundary);
            fprintf('  右侧边界: %s\n', obj.right_boundary);
            
            % 后处理参数
            fprintf('后处理参数:\n');
            fprintf('  塑性应变分析: %s\n', mat2str(obj.enable_plastic_strain_analysis));
            fprintf('  应力分析: %s\n', mat2str(obj.enable_stress_analysis));
            fprintf('  动画帧率: %d fps\n', obj.animation_fps);
            
            fprintf('================================\n\n');
        end
    end
end