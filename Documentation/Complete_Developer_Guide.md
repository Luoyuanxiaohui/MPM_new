
# MPM项目完整开发者指南

## 概述

本指南为MPM项目的完整开发者指南，涵盖项目架构、开发流程、最佳实践、故障排除和扩展开发等所有方面。

## 项目架构详解

### 核心架构设计

MPM项目采用分层架构设计：

```
应用层 (Application Layer)
├── Examples/          # 测试案例
├── PostProcessing/    # 后处理
└── Visualization/     # 可视化

业务逻辑层 (Business Logic Layer)  
├── Core/              # 核心模拟类
├── Solvers/           # 求解器
├── Materials/         # 材料模型
└── Utilities/         # 工具类

基础设施层 (Infrastructure Layer)
├── DataIO/            # 数据输入输出
├── Config/            # 配置管理
└── Documentation/     # 文档
```

### 工厂模式架构

项目采用统一的工厂模式设计，所有工厂类都继承自 `FactoryBase`：

```matlab
% 工厂基类定义
classdef FactoryBase
    methods (Static, Abstract)
        obj = create(type, varargin)        % 统一创建方法
        is_valid = is_type_supported(type)  % 类型验证
        types = get_supported_types()       % 支持类型查询
        info = get_type_info(type)          % 类型信息查询
    end
end
```

### 配置管理系统

项目采用统一的配置管理系统：

```matlab
% 配置基类
classdef DefaultConfig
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
    end
    
    methods
        function [is_valid, issues] = validate_config(obj)
            % 配置验证方法
        end
        
        function display_config(obj)
            % 配置显示方法
        end
    end
end
```

## 开发流程

### 1. 环境设置

```matlab
% 设置项目路径
function setup_project()
    current_dir = fileparts(mfilename('fullpath'));
    project_root = fileparts(current_dir);
    
    % 添加所有必要路径
    addpath(fullfile(project_root, 'Core'));
    addpath(fullfile(project_root, 'Solvers'));
    addpath(fullfile(project_root, 'Materials'));
    addpath(fullfile(project_root, 'Utilities'));
    addpath(fullfile(project_root, 'DataIO'));
    addpath(fullfile(project_root, 'Visualization'));
    addpath(fullfile(project_root, 'Config'));
    addpath(fullfile(project_root, 'Examples'));
    addpath(fullfile(project_root, 'PostProcessing'));
    
    fprintf('项目路径设置完成\n');
end
```

### 2. 创建新案例

#### 步骤1：创建案例文件

```matlab
% 在 Examples/ 目录下创建新案例
function Test_New_Case()
    %% # 测试新案例
    clear; clc;
    
    % 设置路径
    setup_project();
    
    fprintf('=== 新案例测试 ===\n\n');
    
    %% 1. 创建配置对象
    config = NewCaseConfig();
    config.display_config();
    
    %% 2. 创建网格
    Grid = Grid_2D(config.grid_size, config.grid_limits);
    
    %% 3. 创建质点
    Particle = Particle_2D();
    Particle = Particle.generate_particles_in_region(...
        config.particle_region, config.grid_size, config.particles_per_cell);
    
    %% 4. 设置材料参数
    material = Material_Parameters.create_elastic(...
        config.youngs_modulus, config.poissons_ratio, config.density);
    Particle = Particle.set_material_parameters(material);
    
    %% 5. 创建模拟控制器
    simulation = MPM_Simulation();
    simulation.dtime = config.dtime;
    simulation.target_total_time = config.target_total_time;
    simulation.gravity = config.gravity;
    
    %% 6. 运行模拟
    [simulation, Grid, Particle] = simulation.solve(Grid, Particle, config);
    
    fprintf('模拟完成\n');
end
```

#### 步骤2：创建配置类

```matlab
classdef NewCaseConfig < DefaultConfig
    properties
        % 几何参数
        geometry_width = 10.0
        geometry_height = 5.0
        geometry_position = [0, 0]
        
        % 材料参数
        youngs_modulus = 1e7
        poissons_ratio = 0.3
        density = 1000
        
        % 网格参数
        grid_size = [0.5, 0.5]
        grid_limits = [-2, 12, -2, 7]
        particles_per_cell = 4
    end
    
    methods
        function obj = NewCaseConfig(varargin)
            obj = obj@DefaultConfig();
            
            % 设置案例特定参数
            obj.target_total_time = 1.0;
            obj.dtime = 1e-4;
            obj.gravity = [0, -9.8];
            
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
            particle_region = [obj.geometry_position(1), ...
                              obj.geometry_position(1) + obj.geometry_width, ...
                              obj.geometry_position(2), ...
                              obj.geometry_position(2) + obj.geometry_height];
        end
    end
end
```

### 3. 添加新功能

#### 添加新求解器

