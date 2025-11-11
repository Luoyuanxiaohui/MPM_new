# 投影方案模块

此目录包含解决体积锁定问题的第二重网格投影方案。

## 模块说明

### ProjectionScheme.m
投影方案主类，实现HE(2025)论文中的体积锁定解决方案

### ProjectionGrid_2D.m
投影网格管理类，负责第二重网格的创建和数据映射

## 核心功能

- **第二重网格投影**：使用稀疏的投影网格解决体积锁定问题
- **体积应变平滑**：在投影网格上平滑体积应变增量
- **应变增量修正**：修正原始应变增量，消除体积锁定

## 使用方法

```matlab
% 创建投影方案
projection_config.enabled = true;
projection_config.gamma_ratio = 2.0;
projection_scheme = ProjectionScheme(projection_config);

% 初始化投影网格
projection_scheme = projection_scheme.initialize_projection_grid(background_grid);

% 应用投影方案
modified_strain = projection_scheme.apply_projection(strain_increment, particles, grid);
```

## 技术原理

基于HE(2025)论文的公式27-31，通过第二重网格实现体积应变的平滑和修正。