# 第二重网格投影方案使用说明

## 概述

本投影方案使用第二重网格（投影网格）来解决MPM中的体积锁定问题，基于HE(2025)论文的方法实现。

## 核心原理

### 体积锁定问题
- 在不可压缩或近似不可压缩材料中，标准MPM方法会出现体积锁定
- 表现为应力振荡和数值不稳定

### 第二重网格解决方案
- 使用比背景网格稀疏的投影网格（通常间距比为2.0）
- 将体积应变增量从质点映射到投影网格
- 在投影网格上进行平滑处理
- 重新插值回质点，修正应变增量

## 数学公式

### HE(2025)公式27-31

1. **提取体积应变增量** (公式27)
   ```
   Δε_p^dil(u) = (1/3) * tr(Δε_p(u)) * I
   ```

2. **映射到投影网格** (公式30)
   ```
   H(Δε_HI^dil(u)) = Σ_p N_I^H(x_p) * Δε_p^dil(u) * m_p / Σ_p N_I^H(x_p) * m_p
   ```

3. **重新插值回质点** (公式31)
   ```
   Δε̄_p^dil(u) = Σ_I N_I^H(x_p) * H(Δε_I^dil(u))
   ```

4. **修正应变增量** (公式29)
   ```
   Δε̄_p(u) = Δε_p(u) - (1/3) * tr(Δε_p(u)) * I + Δε̄_p^dil(u)
   ```

## 使用方法

### 1. 基本配置

```matlab
% 创建投影方案配置
projection_config.enabled = true;      % 启用投影方案
projection_config.gamma_ratio = 2.0;   % 投影网格间距比

% 创建投影方案对象
projection_scheme = ProjectionScheme(projection_config);
```

### 2. 在测试案例中使用

```matlab
% 在Test_Beam_New.m中的配置
projection_config.enabled = true;      % 启用投影方案
projection_config.gamma_ratio = 2.0;   % 投影网格间距比

% 创建投影方案对象
projection_scheme = ProjectionScheme(projection_config);
```

### 3. 在求解器中集成

投影方案在求解器中自动应用：
- 在[`Solvers/MPM_Explicit_Solver_2D.m`](Solvers/MPM_Explicit_Solver_2D.m:106)中检查投影方案是否启用
- 如果启用，应用投影方案修正应变增量

## 配置参数

| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `enabled` | boolean | `false` | 是否启用投影方案 |
| `gamma_ratio` | float | `2.0` | 投影网格与背景网格的间距比 |

## 性能考虑

### 计算开销
- 投影方案会增加约10-20%的计算时间
- 主要开销在P2G和G2P映射阶段

### 内存使用
- 投影网格节点数约为背景网格的1/4（当gamma_ratio=2.0时）
- 需要存储投影网格节点数据

## 适用场景

### 推荐使用
- 不可压缩材料（如橡胶、生物组织）
- 近似不可压缩材料（如土壤、岩石）
- 大变形问题
- 需要高精度应力计算的场景

### 不推荐使用
- 高度可压缩材料
- 小变形弹性问题
- 计算资源受限的情况

## 验证方法

### 1. 应力平滑性检查
- 观察应力云图的平滑程度
- 检查应力振荡是否减少

### 2. 能量守恒检查
- 比较启用和禁用投影方案时的能量变化
- 确保投影方案不会引入能量误差

### 3. 收敛性测试
- 在不同网格密度下测试收敛性
- 验证投影方案对收敛性的影响

## 故障排除

### 常见问题

1. **投影网格未初始化**
   - 确保在模拟开始前调用`initialize_projection_grid`

2. **内存不足**
   - 减少投影网格密度（增大gamma_ratio）
   - 使用更稀疏的投影网格

3. **计算时间过长**
   - 考虑仅在必要时启用投影方案
   - 调整gamma_ratio平衡精度和性能

### 调试技巧

1. **可视化投影网格**
   ```matlab
   projection_scheme.show_projection_grid();
   ```

2. **检查投影方案状态**
   ```matlab
   projection_scheme.display_info();
   ```

3. **性能分析**
   - 使用求解器的性能统计功能
   - 比较启用/禁用投影方案的计算时间

## 参考文献

### 主要参考文献
**A generalized projection algorithm for overcoming volumetric locking in explicit material point method**
*Kai-Yuan He, Yin-Fu Jin, Xi-Wen Zhou, Zhen-Yu Yin, Xiangsheng Chen*
Computers and Geotechnics, Volume 176, 2025, 107391
https://doi.org/10.1016/j.compgeo.2025.107391

**论文摘要：**
物质点法(MPM)在模拟近似不可压缩材料时经常遇到体积锁定问题，这主要是由于不适当的离散化策略造成的。例如，低阶网格与大量质点（用于提高积分精度）的组合导致积分点与网格自由度不匹配，从而产生过约束系统。现有的缓解方法通常受到特定材料模型的限制，仅适用于某些MPM公式，或者需要对当前MPM算法进行重大修改。为了解决这个问题，本研究提出了一种广义投影算法，在显式MPM中表现优异。所提出的算法仅需对原始MPM公式进行最小修改，通过引入额外的稀疏投影网格并在该网格上执行质点体积应变的映射和重映射校正。投影过程对基函数的选择（即使用的MPM版本）没有限制，并且对于不同的材料模型，只需要提取和投影体积应变分量。所提出的方法不仅适用于任何形式的MPM，还适用于各种材料模型，包括小变形、有限变形和弱可压缩流体。与之前的标准MPM相比，由网格投影引起的计算成本轻微增加是可以接受的。通过一系列基准示例研究了投影算法的准确性，并讨论了投影网格的最优配置。此外，还深入研究了计算效率和广泛适用性等方面。所有结果都表明，所提出的方法可以在不可压缩材料模拟中预测准确的位移和应力场，证实了所提出的MPM方法有效缓解了体积锁定。

**关键词：** 物质点法；体积锁定；不可压缩材料；投影网格；小变形；有限变形；流体

### 相关文献
**An implicit locking-free B-spline Material Point Method for large strain geotechnical modelling**
*Mian Xie, Pedro Navas, Susana López-Querol*
International Journal for Numerical and Analytical Methods in Geomechanics, Volume 47, Issue 13, 2023
https://doi.org/10.1002/nag.3599

**The Material Point Method: Theory, Implementations and Applications**
*Vinh Phu Nguyen, Alban de Vaucorbeil, Stephane Bordas*
Springer, 2023, Scientific Computation Series