```matlab
% 步骤1：创建求解器类
classdef New_Solver_2D < MPM_Solver_Base
    methods
        function [Grid, Particle] = solve(obj, Grid, Particle, simulation)
            % 实现新的求解算法
            fprintf('使用新求解器算法\n');
            
            % 求解动量方程
            Grid = obj.solve_momentum(Grid, Particle, simulation);
            
            % 更新质点状态
            Particle = obj.update_particles(Grid, Particle, simulation);
        end
    end
end

% 步骤2：更新求解器工厂
classdef Solver_Factory < FactoryBase
    properties (Constant)
        EXPLICIT = 'explicit';
        NEW_SOLVER = 'new_solver';  % 添加新类型
    end
    
    methods (Static)
        function obj = create(type, config)
            switch type
                case Solver_Factory.EXPLICIT
                    obj = MPM_Explicit_Solver_2D();
                case Solver_Factory.NEW_SOLVER
                    obj = New_Solver_2D();  % 创建新求解器
                otherwise
                    FactoryError.throw_unsupported_type('Solver_Factory', type);
            end
        end
        
        function types = get_supported_types()
            types = {Solver_Factory.EXPLICIT, Solver_Factory.NEW_SOLVER};
        end
    end
end
```

#### 添加新材料模型

```matlab
% 步骤1：创建材料类
classdef New_Material_Model < Constitutive_Model_Base
    properties
        % 新材料参数
        parameter1
        parameter2
    end
    
    methods
        function obj = New_Material_Model(parameters)
            obj.parameter1 = parameters.parameter1;
            obj.parameter2 = parameters.parameter2;
        end
        
        function stress = compute_stress(obj, strain, strain_rate)
            % 实现新材料本构关系
            stress = obj.parameter1 * strain + obj.parameter2 * strain_rate;
        end
    end
end

% 步骤2：更新材料工厂
classdef Constitutive_Model_Factory < FactoryBase
    properties (Constant)
        ELASTIC = 'elastic';
        MOHR_COULOMB = 'mohrcoulomb';
        NEW_MATERIAL = 'new_material';  % 添加新类型
    end
    
    methods (Static)
        function obj = create(type, parameters)
            switch type
                case Constitutive_Model_Factory.ELASTIC
                    obj = Elastic_Model(parameters);
                case Constitutive_Model_Factory.MOHR_COULOMB
                    obj = MohrCoulomb_Model(parameters);
                case Constitutive_Model_Factory.NEW_MATERIAL
                    obj = New_Material_Model(parameters);  % 创建新材料
                otherwise
                    FactoryError.throw_unsupported_type('Constitutive_Model_Factory', type);
            end
        end
    end
end
```

## 最佳实践

### 1. 代码规范

#### 命名规范
- **类名**: 使用帕斯卡命名法，如 `MPM_Simulation`
- **方法名**: 使用驼峰命名法，如 `solve_momentum`
- **变量名**: 使用有意义的名称，如 `particles_per_cell`
- **常量**: 使用全大写，如 `EXPLICIT`

#### 注释规范
```matlab
% 函数头注释
function result = calculate_stress(strain, material)
    % calculate_stress - 计算应力
    %
    % 输入参数:
    %   strain - 应变张量
    %   material - 材料参数
    %
    % 输出参数:
    %   result - 应力张量
    
    % 实现计算逻辑
    result = material.youngs_modulus * strain;
end
```

### 2. 错误处理

```matlab
% 使用统一的错误处理
try
    solver = Solver_Factory.create('explicit');
    mapping = Mapping_Factory.create('standard');
catch ME
    % 记录错误信息
    ErrorHandler.log_error(ME);
    
    % 提供用户友好的错误信息
    fprintf('初始化失败: %s\n', ME.message);
    fprintf('请检查工厂类型是否正确配置\n');
    
    % 显示支持的类型
    fprintf('支持的求解器类型: %s\n', strjoin(Solver_Factory.get_supported_types(), ', '));
    fprintf('支持的映射类型: %s\n', strjoin(Mapping_Factory.get_supported_types(), ', '));
end
```

### 3. 性能优化

#### 向量化操作
```matlab
% 避免循环，使用向量化
% 不好的做法
for i = 1:num_particles
    particle_velocity(i,:) = particle_velocity(i,:) + acceleration(i,:) * dt;
end

% 好的做法
particle_velocity = particle_velocity + acceleration * dt;
```

#### 内存预分配
```matlab
% 预分配数组大小
num_particles = 1000;
particle_position = zeros(num_particles, 2);
particle_velocity = zeros(num_particles, 2);
particle_stress = zeros(num_particles, 4);
```

#### 使用稀疏矩阵
```matlab
% 对于大型稀疏系统
if num_nodes > 10000
    mass_matrix = sparse(num_nodes, num_nodes);
    stiffness_matrix = sparse(num_nodes, num_nodes);
end
```

## 测试策略

### 1. 单元测试

```matlab
classdef Test_ShapeFunctions < matlab.unittest.TestCase
    methods (Test)
        function test_standard_shape_function(testCase)
            % 测试标准形函数
            shape_func = ShapeFunction_Factory.create('standard');
            weights = shape_func.calculate_weights([0.5, 0.5]);
            
            % 验证权重归一化
            testCase.verifyEqual(sum(weights), 1.0, 'AbsTol', 1e-10);
        end
        
        function test_material_stress(testCase)
            % 测试材料应力计算
            material = Constitutive_Model_Factory.create('elastic', struct('E', 1e7, 'nu', 0.3));
            strain = [0.01, 0, 0; 0, 0, 0; 0, 0, 0];
            stress = material.compute_stress(strain, zeros(3,3));
            
            % 验证应力大小
            testCase.verifyGreaterThan(norm(stress), 0);
        end
    end
end
```

