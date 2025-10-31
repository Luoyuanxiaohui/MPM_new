# MPM映射策略工厂模式架构

## 项目简介
本项目实现了基于工厂模式的MPM（物质点法）映射策略管理系统，支持多种映射算法的统一管理和灵活切换。

## 架构特点
- ✅ **工厂模式**：统一管理所有映射策略的创建
- ✅ **全局配置**：通过MPM_Simulation类全局配置映射类型
- ✅ **字符串配置**：统一使用字符串方式配置求解器和映射类型
- ✅ **易于扩展**：新增映射策略只需在工厂类中添加常量和方法

## 支持的映射策略
- `standard` - 标准MPM映射 (PIC/MUSL算法)
- `apic` - APIC映射 (仿射粒子动力学)

## 使用方法
```matlab
% 创建模拟控制器
simulation = MPM_Simulation();
simulation.dtime = 1e-4;
simulation.gravity = [0, -9.8];
simulation.solver_type = 'explicit';
simulation.mapping_type = 'standard';  % 或 'apic'

% 运行模拟
[simulation, Grid, Particle] = simulation.solve(Grid, Particle, config);
