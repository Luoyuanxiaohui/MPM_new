% GranularConfig - 颗粒柱坍塌案例专用配置类
% 提供颗粒柱坍塌模拟的专用配置参数
%
% 作者: Zi-Qi Luo
% 创建时间: 2025年11月13日
% ================================================================
classdef GranularConfig < DefaultConfig
    properties
        % 颗粒柱几何参数
        column_width = 0.2;               % 柱宽度 (m)
        column_height = 0.1;              % 柱高度 (m)
        column_position = [0, 0];         % 柱位置 [x, y]
        
        % 材料参数 (Mohr-Coulomb)
        unit_weight = 20.4;               % 单位重量 (kN/m³)
        youngs_modulus = 5840e3;          % 杨氏模量 (Pa)
        poissons_ratio = 0.3;             % 泊松比
        friction_angle = 21.9;            % 内摩擦角 (°)
        cohesion = 0;                     % 粘聚力 (Pa)
        dilation_angle = 0;               % 剪胀角 (°)
        
        % 网格参数
        grid_cell_size = 0.005;           % 网格单元尺寸 (m)
        grid_width = 0.55;                % 网格宽度 (m)
        grid_height = 0.14;               % 网格高度 (m)
        particles_per_cell = 1;           % 每单元质点数量
        
        % 地应力平衡参数
        K0_method = 'jaky';               % K0计算方法: 'jaky', 'specified'
        K0_value = 0.625;                 % K0值 (当使用specified时)
        
        % 边界条件参数
        boundary_thickness = 3;           % 边界厚度 (网格单元数)
        bottom_fixed = true;              % 底部固定边界
        left_fixed = true;                % 左侧固定边界
    end
    
    methods
        %% # 构造函数
        function obj = GranularConfig(varargin)
            % GranularConfig - 颗粒柱坍塌案例配置构造函数
            %
            % 语法:
            %   config = GranularConfig()
            %   config = GranularConfig('column_width', 0.2, 'column_height', 0.1)
            %
            % 输入参数:
            %   varargin - 参数名值对，支持所有属性设置
            
            % 调用父类构造函数
            obj = obj@DefaultConfig();
            
            % 设置颗粒柱案例的默认参数
            obj.target_total_time = 2.0;
            obj.dtime = 0.00025;
            obj.gravity = [0, -10];
            obj.constitutive_model = 'mohrcoulomb';
            obj.shape_function_type = 'bspline_quadratic';
            obj.mapping_type = 'apic';
            obj.enable_CFL = true;
            obj.CFL_number = 0.3;
            
            % 处理输入参数
            if nargin > 0
                for i = 1:2:length(varargin)
                    param_name = varargin{i};
                    param_value = varargin{i+1};
                    if isprop(obj, param_name)
                        obj.(param_name) = param_value;
                    else
                        warning('未知颗粒柱配置参数: %s', param_name);
                    end
                end
            end
        end
        
        %% # 配置验证方法
        function [is_valid, issues] = validate_config(obj)
            % validate_config - 验证颗粒柱配置参数的有效性
            %
            % 输出参数:
            %   is_valid - 配置是否有效
            %   issues - 问题描述数组
            
            % 先调用父类验证
            [is_valid, issues] = validate_config@DefaultConfig(obj);
            
            % 验证几何参数
            if obj.column_width <= 0
                issues{end+1} = '柱宽度必须大于0';
            end
            
            if obj.column_height <= 0
                issues{end+1} = '柱高度必须大于0';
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
            if obj.grid_cell_size <= 0
                issues{end+1} = '网格单元尺寸必须大于0';
            end
            
            if obj.grid_width <= 0
                issues{end+1} = '网格宽度必须大于0';
            end
            
            if obj.grid_height <= 0
                issues{end+1} = '网格高度必须大于0';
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
        
        %% # 获取质点区域方法
        function particle_region = get_particle_region(obj)
            % get_particle_region - 获取质点区域
            %
            % 输出参数:
            %   particle_region - 质点区域 [xmin, xmax, ymin, ymax]
            
            x_min = obj.column_position(1);
            x_max = x_min + obj.column_width;
            y_min = obj.column_position(2);
            y_max = y_min + obj.column_height;
            
            particle_region = [x_min, x_max, y_min, y_max];
        end
        
        %% # 获取网格范围方法
        function grid_limits = get_grid_limits(obj)
            % get_grid_limits - 获取网格范围
            %
            % 输出参数:
            %   grid_limits - 网格范围 [xmin, xmax, ymin, ymax]
            
            grid_limits = [-0.04, obj.grid_width, -0.04, obj.grid_height];
        end
        
        %% # 显示颗粒柱配置信息方法
        function display_config(obj)
            % display_config - 显示颗粒柱配置信息
            %
            % 语法:
            %   config.display_config()
            
            fprintf('\n=== 颗粒柱坍塌案例配置信息 ===\n');
            
            % 显示父类配置
            display_config@DefaultConfig(obj);
            
            % 几何参数
            fprintf('几何参数:\n');
            fprintf('  柱宽度: %.2f m\n', obj.column_width);
            fprintf('  柱高度: %.2f m\n', obj.column_height);
            fprintf('  柱位置: [%.1f, %.1f]\n', obj.column_position(1), obj.column_position(2));
            
            % 材料参数
            fprintf('材料参数:\n');
            fprintf('  单位重量: %.1f kN/m³\n', obj.unit_weight);
            fprintf('  杨氏模量: %.2e Pa\n', obj.youngs_modulus);
            fprintf('  泊松比: %.2f\n', obj.poissons_ratio);
            fprintf('  内摩擦角: %.1f°\n', obj.friction_angle);
            fprintf('  粘聚力: %.1f Pa\n', obj.cohesion);
            fprintf('  剪胀角: %.1f°\n', obj.dilation_angle);
            fprintf('  计算密度: %.1f kg/m³\n', obj.calculate_density());
            
            % 网格参数
            fprintf('网格参数:\n');
            fprintf('  网格单元尺寸: %.3f m\n', obj.grid_cell_size);
            fprintf('  网格宽度: %.2f m\n', obj.grid_width);
            fprintf('  网格高度: %.2f m\n', obj.grid_height);
            fprintf('  每单元质点数量: %d\n', obj.particles_per_cell);
            
            % 地应力平衡参数
            fprintf('地应力平衡参数:\n');
            fprintf('  K0计算方法: %s\n', obj.K0_method);
            fprintf('  计算K0值: %.3f\n', obj.calculate_K0());
            
            % 边界条件参数
            fprintf('边界条件参数:\n');
            fprintf('  边界厚度: %d 网格单元\n', obj.boundary_thickness);
            fprintf('  底部固定: %s\n', mat2str(obj.bottom_fixed));
            fprintf('  左侧固定: %s\n', mat2str(obj.left_fixed));
            
            fprintf('================================\n\n');
        end
    end
end