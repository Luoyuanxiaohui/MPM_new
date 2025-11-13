% StripFootingConfig - 条形基础案例专用配置类
% 提供条形基础大贯入模拟的专用配置参数
%
% 作者: Zi-Qi Luo
% 创建时间: 2025年11月13日
% ================================================================
classdef StripFootingConfig < DefaultConfig
    properties
        % 几何参数
        soil_width = 10;                  % 土体宽度 (m)
        soil_height = 10;                 % 土体高度 (m)
        footing_width = 1;                % 基础宽度 (m)
        footing_position = [0, 10];       % 基础位置 [x, y]
        
        % 材料参数 (Tresca土体)
        unit_weight = 0;                  % 单位重量 (kN/m³)
        youngs_modulus = 100e3;           % 杨氏模量 (Pa)
        poissons_ratio = 0.495;           % 泊松比 (近似不可压缩)
        friction_angle = 0;               % 内摩擦角 (°)
        cohesion = 1e3;                   % 粘聚力 (Pa)
        dilation_angle = 0;               % 剪胀角 (°)
        density = 2000;                   % 密度 (kg/m³)
        
        % 网格参数
        grid_cell_size = 0.1;             % 网格单元尺寸 (m)
        grid_limits = [0, 10, 0, 12];     % 网格范围 [xmin, xmax, ymin, ymax]
        particles_per_cell = 1;           % 每单元质点数量
        
        % 投影方案参数 (解决体积锁定)
        projection_enabled = true;        % 启用投影方案
        projection_gamma_ratio = 2.0;     % 投影网格间距比
        
        % 加载条件
        penetration_velocity = -0.01;     % 贯入速度 (m/s)
        penetration_time = 2.0;           % 贯入时间 (s)
        
        % 边界条件参数
        boundary_thickness = 3;           % 边界厚度 (网格单元数)
        bottom_boundary = 'fixed_y';      % 底部边界: 'fixed_y', 'fixed'
        left_boundary = 'roller_x';       % 左侧边界: 'roller_x', 'fixed'
        right_boundary = 'roller_x';      % 右侧边界: 'roller_x', 'fixed'
        footing_boundary = 'velocity';    % 基础边界: 'velocity', 'displacement'
    end
    
    methods
        %% # 构造函数
        function obj = StripFootingConfig(varargin)
            % StripFootingConfig - 条形基础案例配置构造函数
            %
            % 语法:
            %   config = StripFootingConfig()
            %   config = StripFootingConfig('footing_width', 1, 'penetration_velocity', -0.01)
            %
            % 输入参数:
            %   varargin - 参数名值对，支持所有属性设置
            
            % 调用父类构造函数
            obj = obj@DefaultConfig();
            
            % 设置条形基础案例的默认参数
            obj.target_total_time = 2.0;
            obj.dtime = 5e-5;
            obj.gravity = [0, 0];  % 忽略自重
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
                        warning('未知条形基础配置参数: %s', param_name);
                    end
                end
            end
        end
        
        %% # 配置验证方法
        function [is_valid, issues] = validate_config(obj)
            % validate_config - 验证条形基础配置参数的有效性
            %
            % 输出参数:
            %   is_valid - 配置是否有效
            %   issues - 问题描述数组
            
            % 先调用父类验证
            [is_valid, issues] = validate_config@DefaultConfig(obj);
            
            % 验证几何参数
            if obj.soil_width <= 0
                issues{end+1} = '土体宽度必须大于0';
            end
            
            if obj.soil_height <= 0
                issues{end+1} = '土体高度必须大于0';
            end
            
            if obj.footing_width <= 0
                issues{end+1} = '基础宽度必须大于0';
            end
            
            if obj.footing_width > obj.soil_width
                issues{end+1} = '基础宽度不能大于土体宽度';
            end
            
            % 验证材料参数
            if obj.unit_weight < 0
                issues{end+1} = '单位重量不能为负';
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
            
            if obj.density <= 0
                issues{end+1} = '密度必须大于0';
            end
            
            % 验证网格参数
            if obj.grid_cell_size <= 0
                issues{end+1} = '网格单元尺寸必须大于0';
            end
            
            if length(obj.grid_limits) ~= 4
                issues{end+1} = '网格范围必须是4元素向量';
            end
            
            if obj.particles_per_cell <= 0
                issues{end+1} = '每单元质点数量必须大于0';
            end
            
            % 验证投影方案参数
            if obj.projection_gamma_ratio <= 1.0
                issues{end+1} = '投影网格间距比必须大于1.0';
            end
            
            % 验证加载条件
            if obj.penetration_velocity >= 0
                issues{end+1} = '贯入速度必须为负值(向下)';
            end
            
            if obj.penetration_time <= 0
                issues{end+1} = '贯入时间必须大于0';
            end
            
            % 验证边界条件
            valid_bottom_boundaries = {'fixed_y', 'fixed'};
            if ~ismember(obj.bottom_boundary, valid_bottom_boundaries)
                issues{end+1} = sprintf('底部边界类型必须是: %s', strjoin(valid_bottom_boundaries, ', '));
            end
            
            valid_side_boundaries = {'roller_x', 'fixed'};
            if ~ismember(obj.left_boundary, valid_side_boundaries)
                issues{end+1} = sprintf('左侧边界类型必须是: %s', strjoin(valid_side_boundaries, ', '));
            end
            
            if ~ismember(obj.right_boundary, valid_side_boundaries)
                issues{end+1} = sprintf('右侧边界类型必须是: %s', strjoin(valid_side_boundaries, ', '));
            end
            
            valid_footing_boundaries = {'velocity', 'displacement'};
            if ~ismember(obj.footing_boundary, valid_footing_boundaries)
                issues{end+1} = sprintf('基础边界类型必须是: %s', strjoin(valid_footing_boundaries, ', '));
            end
            
            % 更新验证结果
            is_valid = isempty(issues);
        end
        
        %% # 获取土体区域方法
        function soil_region = get_soil_region(obj)
            % get_soil_region - 获取土体区域
            %
            % 输出参数:
            %   soil_region - 土体区域 [xmin, xmax, ymin, ymax]
            
            soil_region = [0, obj.soil_width, 0, obj.soil_height];
        end
        
        %% # 获取基础区域方法
        function footing_region = get_footing_region(obj)
            % get_footing_region - 获取基础区域
            %
            % 输出参数:
            %   footing_region - 基础区域 [xmin, xmax, ymin, ymax]
            
            x_min = obj.footing_position(1);
            x_max = x_min + obj.footing_width;
            y_min = obj.footing_position(2);
            y_max = y_min + 0.1;  % 基础厚度0.1m
            
            footing_region = [x_min, x_max, y_min, y_max];
        end
        
        %% # 计算最终贯入深度方法
        function penetration_depth = calculate_penetration_depth(obj)
            % calculate_penetration_depth - 计算最终贯入深度
            %
            % 输出参数:
            %   penetration_depth - 最终贯入深度 (m)
            
            penetration_depth = abs(obj.penetration_velocity * obj.penetration_time);
        end
        
        %% # 获取投影配置方法
        function projection_config = get_projection_config(obj)
            % get_projection_config - 获取投影方案配置
            %
            % 输出参数:
            %   projection_config - 投影配置结构体
            
            projection_config.enabled = obj.projection_enabled;
            projection_config.gamma_ratio = obj.projection_gamma_ratio;
        end
        
        %% # 获取边界条件配置方法
        function boundary_config = get_boundary_config(obj)
            % get_boundary_config - 获取边界条件配置
            %
            % 输出参数:
            %   boundary_config - 边界配置结构体
            
            boundary_config.bottom = obj.bottom_boundary;
            boundary_config.left = obj.left_boundary;
            boundary_config.right = obj.right_boundary;
            boundary_config.footing = obj.footing_boundary;
            boundary_config.thickness = obj.boundary_thickness;
        end
        
        %% # 显示条形基础配置信息方法
        function display_config(obj)
            % display_config - 显示条形基础配置信息
            %
            % 语法:
            %   config.display_config()
            
            fprintf('\n=== 条形基础案例配置信息 ===\n');
            
            % 显示父类配置
            display_config@DefaultConfig(obj);
            
            % 几何参数
            fprintf('几何参数:\n');
            fprintf('  土体宽度: %.1f m\n', obj.soil_width);
            fprintf('  土体高度: %.1f m\n', obj.soil_height);
            fprintf('  基础宽度: %.1f m\n', obj.footing_width);
            fprintf('  基础位置: [%.1f, %.1f]\n', obj.footing_position(1), obj.footing_position(2));
            
            % 材料参数
            fprintf('材料参数:\n');
            fprintf('  单位重量: %.1f kN/m³\n', obj.unit_weight);
            fprintf('  杨氏模量: %.2e Pa\n', obj.youngs_modulus);
            fprintf('  泊松比: %.3f\n', obj.poissons_ratio);
            fprintf('  内摩擦角: %.1f°\n', obj.friction_angle);
            fprintf('  粘聚力: %.1f kPa\n', obj.cohesion/1000);
            fprintf('  剪胀角: %.1f°\n', obj.dilation_angle);
            fprintf('  密度: %.0f kg/m³\n', obj.density);
            
            % 网格参数
            fprintf('网格参数:\n');
            fprintf('  网格单元尺寸: %.2f m\n', obj.grid_cell_size);
            fprintf('  网格范围: [%.1f, %.1f, %.1f, %.1f]\n', obj.grid_limits);
            fprintf('  每单元质点数量: %d\n', obj.particles_per_cell);
            
            % 投影方案参数
            fprintf('投影方案参数:\n');
            fprintf('  启用投影: %s\n', mat2str(obj.projection_enabled));
            fprintf('  投影网格间距比: %.1f\n', obj.projection_gamma_ratio);
            
            % 加载条件
            fprintf('加载条件:\n');
            fprintf('  贯入速度: %.3f m/s\n', obj.penetration_velocity);
            fprintf('  贯入时间: %.1f s\n', obj.penetration_time);
            fprintf('  最终贯入深度: %.3f m\n', obj.calculate_penetration_depth());
            
            % 边界条件参数
            fprintf('边界条件参数:\n');
            fprintf('  边界厚度: %d 网格单元\n', obj.boundary_thickness);
            fprintf('  底部边界: %s\n', obj.bottom_boundary);
            fprintf('  左侧边界: %s\n', obj.left_boundary);
            fprintf('  右侧边界: %s\n', obj.right_boundary);
            fprintf('  基础边界: %s\n', obj.footing_boundary);
            
            fprintf('================================\n\n');
        end
    end
end