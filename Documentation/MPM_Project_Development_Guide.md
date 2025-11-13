
# MPM项目开发指南

## 概述

本指南提供MPM项目的完整开发流程，包括项目架构、问题诊断、代码修改和最佳实践。基于工厂模式重构后的项目结构。

## 项目架构

### 核心模块结构

```
MPM_Luo_MATLAB/
├── Core/                    # 核心计算模块
│   ├── MPM_Simulation.m     # 模拟控制器
│   ├── Grid_2D.m           # 网格类
│   └── Particle_2D.m       # 质点类
├── Solvers/                 # 求解器模块
│   └── MPM_Explicit_Solver_2D.m
├── Materials/               # 材料模型
│   ├── Constitutive_Model_Base.m
│   ├── Elastic_Model.m
│   ├── MohrCoulomb_Model.m
│   └── Constitutive_Model_Factory.m
├── DataIO/                  # 数据输入输出
│   ├── OutputManagerBase.m
│   ├── HDF5OutputManager.m
│   ├── VTKOutputManager.m
│   └── OutputManagerFactory.m
├── Visualization/           # 可视化模块
│   ├── VisualizerBase.m
│   ├── RealtimeAnimationManager.m
│   └── VisualizerFactory.m
├── Utilities/               # 工具模块
│   ├── FactoryBase.m        # 工厂基类
│   ├── FactoryError.m       # 工厂错误处理
│   ├── Mapping/             # 映射策略
│   ├── ShapeFunctions/      # 形状函数
│   └── Boundary/            # 边界条件
├── Config/                  # 配置管理
│   ├── DefaultConfig.m      # 默认配置基类
│   ├── BeamConfig.m         # 梁案例配置
│   ├── GranularConfig.m     # 颗粒柱坍塌配置
│   ├── SlopeConfig.m        # 边坡失稳配置
│   └── StripFootingConfig.m # 条形基础配置
├── Examples/                # 测试案例
│   ├── Beam/
│   ├── Granular/
│   ├── Slope/
│   ├── StripFooting/
│   └── SlopeAnalysis/
└── Documentation/           # 文档
```

### 工厂模式架构

项目采用统一的工厂模式设计：

- **FactoryBase** - 所有工厂的抽象基类
- **FactoryError** - 统一的错误处理
- **6个具体工厂**：求解器、映射、形状函数、本构模型、输出管理器、可视化器

## 问题诊断流程

### 1. 路径设置检查

```matlab
% 检查路径设置
setup_paths();
fprintf('路径设置完成\n');

% 验证关键文件存在
check_files = {
    'Core/MPM_Simulation.m',
    'Solvers/MPM_Explicit_Solver_2D.m',
    'Materials/Constitutive_Model_Factory.m',
    'DataIO/OutputManagerFactory.m',
    'Visualization/VisualizerFactory.m'
};

for i = 1:length(check_files)
    if exist(check_files{i}, 'file')
        fprintf('✓ %s\n', check_files{i});
    else
        fprintf('✗ %s\n', check_files{i});
    end
end
```

### 2. 工厂功能验证

```matlab
% 验证所有工厂功能
factories = {
    'Solver_Factory',
    'Mapping_Factory', 
    'ShapeFunction_Factory',
    'Constitutive_Model_Factory',
    'OutputManagerFactory',
    'VisualizerFactory'
};

for i = 1:length(factories)
    try
        FactoryBase.display_all_types(factories{i});
        fprintf('✓ %s 验证通过\n', factories{i});
    catch ME
        fprintf('✗ %s 验证失败: %s\n', factories{i}, ME.message);
    end
end
```

### 3. 输出目录结构检查

```matlab
% 检查输出目录结构
OutputManager.create_standard_structure();
OutputManager.display_output_structure();
```

## 代码修改流程

### 1. 添加新的求解器类型

**步骤1：创建求解器类**
```matlab
% 在 Solvers/ 目录下创建新求解器
classdef New_Solver < MPM_Solver_Base
    methods
        function obj = solve(obj, Grid, Particle)
            % 实现新的求解算法
        end
    end
end
```

