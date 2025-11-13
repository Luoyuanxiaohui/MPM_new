# MATLAB MEX加速指南

## 1. 使用MATLAB Coder自动生成MEX

### 准备工作
首先确保安装了MATLAB Coder工具箱：
```matlab
% 检查是否安装
ver coder
```

### 步骤1：创建独立的P2G函数
将P2G映射的核心循环提取为独立函数：

```matlab
function [grid_mass, grid_velocity, grid_acceleration, grid_internal_force, grid_external_force] = ...
    p2g_mapping_core(particles_num, base_all, weight_table, weight_gradient_table, ...
    particle_mass, particle_velocity, particle_acceleration, particle_volume, ...
    stress_xx, stress_yy, stress_xy, gravity, grid_node_num, grid_size)
    
    % 预分配输出
    grid_mass = zeros(grid_node_num, 1);
    grid_velocity = zeros(grid_node_num, 2);
    grid_acceleration = zeros(grid_node_num, 2);
    grid_internal_force = zeros(grid_node_num, 2);
    grid_external_force = zeros(grid_node_num, 2);
    
    % 核心循环 - 保持与原始代码相同
    for p = 1:particles_num
        base = base_all(p, :);
        % ... 原有的P2G计算逻辑
    end
end
```

### 步骤2：使用codegen生成MEX
```matlab
% 配置输入参数类型
particles_num = coder.typeof(0);
base_all = coder.typeof(0, [inf, 2]);
weight_table = coder.typeof(0, [inf, 4]);
weight_gradient_table = coder.typeof(0, [inf, 4, 2]);
particle_mass = coder.typeof(0, [inf, 1]);
particle_velocity = coder.typeof(0, [inf, 2]);
particle_acceleration = coder.typeof(0, [inf, 2]);
particle_volume = coder.typeof(0, [inf, 1]);
stress_xx = coder.typeof(0, [inf, 1]);
stress_yy = coder.typeof(0, [inf, 1]);
stress_xy = coder.typeof(0, [inf, 1]);
gravity = coder.typeof(0, [1, 2]);
grid_node_num = coder.typeof(0);
grid_size = coder.typeof(0, [1, 2]);

% 生成MEX文件
codegen p2g_mapping_core.m -args {particles_num, base_all, weight_table, weight_gradient_table, ...
    particle_mass, particle_velocity, particle_acceleration, particle_volume, ...
    stress_xx, stress_yy, stress_xy, gravity, grid_node_num, grid_size} -report
```

## 2. 使用MATLAB Profiler识别热点

```matlab
% 运行性能分析
profile on
% 运行您的MPM模拟
profile viewer
% 查看热点函数，重点关注循环部分
```

## 3. 使用parfor并行化

### 识别可并行化的循环
```matlab
% 在P2G映射中，每个质点的计算是独立的
parfor p = 1:particles_num
    % 确保没有数据竞争
    % 使用临时变量存储每个质点的贡献
    temp_mass = zeros(grid_node_num, 1);
    temp_velocity = zeros(grid_node_num, 2);
    % ... 其他临时变量
    
    % 计算当前质点的贡献
    % ...
    
    % 使用reduction操作汇总结果
end
```

## 4. 实际实施步骤

### 阶段1：快速MEX化（预计2-4小时）
1. **提取核心函数**：将P2G和G2P的核心循环提取为独立函数
2. **生成MEX**：使用MATLAB Coder自动生成
3. **测试验证**：确保结果与原始代码一致

### 阶段2：并行优化（预计1-2小时）  
1. **添加parfor**：在MEX函数内部或外部添加并行
2. **配置并行池**：`parpool('local', 4)`
3. **性能测试**：比较加速效果

### 阶段3：高级优化（可选）
1. **内存预分配**：优化数据布局
2. **向量化**：进一步优化计算
3. **GPU加速**：如果支持GPU

## 5. 预期性能提升

- **MEX + 并行**: 10-30倍加速
- **仅MEX**: 5-10倍加速  
- **仅并行**: 2-4倍加速

## 6. 迁移到Taichi的准备

这种方法的好处：
1. **保持MATLAB接口**：无需学习C++
2. **自动优化**：MATLAB Coder处理底层优化
3. **易于调试**：可以随时切回MATLAB版本
4. **为Taichi做准备**：清晰的函数边界和数据结构

## 7. 立即开始

建议从P2G映射开始：
1. 将`Standard_Mapping.m`中的P2G循环提取为独立函数
2. 使用MATLAB Coder生成MEX
3. 替换原始调用，测试性能