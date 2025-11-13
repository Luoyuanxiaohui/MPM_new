
# API参考指南

## 概述

本文档提供MPM项目中所有主要类和函数的详细API参考，帮助开发者理解和使用项目中的各个组件。

## 核心类API

### Grid_2D 类

```matlab
classdef Grid_2D < handle
    % Grid_2D - 二维网格类
    %
    % 负责管理计算网格和节点信息
    
    properties
        nx              % x方向节点数
        ny              % y方向节点数
        dx              % x方向网格尺寸
        dy              % y方向网格尺寸
        xmin            % x最小值
        xmax            % x最大值
        ymin            % y最小值
        ymax            % y最大值
        node_coords     % 节点坐标 [num_nodes x 2]
        node_mass       % 节点质量 [num_nodes x 1]
        node_velocity   % 节点速度 [num_nodes x 2]
        node_force      % 节点力 [num_nodes x 2]
    end
    
    methods
        function obj = Grid_2D(grid_size, grid_limits)
            % Grid_2D - 构造函数
            %
            % 输入参数:
            %   grid_size - [dx, dy] 网格尺寸
            %   grid_limits - [xmin, xmax, ymin, ymax] 网格范围
            %
            % 输出参数:
            %   obj - Grid_2D对象
        end
        
        function obj = initialize_grid(obj)
            % initialize_grid - 初始化网格
            %
            % 初始化节点坐标、质量、速度和力数组
        end
        
        function obj = reset_grid(obj)
            % reset_grid - 重置网格状态
            %
            % 将节点质量、速度和力重置为零
        end
        
        function obj = set_boundary_condition(obj, boundary, condition_type)
            % set_boundary_condition - 设置边界条件
            %
            % 输入参数:
            %   boundary - 边界位置 ('left', 'right', 'bottom', 'top')
            %   condition_type - 条件类型 ('fixed', 'roller', 'free')
        end
        
        function node_indices = get_boundary_nodes(obj, boundary)
            % get_boundary_nodes - 获取边界节点索引
            %
            % 输入参数:
            %   boundary - 边界位置
            %
            % 输出参数:
            %   node_indices - 边界节点索引数组
        end
    end
end
```

### Particle_2D 类

```matlab
classdef Particle_2D < handle
    % Particle_2D - 二维质点类
    %
    % 负责管理质点的物理属性和状态
    
    properties
        num_particles       % 质点数
        position           % 质点位置 [num_particles x 2]
        velocity           % 质点速度 [num_particles x 2]
        mass               % 质点质量 [num_particles x 1]
        volume             % 质点体积 [num_particles x 1]
        stress             % 质点应力 [num_particles x 4] (xx, yy, zz, xy)
        strain             % 质点应变 [num_particles x 4]
        material           % 材料参数对象
        deformation_gradient % 变形梯度 [num_particles x 4]
    end
    
    methods
        function obj = Particle_2D()
            % Particle_2D - 构造函数
            %
            % 输出参数:
            %   obj - Particle_2D对象
        end
        
        function obj = generate_particles_in_region(obj, region, grid_size, particles_per_cell)
            % generate_particles_in_region - 在区域内生成质点
            %
            % 输入参数:
            %   region - [xmin, xmax, ymin, ymax] 生成区域
            %   grid_size - [dx, dy] 网格尺寸
            %   particles_per_cell - 每单元质点数
            %
            % 输出参数:
            %   obj - 更新后的Particle_2D对象
        end
        
        function obj = set_material_parameters(obj, material)
            % set_material_parameters - 设置材料参数
            %
            % 输入参数:
            %   material - Material_Parameters对象
        end
        
        function obj = update_particle_stress(obj, strain_increment)
            % update_particle_stress - 更新质点应力
            %
            % 输入参数:
            %   strain_increment - 应变增量
        end
        
        function obj = apply_boundary_conditions(obj, boundary_conditions)
            % apply_boundary_conditions - 应用边界条件
            %
            % 输入参数:
            %   boundary_conditions - 边界条件结构体
        end
    end
end
```

### MPM_Simulation 类