**步骤2：更新求解器工厂**
```matlab
% 在 Solver_Factory.m 中添加新类型
case 'new_solver'
    if ~Solver_Factory.is_type_supported('new_solver')
        FactoryError.throw_unsupported_type_error('new_solver', 'Solver_Factory');
    end
    obj = New_Solver();
```

**步骤3：添加类型信息**
```matlab
% 在 get_type_info 方法中添加
case 'new_solver'
    type_info = struct(...
        'description', '新的求解器算法', ...
        'algorithm', '新算法', ...
        'stability', '稳定', ...
        'accuracy', '高精度', ...
        'implementation', '已实现');
```

### 2. 添加新的材料模型

**步骤1：创建材料类**
```matlab
classdef New_Material_Model < Constitutive_Model_Base
    properties
        % 新材料参数
    end
    
    methods
        function stress = compute_stress(obj, strain, strain_rate)
            % 实现新材料本构关系
        end
    end
end
```

**步骤2：更新材料工厂**
```matlab
% 在 Constitutive_Model_Factory.m 中添加
case 'new_material'
    if ~Constitutive_Model_Factory.is_type_supported('new_material')
        FactoryError.throw_unsupported_type_error('new_material', 'Constitutive_Model_Factory');
    end
    obj = New_Material_Model();
```

### 3. 添加新的输出格式

**步骤1：创建输出管理器**
```matlab
classdef NewFormat_OutputManager < OutputManagerBase
    methods
        function save_data(obj, data, filename)
            % 实现新格式的数据保存
        end
    end
end
```

**步骤2：更新输出管理器工厂**
```matlab
% 在 OutputManagerFactory.m 中添加
case 'newformat'
    if ~OutputManagerFactory.is_type_supported('newformat')
        FactoryError.throw_unsupported_type_error('newformat', 'OutputManagerFactory');
    end
    obj = NewFormat_OutputManager();
```

## 工厂模式使用指南

### 统一接口

所有工厂都提供以下统一接口：

```matlab
% 创建对象
obj = FactoryName.create(type, config);

% 获取支持的类型
types = FactoryName.get_supported_types();

% 检查类型是否支持
is_supported = FactoryName.is_type_supported(type);

% 获取类型信息
info = FactoryName.get_type_info(type);

% 显示所有类型
FactoryName.display_all_types();
```

### 错误处理

使用统一的错误处理：

```matlab
try
    solver = Solver_Factory.create('explicit');
catch ME
    fprintf('创建求解器失败: %s\n', ME.message);
end
```

### 向后兼容性说明

**重要更新**：所有向后兼容方法已移除，请使用统一的工厂接口：

```matlab
% 正确用法（统一接口）
solver = Solver_Factory.create('explicit');
mapping = Mapping_Factory.create('standard');
shape_func = ShapeFunction_Factory.create('gimp');
constitutive_model = Constitutive_Model_Factory.create('elastic');
output_manager = OutputManagerFactory.create('hdf5', config);
visualizer = VisualizerFactory.create('static');

% 错误用法（已移除）
% solver = Solver_Factory.create_solver('explicit');  % 已弃用
% mapping = Mapping_Factory.create_mapping('standard');  % 已弃用
% visualizer = VisualizerFactory.create_visualizer('static');  % 已弃用
```

**注意**：所有已弃用的向后兼容方法已在工厂模式优化中移除，确保代码使用统一的工厂接口。

## 配置管理系统

### Config类结构

项目采用统一的配置管理系统：

```matlab
% 使用默认配置
config = DefaultConfig();

% 使用特定案例配置
beam_config = BeamConfig('beam_length', 18.0, 'beam_height', 4.0);
granular_config = GranularConfig('column_width', 0.2, 'column_height', 0.1);
slope_config = SlopeConfig('slope_height', 10, 'friction_angle', 20);
footing_config = StripFootingConfig('footing_width', 1, 'penetration_velocity', -0.01);

% 显示配置信息
config.display_config();

% 验证配置
[is_valid, issues] = config.validate_config();
```

