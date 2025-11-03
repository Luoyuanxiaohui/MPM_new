# MPM物质点法模拟系统

## 项目简介
本项目是一个基于MATLAB的MPM（物质点法）模拟系统，实现了完整的物质点法求解框架，支持多种形函数和映射策略。本项目参考了经典的MPM理论和最新的研究成果。

## 参考文献

### 主要参考书籍
**The Material Point Method: Theory, Implementations and Applications**
*Vinh Phu Nguyen, Alban de Vaucorbeil, Stephane Bordas*
Springer, 2023, Scientific Computation Series

**书籍概述：**
本书提供了物质点法(MPM)及其变体的基本理论、实际实现以及核心和新兴应用的介绍。MPM通过将材料表示为覆盖在背景网格上的一组质点，结合了有限元分析(FEM)和无网格方法的优点，背景网格作为计算草稿纸。

本书展示了MPM如何在不要求过于复杂实现的情况下，实现对各种材料行为的鲁棒、准确和高效模拟。MPM及其变体已被证明在模拟大量高变形和复杂工程问题方面是成功的，例如泡沫致密化、海冰动力学、滑坡和能量装置爆炸等，并且最近在电影工业中找到了应用。

### 相关研究论文
**Xi-Wen Zhou, Yin-Fu Jin, Kai-Yuan He, Zhen-Yu Yin,**
*An improved explicit MPM formulation and its coupling scheme with FEM,*
Computer Methods in Applied Mechanics and Engineering,
Volume 436, 2025, 117734,
https://doi.org/10.1016/j.cma.2025.117734

**论文摘要：**
在物质点法(MPM)及其与有限元法(FEM-MPM)的耦合中，准确施加边界条件和接触约束是具有挑战性的，特别是在处理复杂几何形状和材料边界与计算网格不对齐的情况下。为了解决这些问题，开发了一种基于质点位置的改进显式罚函数公式，以有效施加MPM和FEM-MPM耦合中的Dirichlet边界条件和绑定接触约束。具体而言，引入了边界参考点和绑定参考点的概念，分别离散化与Dirichlet边界条件和绑定接触约束相关的罚项。这些方法易于实现，非常适合显式计算框架。设计了无量纲罚因子选择方案，以避免过度调整并最小化稳定时间步长的减小。此外，接触力被表述为保守力场，确保MPM-刚体和FEM-MPM碰撞过程中的能量守恒，从而提高了数值性能。此外，Dirichlet边界条件和接触约束在质点上离散化，提高了与复杂几何形状的兼容性。所提出的显式计算框架在更新拉格朗日和总拉格朗日公式中都很容易实现，拓宽了其在各种工程问题中的适用性。最后，通过一系列数值实验证明了所提出方法的鲁棒性、准确性和效率，展示了不规则边界条件的精确实现、接触力的准确计算以及良好的能量守恒。

**关键词：** 物质点法；不规则Dirichlet边界条件；接触；显式罚函数法；FEM-MPM耦合

## 系统架构