```matlab
classdef MPM_Simulation < handle
    % MPM_Simulation - MPM模拟控制器
    %
    % 负责协调整个MPM模拟过程
    
    properties
        dtime                  % 时间步长
        target_total_time      % 目标总时间
        current_time           % 当前时间
        current_step           % 当前步数
        gravity                % 重力加速度 [gx, gy]
        solver_type            % 求解器类型
        mapping_type           % 映射类型
        shape_function_type    % 形函数类型
        output_format          % 输出格式
        output_interval        % 输出间隔
        output_directory       % 输出目录
        verbose                % 详细输出标志
        debug_mode             % 调试模式标志
    end
    
    methods
        function obj = MPM_Simulation()
            % MPM_Simulation - 构造函数
            %
            % 输出参数:
            %   obj - MPM_Simulation对象
        end
        
        function [obj, Grid, Particle] = solve(obj, Grid, Particle, config)
            % solve - 执行MPM模拟
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   config - 配置对象
            %
            % 输出参数:
            %   obj - 更新后的MPM_Simulation对象
            %   Grid - 更新后的Grid_2D对象
            %   Particle - 更新后的Particle_2D对象
        end
        
        function obj = initialize_simulation(obj, Grid, Particle)
            % initialize_simulation - 初始化模拟
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
        end
        
        function [Grid, Particle] = single_step(obj, Grid, Particle, step)
            % single_step - 执行单步计算
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   step - 当前步数
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %   Particle - 更新后的Particle_2D对象
        end
        
        function obj = output_results(obj, Grid, Particle, step)
            % output_results - 输出结果
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   step - 当前步数
        end
    end
end
```

## 工厂类API

### Solver_Factory 类

```matlab
classdef Solver_Factory < FactoryBase
    % Solver_Factory - 求解器工厂类
    
    methods (Static)
        function obj = create(type, config)
            % create - 创建求解器对象
            %
            % 输入参数:
            %   type - 求解器类型 ('explicit', 'implicit', 'semi_implicit')
            %   config - 配置参数
            %
            % 输出参数:
            %   obj - 求解器对象
        end
        
        function is_valid = is_type_supported(type)
            % is_type_supported - 验证类型是否支持
            %
            % 输入参数:
            %   type - 类型标识符
            %
            % 输出参数:
            %   is_valid - 布尔值
        end
        
        function types = get_supported_types()
            % get_supported_types - 获取支持的类型列表
            %
            % 输出参数:
            %   types - 支持的类型列表
        end
        
        function info = get_type_info(type)
            % get_type_info - 获取类型详细信息
            %
            % 输入参数:
            %   type - 类型标识符
            %
            % 输出参数:
            %   info - 类型信息结构体
        end
    end
end
```

### ShapeFunction_Factory 类

```matlab
classdef ShapeFunction_Factory < FactoryBase
    % ShapeFunction_Factory - 形函数工厂类
    
    methods (Static)
        function obj = create(type, varargin)
            % create - 创建形函数对象
            %
            % 输入参数:
            %   type - 形函数类型 ('standard', 'gimp', 'bspline_linear', 'bspline_quadratic')
            %   varargin - 额外参数
            %
            % 输出参数:
            %   obj - 形函数对象
        end
        
        function is_valid = is_type_supported(type)
            % is_type_supported - 验证类型是否支持
        end
        
        function types = get_supported_types()
            % get_supported_types - 获取支持的类型列表
        end
        
        function info = get_type_info(type)
            % get_type_info - 获取类型详细信息
        end
    end
end
```

## 材料模型API

### Material_Parameters 类

```matlab
classdef Material_Parameters
    % Material_Parameters - 材料参数管理类
    
    methods (Static)
        function material = create_elastic(E, nu, rho)
            % create_elastic - 创建弹性材料参数
            %
            % 输入参数:
            %   E - 杨氏模量
            %   nu - 泊松比
            %   rho - 密度
            %
            % 输出参数:
            %   material - 材料参数结构体
        end
        
        function material = create_mohrcoulomb(E, nu, rho, phi, c, psi)
            % create_mohrcoulomb - 创建Mohr-Coulomb材料参数
            %
            % 输入参数:
            %   E - 杨氏模量
            %   nu - 泊松比
            %   rho - 密度
            %   phi - 内摩擦角
            %   c - 粘聚力
            %   psi - 剪胀角 (可选)
            %
            % 输出参数:
            %   material - 材料参数结构体
        end
    end
end
```

### Constitutive_Model_Base 类

```matlab
classdef Constitutive_Model_Base < handle
    % Constitutive_Model_Base - 本构模型基类
    
    properties
        parameters    % 材料参数
        state_variables % 状态变量
    end
    
    methods (Abstract)
        stress = compute_stress(obj, strain, strain_rate)
        % compute_stress - 计算应力
        %
        % 输入参数:
        %   strain - 应变张量
        %   strain_rate - 应变率张量
        %
        % 输出参数:
        %   stress - 应力张量
    end
    
    methods
        function obj = update_state_variables(obj, strain, stress)
            % update_state_variables - 更新状态变量
            %
            % 输入参数:
            %   strain - 应变张量
            %   stress - 应力张量
        end
    end
end
```

## 输出管理API

### OutputManagerFactory 类

