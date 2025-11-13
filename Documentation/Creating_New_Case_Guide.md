
# 新建案例文件指南

## 概述

本指南详细介绍了如何在MPM项目中创建新的测试案例。通过本指南，您可以快速创建标准化的案例文件，确保与项目架构的一致性。

## 案例创建流程

### 1. 确定案例类型

在创建新案例前，首先确定案例的类型：

- **结构力学案例**: 梁、板、壳等结构响应
- **岩土工程案例**: 边坡、地基、土体变形
- **颗粒材料案例**: 颗粒柱坍塌、颗粒流动
- **流体-结构耦合案例**: 流体与结构相互作用

### 2. 创建配置类

每个案例都应该有一个专用的配置类，继承自 `DefaultConfig`：

```matlab
classdef NewCaseConfig < DefaultConfig
    % NewCaseConfig - 新案例配置类
    %
    % 参考文献:
    % - Xie, Z. Q., et al. (2023). B-spline material point method for large deformation problems
    % - Zhou, B., et al. (2025). An improved explicit material point method for geotechnical applications
    
    properties
        % 几何参数
        geometry_width = 10.0
        geometry_height = 5.0
        geometry_position = [0, 0]
        
        % 材料参数
        youngs_modulus = 1e7
        poissons_ratio = 0.3
        density = 1000
        friction_angle = 30
        cohesion = 1e4
        
        % 网格参数
        grid_size = [0.5, 0.5]
        grid_limits = [-2, 12, -2, 7]
        particles_per_cell = 4
        
        % 边界条件
        boundary_conditions = struct()
    end
    
    methods
        function obj = NewCaseConfig(varargin)
            obj = obj@DefaultConfig();
            
            % 设置案例特定参数
            obj.target_total_time = 1.0;
            obj.dtime = 1e-4;
            obj.gravity = [0, -9.8];
            obj.solver_type = 'explicit';
            obj.mapping_type = 'standard';
            obj.shape_function_type = 'bspline_quadratic';
            
            % 设置边界条件
            obj.boundary_conditions.bottom_fixed = true;
            obj.boundary_conditions.left_fixed = false;
            obj.boundary_conditions.right_fixed = false;
            obj.boundary_conditions.top_fixed = false;
            
            % 处理输入参数
            if nargin > 0
                for i = 1:2:length(varargin)
                    if isprop(obj, varargin{i})
                        obj.(varargin{i}) = varargin{i+1};
                    end
                end
            end
        end
        
        function particle_region = get_particle_region(obj)
            % get_particle_region - 获取质点生成区域
            %
            % 输出参数:
            %   particle_region - [xmin, xmax, ymin, ymax]
            
            particle_region = [obj.geometry_position(1), ...
                              obj.geometry_position(1) + obj.geometry_width, ...
                              obj.geometry_position(2), ...
                              obj.geometry_position(2) + obj.geometry_height];
        end
        
        function [is_valid, issues] = validate_config(obj)
            % validate_config - 验证配置参数
            %
            % 输出参数:
            %   is_valid - 布尔值，表示配置是否有效
            %   issues - 问题描述数组
            
            issues = {};
            is_valid = true;
            
            % 验证几何参数
            if obj.geometry_width <= 0
                issues{end+1} = '几何宽度必须大于0';
                is_valid = false;
            end
            
            if obj.geometry_height <= 0
                issues{end+1} = '几何高度必须大于0';
                is_valid = false;
            end
            
            % 验证材料参数
            if obj.youngs_modulus <= 0
                issues{end+1} = '杨氏模量必须大于0';
                is_valid = false;
            end
            
            if obj.poissons_ratio <= 0 || obj.poissons_ratio >= 0.5
                issues{end+1} = '泊松比必须在(0, 0.5)范围内';
                is_valid = false;
            end
            
            if obj.density <= 0
                issues{end+1} = '密度必须大于0';
                is_valid = false;
            end
            
            % 验证网格参数
            if any(obj.grid_size <= 0)
                issues{end+1} = '网格尺寸必须大于0';
                is_valid = false;
            end
            
            if obj.particles_per_cell < 1
                issues{end+1} = '每单元质点数必须大于等于1';
                is_valid = false;
            end
            
            % 验证时间参数
            if obj.dtime <= 0
                issues{end+1} = '时间步长必须大于0';
                is_valid = false;
            end
            
            if obj.target_total_time <= 0
                issues{end+1} = '总模拟时间必须大于0';
                is_valid = false;
            end
        end
        
        function display_config(obj)
            % display_config - 显示配置信息
            fprintf('=== 新案例配置 ===\n');
            fprintf('几何参数:\n');
            fprintf('  宽度: %.2f\n', obj.geometry_width);
            fprintf('  高度: %.2f\n', obj.geometry_height);
            fprintf('  位置: [%.2f, %.2f]\n', obj.geometry_position);
            
            fprintf('材料参数:\n');
            fprintf('  杨氏模量: %.2e\n', obj.youngs_modulus);
            fprintf('  泊松比: %.2f\n', obj.poissons_ratio);
            fprintf('  密度: %.2f\n', obj.density);
            
            fprintf('网格参数:\n');
            fprintf('  网格尺寸: [%.2f, %.2f]\n', obj.grid_size);
            fprintf('  网格范围: [%.2f, %.2f, %.2f, %.2f]\n', obj.grid_limits);
            fprintf('  每单元质点数: %d\n', obj.particles_per_cell);
            
            fprintf('时间参数:\n');
            fprintf('  时间步长: %.2e\n', obj.dtime);
            fprintf('  总模拟时间: %.2f\n', obj.target_total_time);
            
            % 验证配置
            [is_valid, issues] = obj.validate_config();
            if is_valid
                fprintf('配置验证: ✓ 有效\n');
            else
                fprintf('配置验证: ✗ 无效\n');
                for i = 1:length(issues)
                    fprintf('  - %s\n', issues{i});
                end
            end
            fprintf('\n');
        end
    end
end
```