### 核心模块
- **Core/**: 核心模拟类 (MPM_Simulation, Grid_2D, Particle_2D)
- **Solvers/**: 求解器实现 (显式求解器)
- **Materials/**: 材料模型 (弹性、弹塑性)
- **Utilities/**: 工具类
  - **ShapeFunctions/**: 形函数系统
  - **Mapping/**: 映射策略
  - **Boundary/**: 边界条件

### 工厂模式设计
- ✅ **求解器工厂**: 统一管理求解器创建
- ✅ **映射工厂**: 统一管理映射策略创建  
- ✅ **形函数工厂**: 统一管理形函数创建
- ✅ **材料工厂**: 统一管理材料模型创建

## 形函数系统重构说明

### 坐标系统转换
本项目基于参考代码重构了形函数系统，采用统一的坐标转换策略：

**当前系统坐标定义：**
- `base_all = floor(Xp_all - 0.5)` - 基坐标
- `fx_all = Xp_all - base_all` - 归一化坐标，范围 [0, 1]

**参考代码坐标系统：**
- `base = ceil(Xp - 0.5)` - 基坐标  
- `fx = Xp - base + 1.0` - 归一化坐标，范围 [1, 2]

**关键转换公式：**
- `fx_reference = fx_current + 1.0`

### 支持的形函数类型

#### 4节点形函数 (偏移范围 [1, 2])
- `standard` - 标准线性形函数 (Q4形函数)
- `bspline_linear` - 线性B样条形函数

#### 9节点形函数 (偏移范围 [1, 3])  
- `bspline_quadratic` - 二次B样条形函数
- `gimp` - GIMP形函数 (广义插值物质点法)

## 使用方法

### 基本配置
```matlab
% 创建模拟控制器
simulation = MPM_Simulation();
simulation.dtime = 1e-4;
simulation.gravity = [0, -9.8];

% 配置求解器和映射
simulation.solver_type = 'explicit';
simulation.mapping_type = 'standard';  % 或 'apic'
simulation.shape_function_type = 'bspline_quadratic';  % 形函数类型

% 运行模拟
[simulation, Grid, Particle] = simulation.solve(Grid, Particle, config);
```

### 形函数配置示例
```matlab
% 使用标准线性形函数
simulation.shape_function_type = 'standard';

% 使用线性B样条形函数  
simulation.shape_function_type = 'bspline_linear';

% 使用二次B样条形函数
simulation.shape_function_type = 'bspline_quadratic';

% 使用GIMP形函数
simulation.shape_function_type = 'gimp';
```

### 映射策略配置
```matlab
% 标准MPM映射 (PIC/MUSL算法)
simulation.mapping_type = 'standard';

% APIC映射 (仿射粒子动力学)
simulation.mapping_type = 'apic';
```

## 项目结构
```
MPM_Simulation/
├── Core/                    # 核心类
│   ├── MPM_Simulation.m     # 模拟控制器
│   ├── Grid_2D.m           # 网格类
│   └── Particle_2D.m       # 质点类
├── Solvers/                 # 求解器
│   ├── MPM_Explicit_Solver_2D.m
│   ├── MPM_Solve_Momentum.m
│   └── Solver_Factory.m
├── Materials/              # 材料模型
│   ├── Constitutive_Model_Base.m
│   ├── Constitutive_Model_Factory.m
│   ├── Elastic_Model.m
│   └── Elastoplastic_Model.m
├── Utilities/              # 工具类
│   ├── ShapeFunctions/     # 形函数系统
│   │   ├── ShapeFunction_Base.m
│   │   ├── ShapeFunction_Factory.m
│   │   ├── Standard_ShapeFunction.m
│   │   ├── BsplineLinear_ShapeFunction.m
│   │   ├── BsplineQuadratic_ShapeFunction.m
│   │   └── GIMP_ShapeFunction.m
│   ├── Mapping/            # 映射策略
│   │   ├── Mapping_Factory.m
│   │   ├── Standard_Mapping.m
│   │   └── APIC_Mapping.m
│   └── Boundary/           # 边界条件
│       └── Boundary_Conditions.m
├── Example/                # 示例
│   └── Test_Beam_New.m
├── PostProcessing/         # 后处理
│   └── PostProcess_Beam.m
└── Visualization/          # 可视化
    └── Visualizer.m
```

## 技术特点

1. **模块化设计**: 各功能模块独立，便于维护和扩展
2. **工厂模式**: 统一的创建接口，支持灵活配置
3. **坐标系统兼容**: 基于参考代码重构，确保计算精度
4. **多种形函数支持**: 从线性到高阶形函数，满足不同精度需求
5. **完整MPM流程**: 包含质点到网格、网格更新、网格到质点的完整流程

## 运行要求
- MATLAB R2020a 或更高版本
- 推荐使用支持MATLAB的图形界面进行可视化
