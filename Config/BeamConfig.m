% BeamConfig - 梁案例专用配置类
% 提供梁弯曲模拟的专用配置参数
%
% 作者: Zi-Qi Luo
% 创建时间: 2025年11月13日
% ================================================================
classdef BeamConfig < DefaultConfig
    properties
        % 梁几何参数
        beam_length = 10.0;           % 梁长度 (m)
        beam_height = 1.0;            % 梁高度 (m)
        beam_thickness = 0.1;         % 梁厚度 (m)
        
        % 材料参数
        beam_density = 2500;          % 梁密度 (kg/m³)
        beam_youngs_modulus = 30e9;   % 杨氏模量 (Pa)
        beam_poissons_ratio = 0.2;    % 泊松比
        
        % 加载条件
        load_magnitude = -1e6;        % 载荷大小 (N)
        load_position = [5, 1];       % 载荷位置 [x, y]
        support_type = 'fixed';       % 支撑类型: 'fixed', 'pinned'
        
        % 网格参数
        grid_resolution = [50, 10];   % 网格分辨率 [nx, ny]
        particle_spacing = 0.1;       % 质点间距 (m)
        
        % 模拟参数
        simulation_time = 0.1;        % 模拟时间 (s)
        output_interval = 100;        % 输出间隔
    end
    
    methods
        %% # 构造函数
        function obj = BeamConfig(varargin)
            % BeamConfig - 梁案例配置构造函数
            %
            % 语法:
            %   config = BeamConfig()
            %   config = BeamConfig('beam_length', 10.0, 'beam_height', 1.0)
            %
            % 输入参数:
            %   varargin - 参数名值对，支持所有属性设置
            
            % 调用父类构造函数
            obj = obj@DefaultConfig();
            
            % 设置梁案例的默认参数
            obj.target_total_time = 0.1;
            obj.dtime = 1e-5;
            obj.gravity = [0, -9.8];
            obj.constitutive_model = 'elastic';
            obj.shape_function_type = 'bspline_quadratic';
            
            % 处理输入参数
            if nargin > 0
                for i = 1:2:length(varargin)
                    param_name = varargin{i};
                    param_value = varargin{i+1};
                    if isprop(obj, param_name)
                        obj.(param_name) = param_value;
                    else
                        warning('未知梁配置参数: %s', param_name);
                    end
                end
            end
        end
        
        %% # 配置验证方法
        function [is_valid, issues] = validate_config(obj)
            % validate_config - 验证梁配置参数的有效性
            %
            % 输出参数:
            %   is_valid - 配置是否有效
            %   issues - 问题描述数组
            
            % 先调用父类验证
            [is_valid, issues] = validate_config@DefaultConfig(obj);
            
            % 验证梁几何参数
            if obj.beam_length <= 0
                issues{end+1} = '梁长度必须大于0';
            end
            
            if obj.beam_height <= 0
                issues{end+1} = '梁高度必须大于0';
            end
            
            if obj.beam_thickness <= 0
                issues{end+1} = '梁厚度必须大于0';
            end
            
            % 验证材料参数
            if obj.beam_density <= 0
                issues{end+1} = '梁密度必须大于0';
            end
            
            if obj.beam_youngs_modulus <= 0
                issues{end+1} = '杨氏模量必须大于0';
            end
            
            if obj.beam_poissons_ratio < 0 || obj.beam_poissons_ratio >= 0.5
                issues{end+1} = '泊松比必须在[0, 0.5)范围内';
            end
            
            % 验证网格参数
            if any(obj.grid_resolution <= 0)
                issues{end+1} = '网格分辨率必须大于0';
            end
            
            if obj.particle_spacing <= 0
                issues{end+1} = '质点间距必须大于0';
            end
            
            % 验证支撑类型
            valid_support_types = {'fixed', 'pinned'};
            if ~ismember(obj.support_type, valid_support_types)
                issues{end+1} = sprintf('支撑类型必须是: %s', strjoin(valid_support_types, ', '));
            end
            
            % 更新验证结果
            is_valid = isempty(issues);
        end
        
        %% # 显示梁配置信息方法
        function display_config(obj)
            % display_config - 显示梁配置信息
            %
            % 语法:
            %   config.display_config()
            
            fprintf('\n=== 梁案例配置信息 ===\n');
            
            % 显示父类配置
            display_config@DefaultConfig(obj);
            
            % 梁几何参数
            fprintf('梁几何参数:\n');
            fprintf('  梁长度: %.2f m\n', obj.beam_length);
            fprintf('  梁高度: %.2f m\n', obj.beam_height);
            fprintf('  梁厚度: %.2f m\n', obj.beam_thickness);
            
            % 材料参数
            fprintf('材料参数:\n');
            fprintf('  密度: %.0f kg/m³\n', obj.beam_density);
            fprintf('  杨氏模量: %.2e Pa\n', obj.beam_youngs_modulus);
            fprintf('  泊松比: %.2f\n', obj.beam_poissons_ratio);
            
            % 加载条件
            fprintf('加载条件:\n');
            fprintf('  载荷大小: %.2e N\n', obj.load_magnitude);
            fprintf('  载荷位置: [%.1f, %.1f]\n', obj.load_position(1), obj.load_position(2));
            fprintf('  支撑类型: %s\n', obj.support_type);
            
            % 网格参数
            fprintf('网格参数:\n');
            fprintf('  网格分辨率: [%d, %d]\n', obj.grid_resolution(1), obj.grid_resolution(2));
            fprintf('  质点间距: %.2f m\n', obj.particle_spacing);
            
            % 模拟参数
            fprintf('模拟参数:\n');
            fprintf('  模拟时间: %.2f s\n', obj.simulation_time);
            fprintf('  输出间隔: %d\n', obj.output_interval);
            
            fprintf('========================\n\n');
        end
        
        %% # 计算梁体积方法
        function volume = calculate_beam_volume(obj)
            % calculate_beam_volume - 计算梁体积
            %
            % 输出参数:
            %   volume - 梁体积 (m³)
            
            volume = obj.beam_length * obj.beam_height * obj.beam_thickness;
        end
        
        %% # 计算梁质量方法
        function mass = calculate_beam_mass(obj)
            % calculate_beam_mass - 计算梁质量
            %
            % 输出参数:
            %   mass - 梁质量 (kg)
            
            volume = obj.calculate_beam_volume();
            mass = volume * obj.beam_density;
        end
        
        %% # 生成网格坐标方法
        function [x_coords, y_coords] = generate_grid_coordinates(obj)
            % generate_grid_coordinates - 生成网格坐标
            %
            % 输出参数:
            %   x_coords - x坐标数组
            %   y_coords - y坐标数组
            
            nx = obj.grid_resolution(1);
            ny = obj.grid_resolution(2);
            
            x_coords = linspace(0, obj.beam_length, nx);
            y_coords = linspace(0, obj.beam_height, ny);
        end
    end
end