### 3. 创建案例文件

在 `Examples/` 目录下创建案例文件：

```matlab
function Test_New_Case()
    %% # 测试新案例
    % Test_New_Case - 新案例测试函数
    %
    % 功能:
    %   测试新案例的MPM模拟
    %
    % 参考文献:
    % - Sulsky, D., et al. (1994). A particle method for history-dependent materials
    % - Bardenhagen, S. G., & Kober, E. M. (2004). The generalized interpolation material point method
    % - HE, X. (2025). A projection scheme for volumetric locking in material point method
    
    clear; clc;
    
    % 设置路径
    setup_project();
    
    fprintf('=== 新案例测试 ===\n\n');
    
    %% 1. 创建配置对象
    config = NewCaseConfig();
    config.display_config();
    
    % 验证配置
    [is_valid, issues] = config.validate_config();
    if ~is_valid
        fprintf('配置验证失败:\n');
        for i = 1:length(issues)
            fprintf('  - %s\n', issues{i});
        end
        return;
    end
    
    %% 2. 创建网格
    fprintf('创建网格...\n');
    Grid = Grid_2D(config.grid_size, config.grid_limits);
    fprintf('网格创建完成: %d x %d 节点\n\n', Grid.nx, Grid.ny);
    
    %% 3. 创建质点
    fprintf('创建质点...\n');
    Particle = Particle_2D();
    particle_region = config.get_particle_region();
    Particle = Particle.generate_particles_in_region(...
        particle_region, config.grid_size, config.particles_per_cell);
    fprintf('质点创建完成: %d 个质点\n\n', Particle.num_particles);
    
    %% 4. 设置材料参数
    fprintf('设置材料参数...\n');
    if config.friction_angle > 0 || config.cohesion > 0
        % 使用Mohr-Coulomb模型
        material = Material_Parameters.create_mohrcoulomb(...
            config.youngs_modulus, config.poissons_ratio, config.density, ...
            config.friction_angle, config.cohesion);
    else
        % 使用弹性模型
        material = Material_Parameters.create_elastic(...
            config.youngs_modulus, config.poissons_ratio, config.density);
    end
    Particle = Particle.set_material_parameters(material);
    fprintf('材料参数设置完成\n\n');
    
    %% 5. 设置边界条件
    fprintf('设置边界条件...\n');
    if config.boundary_conditions.bottom_fixed
        Grid = Grid.set_boundary_condition('bottom', 'fixed');
    end
    if config.boundary_conditions.left_fixed
        Grid = Grid.set_boundary_condition('left', 'fixed');
    end
    if config.boundary_conditions.right_fixed
        Grid = Grid.set_boundary_condition('right', 'fixed');
    end
    if config.boundary_conditions.top_fixed
        Grid = Grid.set_boundary_condition('top', 'fixed');
    end
    fprintf('边界条件设置完成\n\n');
    
    %% 6. 创建模拟控制器
    fprintf('创建模拟控制器...\n');
    simulation = MPM_Simulation();
    simulation.dtime = config.dtime;
    simulation.target_total_time = config.target_total_time;
    simulation.gravity = config.gravity;
    
    % 设置求解器类型
    simulation.solver_type = config.solver_type;
    simulation.mapping_type = config.mapping_type;
    simulation.shape_function_type = config.shape_function_type;
    
    % 设置输出选项
    simulation.output_format = 'hdf5';
    simulation.output_interval = 100;
    simulation.output_directory = 'Output/new_case';
    
    fprintf('模拟控制器创建完成\n\n');
    
    %% 7. 运行模拟
    fprintf('开始模拟...\n');
    fprintf('预计总步数: %d\n', round(config.target_total_time / config.dtime));
    fprintf('输出间隔: %d 步\n', simulation.output_interval);
    fprintf('输出目录: %s\n\n', simulation.output_directory);
    
    tic;
    [simulation, Grid, Particle] = simulation.solve(Grid, Particle, config);
    simulation_time = toc;
    
    fprintf('模拟完成\n');
    fprintf('实际模拟时间: %.2f 秒\n', simulation_time);
    fprintf('总计算步数: %d\n', simulation.current_step);
    fprintf('最终时间: %.4f 秒\n', simulation.current_time);
    
    %% 8. 后处理
    fprintf('\n开始后处理...\n');
    
    % 显示最终状态
    StaticVisualizer.show_final_state(Grid, Particle);
    
    % 生成动画
    animation_generator = AnimationGenerator();
    animation_file = fullfile(simulation.output_directory, 'animation.gif');
    animation_generator.generate_animation(simulation.output_directory, animation_file);
    
    fprintf('后处理完成\n');
    fprintf('动画文件: %s\n', animation_file);
end
```

