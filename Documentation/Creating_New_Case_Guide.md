# 创建新案例指南

## 概述

本指南说明如何在优化后的MPM项目结构中创建新的测试案例。

## 创建新案例的步骤

### 1. 创建案例文件

在 `Example/` 目录下创建新的测试案例文件：

```matlab
% 新案例测试脚本
% 实现[案例描述]的MPM模拟测试
%
% 作者: [您的姓名]
% 学校: 南京大学
% 创建时间: [日期]
% ================================================================

function Test_New_Case()
%% # 测试[案例名称]
clear; clc;

% 设置路径
setup_paths();

fprintf('=== [案例名称]测试 ===\n\n');

%% 1. 创建网格
fprintf('1. 创建网格...\n');
grid_size = [0.5, 0.5];
grid_limits = [-2, 25, -14, 6];
Grid = Grid_2D(grid_size, grid_limits);

%% 2. 创建质点
fprintf('2. 创建质点...\n');
particles_per_cell = 4;
particle_region = [0, 18, 0, 4];

Particle = Particle_2D();
Particle = Particle.generate_particles_in_region(particle_region, grid_size, particles_per_cell);

%% 3. 设置材料参数
fprintf('3. 设置材料参数...\n');
E = 1e7;
nu = 0.3;
rho = 1000;

material = Material_Parameters.create_elastic(E, nu, rho);
Particle = Particle.set_material_parameters(material);

%% 4. 配置投影方案（可选）
fprintf('4. 配置投影方案...\n');
projection_config.enabled = false;  % 根据需要启用
projection_config.gamma_ratio = 2.0;
projection_scheme = ProjectionScheme(projection_config);

%% 5. 创建模拟控制器
fprintf('5. 创建模拟控制器...\n');
simulation = MPM_Simulation();
simulation.dtime = 4e-4;
simulation.target_total_time = 20;
simulation.gravity = [0, -9.8];
simulation.boundary_type = 'fixed';
simulation.solver_type = 'explicit';
simulation.mapping_type = 'apic';
simulation.enable_CFL = true;
simulation.CFL_number = 0.1;
simulation.shape_function_type = 'gimp';

%% 6. 设置边界条件
fprintf('6. 设置边界条件...\n');
Grid = Boundary_Conditions.precompute_boundary_indices(Grid, 3);
% 设置具体边界条件...

%% 7. 清理输出目录
fprintf('7. 清理输出目录...\n');
output_dir = OutputManager.get_case_output_dir('new_case');
OutputManager.clean_output_dir('new_case', 'keep_structure', true);

%% 8. 运行模拟
fprintf('8. 运行模拟...\n');
sim_config.total_time = simulation.target_total_time;
sim_config.save_interval = 100;
sim_config.progress_interval = 50;
sim_config.plot_interval = 100;
sim_config.enable_realtime_animation = true;
sim_config.output_dir = output_dir;

[simulation, Grid, Particle] = simulation.solve(Grid, Particle, sim_config);

%% 9. 模拟完成
fprintf('9. 模拟完成:\n');
fprintf('模拟数据已保存到 %s 目录中\n', output_dir);

end
```

### 2. 更新OutputManager（重要）

在 [`DataIO/OutputManager.m`](DataIO/OutputManager.m) 中添加新的案例类型：

```matlab
% 在properties (Constant)部分添加
CASE_NEW_CASE = 'new_case';

% 在create_standard_structure方法中添加
case_types = {
    OutputManager.CASE_BEAM,
    OutputManager.CASE_SLOPE,
    OutputManager.CASE_FREE_FALL,
    OutputManager.CASE_SRF,
    OutputManager.CASE_SLOPE_INSTABILITY,
    OutputManager.CASE_GRANULAR,
    OutputManager.CASE_NEW_CASE  % 添加新案例
};
```

### 3. 更新路径设置（可选）

如果新案例需要专用目录，在 [`setup_paths.m`](setup_paths.m) 中添加：

```matlab
% 添加专用目录路径
addpath(fullfile(current_dir, 'Example/NewCaseDirectory'));
```

### 4. 创建专用目录（可选）

如果新案例需要专用工具或模块：

```
Example/
├── NewCaseDirectory/
│   ├── README.md
│   ├── SpecialTool.m
│   └── AnalysisTool.m
```

## 输出目录结构

新的输出目录结构如下：

```
Output/
├── beam/              # 梁案例输出
├── slope/             # 边坡稳定性输出
├── free_fall/         # 自由落体输出
├── srf/               # SRF分析输出
├── slope_instability/ # 边坡失稳输出
├── granular/          # 颗粒柱坍塌输出
└── new_case/          # 新案例输出
```

## 使用统一输出管理

### 获取输出目录
```matlab
output_dir = OutputManager.get_case_output_dir('new_case');
```

### 带时间戳的输出目录
```matlab
output_dir = OutputManager.get_case_output_dir('new_case', 'timestamp', true);
```

### 带子文件夹的输出目录
```matlab
output_dir = OutputManager.get_case_output_dir('new_case', 'subfolder', 'data');
```

### 清理输出目录
```matlab
OutputManager.clean_output_dir('new_case', 'keep_structure', true);
```

## 投影方案使用

### 启用投影方案
```matlab
projection_config.enabled = true;
projection_config.gamma_ratio = 2.0;
projection_scheme = ProjectionScheme(projection_config);
```

### 初始化投影网格
```matlab
projection_scheme = projection_scheme.initialize_projection_grid(Grid);
```

### 传递给求解器
```matlab
simulation.projection_scheme = projection_scheme;
```

## 验证新案例

### 1. 路径验证
```matlab
setup_paths();
fprintf('路径设置完成\n');
```

### 2. 输出目录验证
```matlab
OutputManager.create_standard_structure();
OutputManager.display_output_structure();
```

### 3. 基本功能测试
```matlab
% 测试网格创建
Grid = Grid_2D([1,1], [0,10,0,10]);
fprintf('网格创建成功\n');

% 测试质点生成
Particle = Particle_2D();
Particle = Particle.generate_particles_in_region([0,5,0,5], [1,1], 4);
fprintf('质点生成成功\n');
```

## 最佳实践

1. **命名规范**：使用 `Test_` 前缀，如 `Test_New_Case`
2. **输出管理**：始终使用 `OutputManager` 管理输出目录
3. **错误处理**：添加适当的错误检查和异常处理
4. **文档注释**：为每个函数和主要步骤添加详细注释
5. **性能考虑**：根据案例复杂度调整网格密度和时间步长

## 故障排除

### 常见问题

1. **路径错误**：确保运行 `setup_paths()` 
2. **输出目录不存在**：使用 `OutputManager.get_case_output_dir()` 自动创建
3. **投影方案错误**：检查投影网格是否已初始化
4. **内存不足**：减少网格密度或质点数量

### 调试技巧

1. **逐步测试**：逐个模块测试功能
2. **可视化检查**：使用 `StaticVisualizer.show_initial_state()` 检查初始状态
3. **性能监控**：使用求解器的性能统计功能
4. **输出验证**：检查输出文件是否正确生成