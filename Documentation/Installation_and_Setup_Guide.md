# 安装与设置指南

## 概述

本文档提供MPM项目的完整安装和设置指南，包括系统要求、环境配置、依赖安装和项目初始化。

## 系统要求

### 最低要求
- **操作系统**: Windows 10/11, macOS 10.14+, Ubuntu 18.04+
- **MATLAB**: R2020a 或更高版本
- **内存**: 8 GB RAM
- **存储**: 1 GB 可用空间

### 推荐配置
- **操作系统**: Windows 11, macOS 12+, Ubuntu 20.04+
- **MATLAB**: R2022a 或更高版本
- **内存**: 16 GB RAM 或更多
- **存储**: 2 GB 可用空间
- **处理器**: 多核CPU (4核或更多)

## 安装步骤

### 1. 获取项目代码

#### 方法1: 从Git仓库克隆
```bash
git clone https://github.com/your-username/mpm-project.git
cd mpm-project
```

#### 方法2: 下载ZIP文件
1. 访问项目GitHub页面
2. 点击 "Code" → "Download ZIP"
3. 解压到目标目录

### 2. 设置MATLAB路径

#### 自动设置 (推荐)
在MATLAB中运行:
```matlab
% 导航到项目根目录
cd('path/to/mpm-project');

% 运行设置脚本
setup_project();
```

#### 手动设置
如果自动设置失败，手动添加路径:
```matlab
% 添加核心路径
addpath('Core');
addpath('Solvers');
addpath('Materials');
addpath('Utilities');
addpath('DataIO');
addpath('Visualization');
addpath('Config');
addpath('Examples');
addpath('PostProcessing');

% 保存路径设置
savepath;
```

### 3. 验证安装

运行验证脚本检查安装是否成功:
```matlab
% 运行验证测试
run_tests('installation');
```

预期输出:
```
=== 安装验证 ===
✓ MATLAB版本检查通过
✓ 路径设置检查通过
✓ 核心类加载检查通过
✓ 工厂模式检查通过
✓ 配置系统检查通过

安装验证完成: 所有检查通过
```

## 依赖安装

### 必需依赖

#### HDF5支持 (用于HDF5输出)
```matlab
% 检查HDF5支持
if ~license('test', 'matlab_hdf5')
    warning('HDF5支持未启用，某些输出功能可能受限');
end
```

#### 图像处理工具箱 (用于可视化)
```matlab
% 检查图像处理工具箱
if ~license('test', 'image_toolbox')
    warning('图像处理工具箱未安装，某些可视化功能可能受限');
end
```

### 可选依赖

#### Parallel Computing Toolbox (用于并行计算)
```matlab
% 检查并行计算工具箱
if license('test', 'distrib_computing_toolbox')
    fprintf('并行计算工具箱可用\n');
else
    fprintf('并行计算工具箱不可用，将使用串行计算\n');
end
```

#### Statistics and Machine Learning Toolbox (用于数据分析)
```matlab
% 检查统计工具箱
if license('test', 'statistics_toolbox')
    fprintf('统计和机器学习工具箱可用\n');
else
    fprintf('统计和机器学习工具箱不可用，某些分析功能可能受限\n');
end
```

## 项目结构

安装完成后，项目结构应如下所示:

```
mpm-project/
├── Core/                    # 核心模拟类
│   ├── Grid_2D.m
│   ├── Particle_2D.m
│   └── MPM_Simulation.m
├── Solvers/                 # 求解器
│   ├── MPM_Explicit_Solver_2D.m
│   └── Solver_Factory.m
├── Materials/              # 材料模型
│   ├── Constitutive_Model_Base.m
│   └── Constitutive_Model_Factory.m
├── Utilities/              # 工具类
│   ├── Core/
│   ├── Mapping/
│   ├── ShapeFunctions/
│   └── ErrorHandling/
├── DataIO/                 # 数据输入输出
│   ├── OutputManagerBase.m
│   └── OutputManagerFactory.m
├── Config/                 # 配置管理
│   ├── DefaultConfig.m
│   └── 各种案例配置类
├── Examples/               # 测试案例
│   ├── Beam/
│   ├── Granular/
│   ├── Slope/
│   └── StripFooting/
├── Documentation/          # 文档
│   ├── API_Reference_Guide.md
│   ├── Complete_Developer_Guide.md
│   └── 其他文档...
├── Output/                 # 输出目录
├── Tests/                  # 测试
└── Scripts/                # 工具脚本
```

