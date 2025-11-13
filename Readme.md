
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

### 投影方案参考文献
**A generalized projection algorithm for overcoming volumetric locking in explicit material point method**
*Kai-Yuan He, Yin-Fu Jin, Xi-Wen Zhou, Zhen-Yu Yin, Xiangsheng Chen*
Computers and Geotechnics, Volume 176, 2025, 107391
https://doi.org/10.1016/j.compgeo.2025.107391

**论文摘要：**
物质点法(MPM)在模拟近似不可压缩材料时经常遇到体积锁定问题，这主要是由于不适当的离散化策略造成的。例如，低阶网格与大量质点（用于提高积分精度）的组合导致积分点与网格自由度不匹配，从而产生过约束系统。现有的缓解方法通常受到特定材料模型的限制，仅适用于某些MPM公式，或者需要对当前MPM算法进行重大修改。为了解决这个问题，本研究提出了一种广义投影算法，在显式MPM中表现优异。所提出的算法仅需对原始MPM公式进行最小修改，通过引入额外的稀疏投影网格并在该网格上执行质点体积应变的映射和重映射校正。投影过程对基函数的选择（即使用的MPM版本）没有限制，并且对于不同的材料模型，只需要提取和投影体积应变分量。所提出的方法不仅适用于任何形式的MPM，还适用于各种材料模型，包括小变形、有限变形和弱可压缩流体。与之前的标准MPM相比，由网格投影引起的计算成本轻微增加是可以接受的。通过一系列基准示例研究了投影算法的准确性，并讨论了投影网格的最优配置。此外，还深入研究了计算效率和广泛适用性等方面。所有结果都表明，所提出的方法可以在不可压缩材料模拟中预测准确的位移和应力场，证实了所提出的MPM方法有效缓解了体积锁定。

**关键词：** 物质点法；体积锁定；不可压缩材料；投影网格；小变形；有限变形；流体

### 案例设置参考文献
**An implicit locking-free B-spline Material Point Method for large strain geotechnical modelling**
*Mian Xie, Pedro Navas, Susana López-Querol*
International Journal for Numerical and Analytical Methods in Geomechanics, Volume 47, Issue 13, 2023
https://doi.org/10.1002/nag.3599

**论文摘要：**
物质点法(MPM)在大变形岩土工程问题的数值模拟中引起了广泛关注。MPM的流行主要是因为其公式与有限元法具有显著的相似性。在MPM中，迭代点可以独立于网格移动，从而能够解决大变形问题。然而，正因为如此，原始MPM公式遭受了众所周知的单元穿越噪声和体积锁定不稳定性，导致强烈的应力场振荡。本文提出了一种新颖的隐式无锁定B样条MPM，将应力振荡控制在可忽略的水平。一种新颖但非常直接的B样条形函数实现过程，避免了复杂的质点搜索算法，提供了从原始MPM到这种鲁棒B样条MPM的无缝转换，旨在模拟大应变岩土工程问题。新提出的体积锁定缓解策略也非常容易实现，这有助于本研究的可重复性。所提出的方法通过三个数值研究进行了验证：颗粒柱坍塌实验、边坡破坏和大贯入基础。所提出的数值方法与文献中报道的实验和先前的数值研究吻合良好。此外，这些数值示例表明，所提出的方法比其他可用方法提供了更显著的应力场。

**关键词：** 物质点法；B样条形函数；体积锁定；大变形；岩土工程

### 相关研究论文
**Xi-Wen Zhou, Yin-Fu Jin, Kai-Yuan He, Zhen-Yu Yin,**
*An improved explicit MPM formulation and its coupling scheme with FEM,*
Computer Methods in Applied Mechanics and Engineering,
Volume 436, 2025, 117734,
https://doi.org/10.1016/j.cma.2025.117734

**论文摘要：**
在物质点法(MPM)及其与有限元法(FEM-MPM)的耦合中，准确施加边界条件和接触约束是具有挑战性的，特别是在处理复杂几何形状和材料边界与计算网格不对齐的情况下。为了解决这些问题，开发了一种基于质点位置的改进显式罚函数公式，以有效施加MPM和FEM-MPM耦合中的Dirichlet边界条件和绑定接触约束。具体而言，引入了边界参考点和绑定参考点的概念，分别离散化与Dirichlet边界条件和绑定接触约束相关的罚项。这些方法易于实现，非常适合显式计算框架。设计了无量纲罚因子选择方案，以避免过度调整并最小化稳定时间步长的减小。此外，接触力被表述为保守力场，确保MPM-刚体和FEM-MPM碰撞过程中的能量守恒，从而提高了数值性能。此外，Dirichlet边界条件和接触约束在质点上离散化，提高了与复杂几何形状的兼容性。所提出的显式计算框架在更新拉格朗日和总拉格朗日公式中都很容易实现，拓宽了其在各种工程问题中的适用性。最后，通过一系列数值实验证明了所提出方法的鲁棒性、准确性和效率，展示了不规则边界条件的精确实现、接触力的准确计算以及良好的能量守恒。