### 4. 创建VTK输出版本

如果需要VTK格式输出，创建对应的VTK版本：

```matlab
function Test_New_Case_VTK()
    %% # 测试新案例 (VTK输出)
    % Test_New_Case_VTK - 新案例测试函数 (VTK输出)
    %
    % 功能:
    %   测试新案例的MPM模拟，使用VTK格式输出
    %
    % 参考文献:
    % - Schroeder, W., et al. (2006). The Visualization Toolkit
    
    clear; clc;
    
    % 设置路径
    setup_project();
    
    fprintf('=== 新案例测试 (VTK输出) ===\n\n');
    
    %% 1. 创建配置对象
    config = NewCaseConfig();
    
    % 修改输出配置
    config.output_format = 'vtk';
    config.output_interval = 50;  % 更频繁的输出
    
    config.display_config();
    
    %% 2. 创建网格和质点
    Grid = Grid_2D(config.grid_size, config.grid_limits);
    Particle = Particle_2D();
    particle_region = config.get_particle_region();
    Particle = Particle.generate_particles_in_region(...
        particle_region, config.grid_size, config.particles_per_cell);
    
    %% 3. 设置材料参数
    material = Material_Parameters.create_elastic(...
        config.youngs_modulus, config.poissons_ratio, config.density);
    Particle = Particle.set_material_parameters(material);
    
    %% 4. 设置边界条件
    if config.boundary_conditions.bottom_fixed
        Grid = Grid.set_boundary_condition('bottom', 'fixed');
    end
    
    %% 5. 创建模拟控制器
    simulation = MPM_Simulation();
    simulation.dtime = config.dtime;
    simulation.target_total_time = config.target_total_time;
    simulation.gravity = config.gravity;
    simulation.solver_type = config.solver_type;
    simulation.mapping_type = config.mapping_type;
    simulation.shape_function_type = config.shape_function_type;
    simulation.output_format = config.output_format;
    simulation.output_interval = config.output_interval;
    simulation.output_directory = 'Output/new_case_vtk';
    
    %% 6. 运行模拟
    fprintf('开始模拟 (VTK输出)...\n');
    tic;
    [simulation, Grid, Particle] = simulation.solve(Grid, Particle, config);
    simulation_time = toc;
    
    fprintf('模拟完成\n');
    fprintf('实际模拟时间: %.2f 秒\n', simulation_time);
    fprintf('总计算步数: %d\n', simulation.current_step);
    
    %% 7. 后处理
    fprintf('\nVTK文件已生成在目录: %s\n', simulation.output_directory);
    fprintf('可以使用ParaView等软件查看结果\n');
end
```