## 环境配置

### MATLAB偏好设置

#### 提高计算性能
```matlab
% 设置MATLAB以获得最佳性能
feature('accel', 'on');           % 启用加速
maxNumCompThreads('automatic');   % 自动选择线程数

% 检查当前设置
fprintf('加速状态: %s\n', feature('accel'));
fprintf('可用线程数: %d\n', maxNumCompThreads);
```

#### 内存管理设置
```matlab
% 优化内存使用
java.lang.System.gc();  % 强制垃圾回收

% 设置大数组阈值
prefdir = prefdir;
memory_prefs = fullfile(prefdir, 'matlab.prf');
% 在matlab.prf中添加: JavaMemHeapMax=4096m
```

### 路径管理

#### 创建启动脚本
在MATLAB启动目录创建 `startup.m`:
```matlab
function startup()
    % 自动设置MPM项目路径
    mpm_project_path = 'path/to/mpm-project';
    
    if exist(mpm_project_path, 'dir')
        cd(mpm_project_path);
        setup_project();
        fprintf('MPM项目路径已设置\n');
    else
        warning('MPM项目目录不存在: %s', mpm_project_path);
    end
end
```

#### 路径验证函数
```matlab
function verify_paths()
    % verify_paths - 验证所有必要路径是否已添加
    
    required_paths = {
        'Core', 'Solvers', 'Materials', 'Utilities', ...
        'DataIO', 'Visualization', 'Config', 'Examples', ...
        'PostProcessing', 'Tests', 'Scripts'
    };
    
    fprintf('=== 路径验证 ===\n');
    
    all_valid = true;
    for i = 1:length(required_paths)
        path_exists = exist(required_paths{i}, 'dir');
        if path_exists
            fprintf('✓ %s\n', required_paths{i});
        else
            fprintf('✗ %s (路径不存在)\n', required_paths{i});
            all_valid = false;
        end
    end
    
    if all_valid
        fprintf('所有路径验证通过\n');
    else
        fprintf('部分路径验证失败，请运行 setup_project()\n');
    end
end
```

## 快速开始

### 1. 运行第一个案例

```matlab
% 设置项目路径
setup_project();

% 运行梁案例
Test_Beam();
```

### 2. 检查输出

模拟完成后，检查输出目录:
```matlab
% 列出输出文件
output_dir = 'Output/beam';
if exist(output_dir, 'dir')
    dir_contents = dir(output_dir);
    fprintf('输出目录内容:\n');
    for i = 1:length(dir_contents)
        if ~dir_contents(i).isdir
            fprintf('  %s\n', dir_contents(i).name);
        end
    end
end
```

### 3. 可视化结果

```matlab
% 显示最终状态
StaticVisualizer.show_final_state(Grid, Particle);

% 生成动画
animation_generator = AnimationGenerator();
animation_file = 'Output/beam/animation.gif';
animation_generator.generate_animation('Output/beam', animation_file);
```

## 故障排除

### 常见问题

#### 问题1: "未定义的函数或变量"
**症状**: 
```
未定义的函数或变量 'Grid_2D'
```

**解决**:
```matlab
% 确保路径已正确设置
setup_project();

% 验证核心类是否可访问
which Grid_2D
which Particle_2D
which MPM_Simulation
```