**关键词：** 物质点法；不规则Dirichlet边界条件；接触；显式罚函数法；FEM-MPM耦合

## 快速开始

### 运行示例
```matlab
% 运行梁模型测试
Test_Beam();

% 运行颗粒柱坍塌测试
Test_Granular_Column_Collapse();

% 运行边坡失稳测试
Test_Slope_Instability();

% 运行条形基础测试
Test_Strip_Footing();
```

### 使用Config配置的示例
```matlab
% 运行使用Config配置的梁模型测试
Test_Beam_WithConfig();
```

### 验证工具
- **形函数测试**: [`Test_ShapeFunctions.m`](Tests/UnitTests/Test_ShapeFunctions.m) - 验证所有形函数实现
- **FEM对比**: [`Compare_FEM_MPM.m`](PostProcessing/Beam/Compare_FEM_MPM.m) - 与有限元结果对比
- **性能分析**: 内置性能统计和优化建议

## 系统架构

### 核心模块
- **Core/**: 核心模拟类 (MPM_Simulation, Grid_2D, Particle_2D)
- **Solvers/**: 求解器实现 (显式求解器)
- **Materials/**: 材料模型 (弹性、弹塑性)
- **Utilities/**: 工具类
  - **ShapeFunctions/**: 形函数系统
  - **Mapping/**: 映射策略
  - **Boundary/**: 边界条件
- **Config/**: 配置管理
  - **DefaultConfig.m**: 默认配置基类
  - **BeamConfig.m**: 梁案例配置
  - **GranularConfig.m**: 颗粒柱坍塌配置
  - **SlopeConfig.m**: 边坡失稳配置
  - **StripFootingConfig.m**: 条形基础配置

### 工厂模式设计
- ✅ **求解器工厂**: 统一管理求解器创建
- ✅ **映射工厂**: 统一管理映射策略创建  
- ✅ **形函数工厂**: 统一管理形函数创建
- ✅ **材料工厂**: 统一管理材料模型创建
- ✅ **输出管理器工厂**: 统一管理输出格式
- ✅ **可视化工厂**: 统一管理可视化类型

## 形函数系统

### 支持的形函数类型

#### 4节点形函数 (偏移范围 [1, 2])
- `standard` - 标准线性形函数 (Q4形函数)
- `bspline_linear` - 线性B样条形函数

#### 9节点形函数 (偏移范围 [1, 3])  
- `bspline_quadratic` - 二次B样条形函数
- `gimp` - GIMP形函数 (广义插值物质点法)

### 形函数验证结果
所有形函数均已通过严格测试：
- ✅ **权重归一化**: 所有节点权重和=1.0
- ✅ **梯度连续性**: 梯度计算正确连续
- ✅ **坐标转换**: 与参考代码一致

## 投影方案

### 体积锁定解决方案
本项目实现了HE(2025)提出的广义投影算法，用于解决MPM中的体积锁定问题：

- **投影网格**: 使用比背景网格稀疏的投影网格（间距比2.0）
- **体积应变修正**: 在投影网格上平滑体积应变增量
- **通用性**: 适用于任何MPM版本和多种材料模型
- **最小修改**: 仅需对原始MPM公式进行最小修改

### 启用投影方案
```matlab
% 配置投影方案
projection_config.enabled = true;      % 启用投影方案
projection_config.gamma_ratio = 2.0;   % 投影网格间距比

% 创建投影方案对象
projection_scheme = ProjectionScheme(projection_config);
```

## 性能优化状态

### 当前性能瓶颈分析
根据性能报告，主要计算时间分布：
- **P2G映射**: 50.6% - 主要优化目标
- **G2P映射**: 32.1% - 内存访问优化
- **形函数计算**: 4.3% - 预计算优化

### 已实施的优化
- ✅ 向量化映射操作
- ✅ 预计算形函数权重
- ✅ 内存预分配优化
- ✅ 边界检查代码复用

### 计划优化
- 🔄 更高效的向量化P2G映射
- 🔄 G2P内存访问模式优化
- 🔄 形函数查找表预计算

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

### 使用Config配置
```matlab
% 创建配置对象
config = BeamConfig('beam_length', 18.0, 'beam_height', 4.0);

% 显示配置信息
config.display_config();

% 验证配置
[is_valid, issues] = config.validate_config();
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

## 验证与调试

### 形函数验证
运行形函数测试程序验证实现正确性：
```matlab
Test_ShapeFunctions();
```

### 性能分析
系统内置性能统计，包括：
- 各模块计算时间占比
- 内存使用分析
- 优化建议

### FEM对比验证
```matlab
Compare_FEM_MPM();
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
│   └── MohrCoulomb_Model.m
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
├── DataIO/                 # 数据输入输出
│   ├── OutputManagerBase.m
│   ├── OutputManagerFactory.m
│   ├── HDF5OutputManager.m
│   ├── VTKOutputManager.m
│   ├── JSONOutputManager.m
│   └── MATOutputManager.m
├── Config/                 # 配置管理
│   ├── DefaultConfig.m     # 默认配置基类
│   ├── BeamConfig.m        # 梁案例配置
│   ├── GranularConfig.m    # 颗粒柱坍塌配置
│   ├── SlopeConfig.m       # 边坡失稳配置
│   └── StripFootingConfig.m # 条形基础配置
├── Examples/               # 示例
│   ├── Beam/
│   │   ├── Test_Beam.m
│   │   ├── Test_Beam_WithConfig.m
│   │   └── Test_Beam_VTK.m
│   ├── Granular/
│   │   ├── Test_Granular_Column_Collapse.m
│   │   └── Test_Granular_Column_Collapse_VTK.m
│   ├── Slope/
│   │   ├── Test_Slope_Instability.m
│   │   ├── Test_Slope_Stability.m
│   │   └── Test_Slope_Instability_VTK.m
│   ├── StripFooting/
│   │   ├── Test_Strip_Footing.m
│   │   └── Test_Strip_Footing_VTK.m
│   └── SlopeAnalysis/
│       ├── LEM_Comparison.m
│       └── SRF_Analysis.m
├── PostProcessing/         # 后处理
│   ├── Beam/
│   │   ├── PostProcess_Beam.m
│   │   └── Compare_FEM_MPM.m
├── Visualization/          # 可视化
│   ├── PlotConfig.m
│   ├── VisualizerBase.m
│   ├── VisualizerFactory.m
│   ├── RealtimeAnimationManager.m
│   ├── StaticVisualizer.m
│   ├── AnalysisVisualizer.m
│   └── AnimationGenerator.m
└── Documentation/          # 文档
    ├── MPM_Project_Development_Guide.md
    ├── Factory_Pattern_Optimization_Guide.md
    ├── Creating_New_Case_Guide.md
    ├── Projection_Scheme_Usage.md
    └── Slope_Case_Usage.md
```

## 技术特点

1. **模块化设计**: 各功能模块独立，便于维护和扩展
2. **工厂模式**: 统一的创建接口，支持灵活配置
3. **坐标系统兼容**: 基于参考代码重构，确保计算精度
4. **多种形函数支持**: 从线性到高阶形函数，满足不同精度需求
5. **完整MPM流程**: 包含质点到网格、网格更新、网格到质点的完整流程
6. **验证工具**: 内置形函数验证和FEM对比工具
7. **性能优化**: 向量化计算和内存预分配
8. **配置管理**: 统一的参数配置系统
9. **投影方案**: 基于HE(2025)的体积锁定解决方案

## 运行要求
- MATLAB R2020a 或更高版本
- 推荐使用支持MATLAB的图形界面进行可视化

## 开发状态
- ✅ 核心MPM框架完成
- ✅ 多种形函数实现和验证
- ✅ 性能分析和优化
- ✅ FEM对比验证框架
- ✅ 工厂模式重构
- ✅ 配置管理系统
- ✅ 投影方案实现
- 🔄 性能优化实施
- 🔄 Taichi迁移准备

## 下一步计划

### 阶段1: MATLAB性能优化 (当前)
1. **P2G映射优化** - 向量化操作，减少50.6%时间占比
2. **G2P映射优化** - 内存访问模式优化，减少32.1%时间占比  
3. **形函数预计算** - 查找表优化，减少4.3%时间占比
4. **错误处理增强** - 关键操作详细错误信息
5. **内存管理优化** - 大型模拟内存使用优化
6. **配置验证** - 输入参数验证机制

### 阶段2: Taichi迁移准备
1. **数据接口标准化** -
