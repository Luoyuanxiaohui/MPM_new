# 边坡稳定性分析案例使用说明

## 概述

本案例实现了基于Griffiths和Lane的边坡稳定性问题的MPM分析，包括强度折减法（SRF）计算安全系数，并与LEM（极限平衡法）结果进行对比验证。

## 边坡参数

### 几何形状
- 边坡几何形状：逆时针方向（0，0），（60，0），（60，5），（40，5），（20，15），（0，15）
- 边坡高度：10 m
- 坡度：26.57°

### 材料参数
- 重度：20 kN/m³
- 杨氏模量：100,000 kPa
- 泊松比：0.3
- 内摩擦角：20°
- 粘聚力：10 kPa
- 剪胀角：0°（完全塑性）

## 文件结构

```
Example/
├── Test_Slope_Stability.m          # 主分析函数
Test/
├── Test_Slope_Validation.m         # 验证测试脚本
Utilities/
├── SRF_Analysis.m                  # 强度折减法分析类
├── LEM_Comparison.m                # LEM对比分析类
Core/
├── Particle_2D.m                   # 质点类（已添加多边形生成功能）
```

## 使用方法

### 1. 运行完整分析

```matlab
% 运行完整的边坡稳定性分析
Test_Slope_Stability();
```

这将执行：
- 强度折减法（SRF）分析
- LEM对比分析
- 生成结果图表和验证报告

### 2. 运行验证测试

```matlab
% 运行基础功能验证测试
Test_Slope_Validation();
```

这将测试：
- 边坡几何形状
- 材料参数设置
- 质点生成功能
- 边界条件设置
- 可视化功能

### 3. 自定义分析选项

编辑 `Test_Slope_Stability.m` 文件中的设置：

```matlab
% 设置分析选项
run_srf_analysis = true;        % 运行强度折减法分析
run_lem_comparison = true;      % 运行LEM对比分析
show_plots = true;              % 显示图形
run_single_simulation = false;  % 运行单次MPM模拟
```

## 输出文件

### SRF分析结果
- `./output_srf/srf_analysis_results.mat` - SRF分析数据
- `./output_srf/validation_report.txt` - 验证报告

### 单次模拟结果（如果启用）
- `./output_slope/` - 单次MPM模拟输出文件

## 分析结果

### 预期结果
- LEM参考安全系数：1.38（Bishop和Morgenstern方法）
- MPM计算安全系数：接近1.38
- 相对误差：< 5%（良好验证）

### 验证标准
- 相对误差 ≤ 2%：优秀
- 相对误差 ≤ 5%：良好
- 相对误差 ≤ 10%：一般
- 相对误差 > 10%：较差

## 技术特点

### 1. 多边形质点生成
- 支持任意多边形区域的质点生成
- 每单元支持1, 4, 9, 16, 25, 36个质点
- 自动计算质点体积和质量

### 2. 强度折减法
- 自动折减粘聚力和内摩擦角
- 支持自定义SRF范围和步数
- 自动判断收敛性

### 3. 边界条件
- 底部：固定边界
- 两侧：滚动边界
- 自动K0地应力平衡

### 4. 可视化
- 边坡几何形状显示
- 质点分布和应力云图
- SRF分析结果图表
- MPM与LEM对比图

## 性能优化

### 计算效率
- 使用GIMP形状函数提高精度
- 启用CFL条件自动调整时间步长
- 投影方案减少数值振荡

### 内存管理
- 批量数据保存减少I/O操作
- 向量化计算提高效率
- 可选关闭实时动画和VTK输出

## 故障排除

### 常见问题

1. **质点生成失败**
   - 检查多边形顶点顺序（必须逆时针）
   - 确保网格尺寸合适

2. **模拟不收敛**
   - 检查材料参数合理性
   - 调整时间步长和阻尼系数

3. **内存不足**
   - 减少质点数量
   - 增大网格尺寸
   - 关闭VTK输出

### 调试建议

1. 先运行 `Test_Slope_Validation()` 验证基础功能
2. 使用较小的SRF范围和步数进行测试
3. 逐步增加计算复杂度

## 参考文献

1. Griffiths, D. V., & Lane, P. A. (1999). Slope stability analysis by finite elements.
2. Bishop, A. W., & Morgenstern, N. R. (1960). Stability coefficients for earth slopes.
3. de Souza Neto, E. A., et al. (2008). Computational methods for plasticity.

## 更新日志

- 2025-11-10: 初始版本发布
- 实现边坡稳定性分析完整流程
- 添加MPM与LEM对比验证功能