### 配置验证

所有Config类都包含完整的参数验证：

```matlab
% 验证配置参数
[is_valid, issues] = config.validate_config();
if ~is_valid
    error('配置验证失败: %s', strjoin(issues, '; '));
end
```

## 性能优化建议

### 1. 计算性能

- **向量化操作**：避免循环，使用MATLAB向量化
- **预分配内存**：预先分配数组大小
- **稀疏矩阵**：在适当场景使用稀疏矩阵

### 2. 内存管理

- **批量处理**：减少频繁的I/O操作
- **数据压缩**：对输出数据进行压缩
- **清理临时变量**：及时清理不再使用的变量

### 3. 并行计算

```matlab
% 使用parfor进行并行计算
if license('test', 'Distrib_Computing_Toolbox')
    parfor i = 1:n
        % 并行计算任务
    end
end
```

## 调试技巧

### 1. 逐步调试

```matlab
% 启用详细输出
simulation.verbose = true;

% 设置检查点
checkpoint_interval = 100;
if mod(step, checkpoint_interval) == 0
    fprintf('步骤 %d: 能量 = %.6e\n', step, total_energy);
    save(sprintf('checkpoint_%d.mat', step));
end
```

### 2. 可视化调试

```matlab
% 实时可视化
visualizer = VisualizerFactory.create('realtime', config);
visualizer.update_animation(Grid, Particle, step);

% 静态可视化
StaticVisualizer.show_initial_state(Grid, Particle);
```

### 3. 性能分析

```matlab
% 使用MATLAB性能分析器
profile on
% 运行模拟代码
profile off
profile viewer
```

## 测试策略

### 1. 单元测试

```matlab
% 工厂功能测试
function test_factory_creation()
    solver = Solver_Factory.create('explicit');
    assert(isa(solver, 'MPM_Explicit_Solver_2D'));
end

% 材料模型测试
function test_material_stress()
    material = Constitutive_Model_Factory.create('elastic');
    stress = material.compute_stress(zeros(3,3), zeros(3,3));
    assert(all(size(stress) == [3,3]));
end
```

### 2. 集成测试

```matlab
% 完整模拟测试
function test_complete_simulation()
    setup_paths();
    
    % 创建简单测试案例
    Grid = Grid_2D([1,1], [0,10,0,10]);
    Particle = Particle_2D();
    Particle = Particle.generate_particles_in_region([0,5,0,5], [1,1], 4);
    
    % 运行短时间模拟
    simulation = MPM_Simulation();
    simulation.dtime = 1e-3;
    simulation.target_total_time = 0.1;
    
    [simulation, Grid, Particle] = simulation.solve(Grid, Particle);
    
    % 验证结果
    assert(simulation.current_time > 0);
end
```

### 3. 回归测试

```matlab
% 与已知结果比较
function test_regression()
    % 运行标准测试案例
    Test_Beam_New();
    
    % 比较输出结果与基准
    expected_displacement = load('benchmark_displacement.mat');
    actual_displacement = load('output/beam/displacement.mat');
    
    relative_error = norm(actual_displacement - expected_displacement) / norm(expected_displacement);
    assert(relative_error < 0.01); % 1%误差容忍
end
```

## 版本控制最佳实践

### 1. 提交信息规范

```
feat: 添加新的求解器算法
fix: 修复边界条件计算错误
docs: 更新开发指南文档
refactor: 重构工厂模式接口
test: 添加材料模型单元测试
```

### 2. 分支策略

- `main` - 稳定版本
- `develop` - 开发分支  
- `feature/xxx` - 功能分支
- `hotfix/xxx` - 紧急修复分支

### 3. 代码审查要点

- 工厂接口一致性
- 错误处理完整性
- 性能影响评估
- 向后兼容性
- 文档更新

## 常见问题解决

### 1. 工厂创建失败