```matlab
classdef OutputManagerFactory < FactoryBase
    % OutputManagerFactory - 输出管理器工厂类
    
    methods (Static)
        function manager = create(type, output_dir, config)
            % create - 创建输出管理器
            %
            % 输入参数:
            %   type - 输出类型 ('hdf5', 'vtk', 'json', 'mat')
            %   output_dir - 输出目录
            %   config - 配置参数
            %
            % 输出参数:
            %   manager - 输出管理器对象
        end
        
        function is_valid = is_type_supported(type)
            % is_type_supported - 验证类型是否支持
        end
        
        function types = get_supported_types()
            % get_supported_types - 获取支持的类型列表
        end
    end
end
```

### OutputManagerBase 类

```matlab
classdef OutputManagerBase < handle
    % OutputManagerBase - 输出管理器基类
    
    properties
        output_directory   % 输出目录
        file_extension     % 文件扩展名
        config             % 配置参数
    end
    
    methods (Abstract)
        write_step(obj, Grid, Particle, step, time)
        % write_step - 写入单步结果
        %
        % 输入参数:
        %   Grid - Grid_2D对象
        %   Particle - Particle_2D对象
        %   step - 步数
        %   time - 时间
    end
    
    methods
        function initialize_output(obj)
            % initialize_output - 初始化输出
        end
        
        function finalize_output(obj)
            % finalize_output - 完成输出
        end
    end
end
```

## 工具类API

### ConfigManager 类

```matlab
classdef ConfigManager
    % ConfigManager - 配置管理器类
    
    methods (Static)
        function config = load_config(config_file)
            % load_config - 从文件加载配置
            %
            % 输入参数:
            %   config_file - 配置文件路径
            %
            % 输出参数:
            %   config - 配置对象
        end
        
        function save_config(config, config_file)
            % save_config - 保存配置到文件
            %
            % 输入参数:
            %   config - 配置对象
            %   config_file - 配置文件路径
        end
        
        function config = merge_configs(default_config, user_config)
            % merge_configs - 合并配置
            %
            % 输入参数:
            %   default_config - 默认配置
            %   user_config - 用户配置
            %
            % 输出参数:
            %   config - 合并后的配置
        end
    end
end
```

### ErrorHandler 类

```matlab
classdef ErrorHandler
    % ErrorHandler - 错误处理类
    
    methods (Static)
        function log_error(exception)
            % log_error - 记录错误
            %
            % 输入参数:
            %   exception - 异常对象
        end
        
        function handle_warning(warning_msg)
            % handle_warning - 处理警告
            %
            % 输入参数:
            %   warning_msg - 警告消息
        end
        
        function result = safe_execute(func_handle, default_value)
            % safe_execute - 安全执行函数
            %
            % 输入参数:
            %   func_handle - 函数句柄
            %   default_value - 默认返回值
            %
            % 输出参数:
            %   result - 函数结果或默认值
        end
    end
end
```

## 可视化API

### VisualizerFactory 类

```matlab
classdef VisualizerFactory < FactoryBase
    % VisualizerFactory - 可视化工厂类
    
    methods (Static)
        function visualizer = create(type, varargin)
            % create - 创建可视化对象
            %
            % 输入参数:
            %   type - 可视化类型 ('static', 'realtime', 'animation')
            %   varargin - 额外参数
            %
            % 输出参数:
            %   visualizer - 可视化对象
        end
        
        function is_valid = is_type_supported(type)
            % is_type_supported - 验证类型是否支持
        end
        
        function types = get_supported_types()
            % get_supported_types - 获取支持的类型列表
        end
    end
end
```

### StaticVisualizer 类

```matlab
classdef StaticVisualizer
    % StaticVisualizer - 静态可视化类
    
    methods (Static)
        function show_initial_state(Grid, Particle)
            % show_initial_state - 显示初始状态
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
        end
        
        function show_final_state(Grid, Particle)
            % show_final_state - 显示最终状态
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
        end
        
        function plot_stress_distribution(Particle)
            % plot_stress_distribution - 绘制应力分布
            %
            % 输入参数:
            %   Particle - Particle_2D对象
        end
        
        function plot_velocity_field(Grid, Particle)
            % plot_velocity_field - 绘制速度场
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
        end
    end
end
```

## 配置类API

### DefaultConfig 类

```matlab
classdef DefaultConfig
    % DefaultConfig - 默认配置基类
    
    properties
        % 时间参数
        dtime = 1e-4
        target_total_time = 5.0
        
        % 物理参数
        gravity = [0, -9.8]
        
        % 求解器参数
        solver_type = 'explicit'
        mapping_type = 'standard'
        shape_function_type = 'bspline_quadratic'
        
        % 输出参数
        output_format = 'hdf5'
        output_interval = 100
        output_directory = 'Output/default'
        
        % 性能参数
        enable_CFL = true
        CFL_number = 0.1
    end
    
    methods
        function obj = DefaultConfig()
            % DefaultConfig - 构造函数
        end
        
        function [is_valid,