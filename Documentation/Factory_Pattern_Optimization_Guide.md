# 工厂模式优化指南

## 概述

本文档基于对MPM项目中6个工厂类的深入分析，提出了系统化的工厂模式优化方案，旨在消除重复代码、统一接口标准、提高代码复用性。

## 当前工厂类分析

### 现有工厂类列表

| 工厂类 | 文件路径 | 主要问题 |
|--------|----------|----------|
| [`Constitutive_Model_Factory`](Materials/Constitutive_Model_Factory.m) | `Materials/Constitutive_Model_Factory.m` | 接口不一致，验证方法重复 |
| [`ShapeFunction_Factory`](Utilities/ShapeFunctions/ShapeFunction_Factory.m) | `Utilities/ShapeFunctions/ShapeFunction_Factory.m` | 信息显示功能重复 |
| [`Mapping_Factory`](Utilities/Mapping/Mapping_Factory.m) | `Utilities/Mapping/Mapping_Factory.m` | 信息显示功能重复 |
| [`Solver_Factory`](Solvers/Solver_Factory.m) | `Solvers/Solver_Factory.m` | **功能冗余** - 三种求解器指向同一实现 |
| [`OutputManagerFactory`](DataIO/OutputManagerFactory.m) | `DataIO/OutputManagerFactory.m` | 配置参数处理不一致 |
| [`VisualizerFactory`](Visualization/VisualizerFactory.m) | `Visualization/VisualizerFactory.m` | 初始化逻辑复杂 |

## 主要问题识别

### 1. 求解器工厂冗余

**问题描述**:
在 [`Solver_Factory.m`](Solvers/Solver_Factory.m:40-46) 中，三种不同的求解器类型都指向同一个实现：

```matlab
case Solver_Factory.EXPLICIT
    solver_func = @MPM_Explicit_Solver_2D;
case Solver_Factory.MUSL
    solver_func = @MPM_Explicit_Solver_2D; % 冗余
case Solver_Factory.USL
    solver_func = @MPM_Explicit_Solver_2D; % 冗余
```

**优化方案**:
```matlab
% 方案1: 简化求解器类型
case Solver_Factory.EXPLICIT
    solver_func = @MPM_Explicit_Solver_2D;
case {Solver_Factory.MUSL, Solver_Factory.USL}
    warning('求解器类型 %s 当前使用显式求解器', solver_type);
    solver_func = @MPM_Explicit_Solver_2D;

% 方案2: 实现真正的不同求解器
case Solver_Factory.EXPLICIT
    solver_func = @MPM_Explicit_Solver_2D;
case Solver_Factory.MUSL
    solver_func = @MPM_MUSL_Solver_2D; % 需要实现
case Solver_Factory.USL
    solver_func = @MPM_USL_Solver_2D; % 需要实现
```

### 2. 映射策略重复代码

**问题描述**:
[`Standard_Mapping.m`](Utilities/Mapping/Standard_Mapping.m:16) 和 [`APIC_Mapping.m`](Utilities/Mapping/APIC_Mapping.m:17) 中完全相同的边界检查方法：

```matlab
% 两个类中完全相同的check_node_validity方法
function [is_valid, index_whole] = check_node_validity(Grid, base, offset)
```

**优化方案**:
创建映射基类 [`Mapping_Base.m`](Utilities/Mapping/Mapping_Base.m):

```matlab
classdef Mapping_Base
    methods (Static)
        function [is_valid, index_whole] = check_node_validity(Grid, base, offset)
            % 统一的边界检查方法
            index = base + offset;
            if all(index >= 0) && index(1) <= Grid.gridnum_x && index(2) <= Grid.gridnum_y
                index_whole = index(1) * (Grid.gridnum_y + 1) + index(2) + 1;
                if index_whole <= Grid.grid_node_num
                    is_valid = true;
                    return;
                end
            end
            is_valid = false;
            index_whole = 0;
        end
    end
    
    methods (Abstract)
        [Grid, performance_time] = particle_to_grid(obj, Grid, Particle, ...)
        [Particle, performance_time] = grid_to_particle(obj, Grid, Particle, ...)
    end
end
```

### 3. 工厂接口不一致

**问题描述**:
各工厂类的创建方法、验证方法、信息查询方法命名和接口不统一。

| 工厂类 | 创建方法 | 验证方法 | 信息查询方法 |
|--------|----------|----------|--------------|
| `Constitutive_Model_Factory` | `create_model()` | `validate_material_parameters()` | `get_parameter_descriptions()` |
| `ShapeFunction_Factory` | `create()` | `validate_shape_type()` | `get_shape_info()` |
| `Mapping_Factory` | `create_mapping()` | `validate_mapping_type()` | `get_mapping_info()` |
| `Solver_Factory` | `create_solver()` | `validate_solver_type()` | `get_solver_info()` |
| `OutputManagerFactory` | `create_output_manager()` | `validate_type()` | 无 |
| `VisualizerFactory` | `create_visualizer()` | `is_type_supported()` | 无 |

**优化方案**:
创建统一的工厂基类 [`FactoryBase.m`](Utilities/FactoryBase.m):