**症状**：`FactoryError: 不支持的类型` 或 `未定义的函数或变量`
**解决**：
```matlab
% 检查支持的类型
types = FactoryName.get_supported_types();
fprintf('支持的类型: %s\n', strjoin(types, ', '));

% 使用正确的类型名称
obj = FactoryName.create('explicit'); % 正确
obj = FactoryName.create('Explicit'); % 错误 - 大小写敏感

% 检查是否使用了已弃用的方法
% obj = FactoryName.create_solver('explicit');  % 错误 - 已弃用方法
% obj = FactoryName.create('explicit');         % 正确 - 统一接口
```

### 2. 已弃用方法调用错误

**症状**：`未定义的函数或变量 'FactoryName.create_xxx'`
**解决**：
```matlab
% 更新为统一工厂接口
% 旧代码（已弃用）：
% solver = Solver_Factory.create_solver('explicit');
% mapping = Mapping_Factory.create_mapping('standard');
% visualizer = VisualizerFactory.create_visualizer('static');

% 新代码（推荐）：
solver = Solver_Factory.create('explicit');
mapping = Mapping_Factory.create('standard');
visualizer = VisualizerFactory.create('static');

% 批量更新所有工厂调用
% 使用搜索工具查找并替换已弃用的方法调用
```

### 3. 内存不足

**症状**：`Out of memory`
**解决**：
```matlab
% 减少网格密度
grid_size = [2, 2]; % 从 [1,1] 改为 [2,2]

% 减少质点数量
particles_per_cell = 2; % 从 4 改为 2

% 关闭详细输出
simulation.verbose = false;

% 使用更高效的数据格式
simulation.output_format = 'hdf5'; % 替代 'vtk'
```

### 4. 计算不收敛

**症状**：模拟提前终止或数值爆炸
**解决**：
```matlab
% 减小时间步长
simulation.dtime = 1e-5; % 从 1e-4 减小

% 启用CFL条件
simulation.enable_CFL = true;
simulation.CFL_number = 0.1;

% 使用更稳定的映射方法
simulation.mapping_type = 'apic'; % 替代 'standard'

% 添加数值阻尼
simulation.damping_coefficient = 0.01;
```

## 扩展开发建议

### 1. 添加新的物理模型

- 流体-结构耦合
- 热-力耦合
- 多孔介质
- 断裂力学

### 2. 性能优化方向

- GPU加速计算
- 多级网格方法
- 自适应时间步长
- 并行算法优化

### 3. 可视化增强

- 3D可视化支持
- 实时数据流
- 交互式分析
- 虚拟现实集成

## 工厂模式优化成果

### 已完成的工作

1. **统一工厂架构**
   - 创建 FactoryBase.m - 所有工厂的抽象基类
   - 创建 FactoryError.m - 统一的错误处理机制
   - 标准化所有工厂的接口和常量定义

2. **重构所有工厂类**
   - Solver_Factory - 移除冗余求解器类型，统一接口
   - Mapping_Factory - 统一映射策略接口
   - ShapeFunction_Factory - 统一形状函数接口
   - Constitutive_Model_Factory - 统一本构模型接口
   - OutputManagerFactory - 统一输出管理器接口
   - VisualizerFactory - 统一可视化接口

3. **基础设施完善**
   - 创建 Mapping_Base.m - 映射策略基类
   - 重构 Standard_Mapping.m 和 APIC_Mapping.m 继承基类
   - 创建 ConfigManager.m - 配置参数管理
   - 创建 ErrorHandler.m - 统一错误处理

4. **代码清理**
   - 删除所有已弃用的向后兼容方法
   - 更新所有调用工厂的代码使用统一接口
   - 确保项目代码一致性

5. **文档完善**
   - 创建工厂模式使用指南
   - 创建新建案例文件指南
   - 提供文件夹架构优化建议
   - 更新开发指南

### 使用建议

- **新开发**：使用统一的工厂接口 `FactoryName.create(type, config)`
- **维护**：参考工厂模式使用指南进行扩展
- **问题排查**：使用工厂验证工具检查类型支持

## 参考文献

### 主要参考书籍
**The Material Point Method: Theory, Implementations and Applications**
*Vinh Phu Nguyen, Alban de Vaucorbeil, Stephane