#### 问题2: 内存不足
**症状**:
```
内存不足。可能原因...
```

**解决**:
```matlab
% 清理内存
clear all;
pack;

% 减少问题规模
config.grid_size = [1.0, 1.0];  % 增大网格尺寸
config.particles_per_cell = 2;  % 减少质点数
```

#### 问题3: 计算时间过长
**症状**: 模拟运行非常缓慢

**解决**:
```matlab
% 增大时间步长 (如果稳定)
config.dtime = 2e-4;

% 减少输出频率
config.output_interval = 200;

% 使用更简单的形函数
config.shape_function_type = 'standard';
```

#### 问题4: 输出文件无法生成
**症状**: 模拟完成但没有输出文件

**解决**:
```matlab
% 检查输出目录权限
output_dir = 'Output/beam';
if ~exist(output_dir, 'dir')
    mkdir(output_dir);
end

% 检查文件写入权限
test_file = fullfile(output_dir, 'test.txt');
fid = fopen(test_file, 'w');
if fid == -1
    error('无法写入输出目录: %s', output_dir);
else
    fclose(fid);
    delete(test_file);
end
```

### 性能优化建议

#### 针对小规模问题
```matlab
% 使用标准形函数和映射
config.shape_function_type = 'standard';
config.mapping_type = 'standard';

% 适度的时间步长
config.dtime = 1e-4;
```

#### 针对大规模问题
```matlab
% 使用GIMP形函数减少网格穿越
config.shape_function_type = 'gimp';

% 使用APIC映射保持角动量
config.mapping_type = 'apic';

% 较小的时间步长确保稳定性
config.dtime = 5e-5;
```

#### 针对高精度要求
```matlab
% 使用B样条形函数
config.shape_function_type = 'bspline_quadratic';

% 更小的时间步长
config.dtime = 1e-5;

% 更频繁的输出
config.output_interval = 50;
```

## 更新和维护

### 检查更新
```matlab
% 检查项目版本
project_version = '1.0.0';
fprintf('当前项目版本: %s\n', project_version);

% 检查Git更新 (如果使用Git)
[status, result] = system('git fetch && git status');
if status == 0
    fprintf('Git状态: %s\n', result);
end
```

### 备份配置
```matlab
% 备份重要配置文件
function backup_configs()
    config_files = {
        'Config/DefaultConfig.m',
        'Config/BeamConfig.m',
        'Config/GranularConfig.m',
        'Config/SlopeConfig.m',
        'Config/StripFootingConfig.m'
    };
    
    backup_dir = 'Backup/config_backup';
    if ~exist(backup_dir, 'dir')
        mkdir(backup_dir);
    end
    
    for i = 1:length(config_files)
        if exist(config_files{i}, 'file')
            copyfile(config_files{i}, backup_dir);
        end
    end
    
    fprintf('配置文件已备份到: %s\n', backup_dir);
end
```

## 获取帮助

### 文档资源
- **API参考**: `Documentation/API_Reference_Guide.md`
- **开发者指南**: `Documentation/Complete_Developer_Guide.md`
- **案例创建指南**: `Documentation/Creating_New_Case_Guide.md`

### 技术支持
- 查看现有问题: GitHub Issues
- 提交新问题: GitHub Issue Tracker
- 邮件支持: support@example.com

### 社区资源
- 用户论坛: [链接到论坛]
- 代码示例: `Examples/` 目录
- 教程视频: [链接到视频教程]

## 总结

通过本指南，您应该能够成功安装和配置MPM项目。如果遇到任何问题，请参考故障排除部分或联系技术支持。项目提供了丰富的文档和示例，帮助您快速开始使用MPM方法进行数值模拟。

**下一步建议:**
1. 运行 `Test_Beam()` 验证安装
2. 阅读 `Documentation/Complete_Developer_Guide.md`
3. 尝试修改案例参数进行实验
4. 创建自己的案例文件