### 2. 集成测试

```matlab
classdef Test_Complete_Simulation < matlab.unittest.TestCase
    methods (Test)
        function test_beam_simulation(testCase)
            % 测试完整梁模拟
            setup_project();
            
            % 运行梁模拟
            Test_Beam();
            
            % 验证输出文件存在
            testCase.verifyTrue(exist('Output/beam/mpm_simulation.h5', 'file') == 2);
        end
        
        function test_config_validation(testCase)
            % 测试配置验证
            config = BeamConfig('beam_length', -1);  % 无效参数
            
            [is_valid, issues] = config.validate_config();
            testCase.verifyFalse(is_valid);
            testCase.verifyNotEmpty(issues);
        end
    end
end
```

### 3. 性能测试

```matlab
classdef Test_Performance < matlab.unittest.TestCase
    methods (Test)
        function test_mapping_performance(testCase)
            % 测试映射性能
            Grid = Grid_2D([0.5, 0.5], [0, 10, 0, 10]);
            Particle = Particle_2D();
            Particle = Particle.generate_particles_in_region([0, 5, 0, 5], [0.5, 0.5], 4);
            
            % 测试标准映射
            tic;
            mapping = Mapping_Factory.create('standard');
            [Grid, time_standard] = mapping.particle_to_grid(Grid, Particle);
            time_standard = toc;
            
            % 测试APIC映射
            tic;
            mapping = Mapping_Factory.create('apic');
            [Grid, time_apic] = mapping.particle_to_grid(Grid, Particle);
            time_apic = toc;
            
            fprintf('标准映射时间: %.4f s\n', time_standard);
            fprintf('APIC映射时间: %.4f s\n', time_apic);
        end
    end
end
```

## 故障排除

### 1. 常见问题

#### 工厂创建失败
**症状**: `FactoryError: 不支持的类型`
**解决**:
```matlab
% 检查支持的类型
types = FactoryName.get_supported_types();
fprintf('支持的类型: %s\n', strjoin(types, ', '));

% 使用正确的类型名称
obj = FactoryName.create('explicit');  % 正确
```

#### 内存不足
**症状**: `Out of memory`
**解决**:
```matlab
% 减少网格密度
grid_size = [1.0, 1.0];  % 从 [0.5, 0.5] 增大

% 减少质点数量
particles_per_cell = 2;  % 从 4 减少

% 使用更高效的数据格式
output_format = 'hdf5';  % 替代 'vtk'
```

#### 计算不收敛
**症状**: 模拟提前终止或数值爆炸
**解决**:
```matlab
% 减小时间步长
simulation.dtime = 1e-5;  % 从 1e-4 减小

% 启用CFL条件
simulation.enable_CFL = true;
simulation.CFL_number = 0.1;

% 使用更稳定的形函数
simulation.shape_function_type = 'gimp';  % 替代 'standard'
```

### 2. 调试技巧

#### 启用详细输出
```matlab
% 在模拟控制器中启用详细输出
simulation.verbose = true;
simulation.debug_mode = true;

% 设置检查点
checkpoint_interval = 100;
if mod(step, checkpoint_interval) == 0
    fprintf('步骤 %d: 时间 = %.6f, 能量 = %.6e\n', step, current_time, total_energy);
end
```

#### 可视化调试
```matlab
% 实时可视化
visualizer = VisualizerFactory.create('realtime');
visualizer.update_animation(Grid, Particle, step);

% 静态可视化
StaticVisualizer.show_initial_state(Grid, Particle);
StaticVisualizer.show_final_state(Grid, Particle);
```

#### 性能分析
```matlab
% 使用MATLAB性能分析器
profile on

% 运行模拟代码
Test_Beam();

profile off
profile viewer
```

## 扩展开发

### 1. 添加新的物理模型

#### 热-力耦合
```matlab
classdef ThermoMechanical_Model < Constitutive_Model_Base
    properties
        thermal_expansion
        specific_heat
        thermal_conductivity
    end
    
    methods
        function [mechanical_stress, heat_flux] = compute_coupled_response(obj, strain, temperature_gradient)
            % 实现热-力耦合本构关系
            mechanical_stress = obj.compute_stress(strain);
            heat_flux = -obj.thermal_conductivity * temperature_gradient;
        end
    end
end
```

#### 多孔介质
```matlab
classdef Porous_Media_Model < Constitutive_Model_Base
    properties
        porosity
        permeability
        fluid_density
    end
    
    methods
        function [solid_stress, fluid_pressure] = compute_porous_response(obj, solid_strain, fluid_flux)
            % 实现多孔介质本构关系
            solid_stress = obj.compute_stress(solid_strain);
            fluid_pressure = -obj.permeability * fluid_flux;
        end
    end
end
```

### 2. 性能优化扩展

#### GPU加速
```mat