```matlab
classdef FactoryBase
    methods (Static, Abstract)
        % 统一创建方法
        obj = create(type, varargin)
        
        % 统一验证方法
        is_valid = is_type_supported(type)
        
        % 统一支持类型查询
        types = get_supported_types()
        
        % 统一信息查询
        info = get_type_info(type)
    end
    
    methods (Static)
        % 通用显示方法
        function display_all_types()
            types = obj.get_supported_types();
            for i = 1:length(types)
                info = obj.get_type_info(types{i});
                fprintf('%d. %s - %s\n', i, info.type_name, info.description);
            end
        end
        
        % 通用验证方法
        function is_valid = validate_type(type)
            types = obj.get_supported_types();
            is_valid = any(strcmp(type, types));
        end
    end
end
```

### 4. 信息显示功能重复

**问题描述**:
多个工厂类都有类似的显示方法：

- [`ShapeFunction_Factory.display_all_shapes()`](Utilities/ShapeFunctions/ShapeFunction_Factory.m:137)
- [`Mapping_Factory.display_all_mappings()`](Utilities/Mapping/Mapping_Factory.m:114)  
- [`Solver_Factory.display_all_solvers()`](Solvers/Solver_Factory.m:133)

**优化方案**:
在工厂基类中提供统一的显示方法，各具体工厂类只需实现信息查询方法。

### 5. 配置参数处理不一致

**问题描述**:
- [`OutputManagerFactory`](DataIO/OutputManagerFactory.m:22) 和 [`VisualizerFactory`](Visualization/VisualizerFactory.m:14) 接受配置参数
- 其他工厂类不接受配置参数
- 配置参数格式和内容没有统一标准

**优化方案**:
```matlab
% 统一的配置结构体
config = struct(...
    'param1', value1, ...
    'param2', value2, ...
    'verbose', true, ...  % 统一verbose参数
    'validation', true    % 统一验证开关
);

% 所有工厂类统一使用
obj = Factory.create(type, config);
```

## 实施计划

### 阶段1: 创建基础设施 (1周)

1. **创建工厂基类**
   - [`FactoryBase.m`](Utilities/FactoryBase.m)
   - 包含通用验证、信息查询、显示方法

2. **创建映射基类**
   - [`Mapping_Base.m`](Utilities/Mapping/Mapping_Base.m)
   - 包含公共边界检查方法

3. **创建错误处理工具**
   - [`FactoryError.m`](Utilities/FactoryError.m)
   - 统一的错误消息和异常处理

### 阶段2: 重构现有工厂 (2周)

1. **重构求解器工厂**
   - 移除冗余的求解器类型
   - 继承工厂基类

2. **重构映射类**
   - 继承映射基类
   - 移除重复的边界检查代码

3. **统一所有工厂接口**
   - 统一创建方法命名
   - 统一验证方法命名
   - 统一信息查询方法

### 阶段3: 优化和测试 (1周)

1. **更新调用代码**
   - 更新所有使用工厂的代码
   - 确保向后兼容性

2. **添加单元测试**
   - 工厂创建功能测试
   - 类型验证测试
   - 错误处理测试

3. **性能测试**
   - 比较优化前后的性能
   - 验证代码复用效果

## 预期收益

### 代码质量提升
- **重复代码减少**: 30-40%
- **接口标准化**: 100%统一
- **维护性提升**: 显著改善

### 功能增强
- **统一的错误处理**: 一致的错误消息格式
- **完整的信息查询**: 所有工厂支持类型信息查询
- **灵活的扩展机制**: 便于添加新类型

### 开发效率提升
- **一致的开发模式**: 所有工厂遵循相同模式
- **减少学习成本**: 统一的接口文档
- **更好的调试支持**: 统一的错误处理

## 具体实施示例

### 重构后的求解器工厂
```matlab
classdef Solver_Factory < FactoryBase
    properties (Constant)
        EXPLICIT = 'explicit';
        % 移除冗余的MUSL和USL类型
    end
    
    methods (Static)
        function solver_func = create(type, config)
            % 统一创建接口
            if nargin < 2
                config = struct();
            end
            
            switch type
                case Solver_Factory.EXPLICIT
                    solver_func = @MPM_Explicit_Solver_2D;
                otherwise
                    FactoryError.throw_unsupported_type('Solver_Factory', type);
            end
        end
        
        function types = get_supported_types()
            % 统一支持类型查询
            types = {Solver_Factory.EXPLICIT};
        end
        
        function info = get_type_info(type)
            % 统一信息查询
            switch type
                case Solver_Factory.EXPLICIT
                    info = struct(...
                        'type_name', Solver_Factory.EXPLICIT, ...
                        'description', '显式求解器 (MUSL算法)', ...
                        'algorithm', 'MUSL', ...
                        'stability', '条件稳定' ...
                    );
                otherwise
                    FactoryError.throw_unsupported_type('Solver_Factory', type);
            end
        end
    end
end
```

### 重构后的映射基类使用
```matlab
classdef Standard_Mapping < Mapping_Base
    methods
        function [Grid, performance_time] = particle_to_grid(obj, Grid, Particle, ...)
            % 使用基类的边界检查方法
            [is_valid, index_whole] = Mapping_Base.check_node_validity(Grid, base, offset);
            % ... 其他实现保持不变
        end
    end
end
```

## 结论

通过系统化的工厂模式优化，MPM项目将实现更高的代码质量、更好的可维护性和更强的可扩展性。建议按照本指南的实施计划分阶段进行重构，确保优化过程的平稳和成功。