## 案例模板

### 结构力学案例模板

```matlab
classdef StructuralCaseConfig < DefaultConfig
    % StructuralCaseConfig - 结构力学案例配置模板
    %
    % 适用于梁、板、壳等结构响应分析
    
    properties
        % 结构几何
        beam_length = 10.0
        beam_height = 1.0
        beam_thickness = 0.1
        
        % 载荷条件
        load_magnitude = 1000
        load_position = [5.0, 1.0]
        load_type = 'point'  % 'point', 'distributed', 'moment'
        
        % 支撑条件
        support_type = 'simple'  % 'simple', 'fixed', 'cantilever'
    end
    
    methods
        function obj = StructuralCaseConfig(varargin)
            obj = obj@DefaultConfig();
            
            % 结构力学特定设置
            obj.target_total_time = 0.5;
            obj.dtime = 1e-5;  % 更小的时间步长
            obj.gravity = [0, -9.8];
            obj.solver_type = 'explicit';
            
            % 处理输入参数
            if nargin > 0
                for i = 1:2:length(varargin)
                    if isprop(obj, varargin{i})
                        obj.(varargin{i}) = varargin{i+1};
                    end
                end
            end
        end
    end
end
```

### 岩土工程案例模板

```matlab
classdef GeotechnicalCaseConfig < DefaultConfig
    % GeotechnicalCaseConfig - 岩土工程案例配置模板
    %
    % 适用于边坡、地基、土体变形分析
    %
    % 参考文献:
    % - Zhou, B., et al. (2025). An improved explicit material point method for geotechnical applications
    
    properties
        % 土体参数
        soil_density = 2000
        soil_friction_angle = 30
        soil_cohesion = 1e4
        soil_dilation_angle = 10
        
        % 几何参数
        slope_angle = 30  % 坡度(度)
        slope_height = 10.0
        foundation_width = 5.0
        
        % 载荷条件
        surcharge_load = 0  % 超载
        water_table_depth = -1  % 水位深度
    end
    
    methods
        function obj = GeotechnicalCaseConfig(varargin)
            obj = obj@DefaultConfig();
            
            % 岩土工程特定设置
            obj.target_total_time = 5.0;
            obj.dtime = 1e-4;
            obj.gravity = [0, -9.8];
            obj.solver_type = 'explicit';
            obj.material_model = 'mohrcoulomb';
            
            % 处理输入参数
            if nargin > 0
                for i = 1:2:length(varargin)
                    if isprop(obj, varargin{i})
                        obj.(varargin{i}) = varargin{i+1};
                    end
                end
            end
        end
    end
end
```

### 颗粒材料案例模板

```matlab
classdef GranularCaseConfig < DefaultConfig
    % GranularCaseConfig - 颗粒材料案例配置模板
    %
    % 适用于颗粒柱坍塌