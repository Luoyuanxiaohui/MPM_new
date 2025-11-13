# 可视化MEX生成指南

## 使用MATLAB App生成MEX文件

### 1. 打开MATLAB Coder App
```matlab
% 方法1：在App选项卡中搜索
% 搜索 "MATLAB Coder" 并打开

% 方法2：命令行打开
coder
```

### 2. 逐步操作流程

#### 步骤1：选择源文件
- 点击 "Select Source Files"
- 选择您要加速的MATLAB函数（如 `p2g_mapping_core.m`）

#### 步骤2：定义输入类型
- App会自动分析函数
- 您需要为每个输入参数指定类型和大小
- 对于MPM代码，典型输入类型：
  - `particles_num`: scalar double
  - `base_all`: :inf x 2 double  
  - `weight_table`: :inf x 4 double
  - `weight_gradient_table`: :inf x 4 x 2 double

#### 步骤3：检查问题
- App会检查代码兼容性
- 指出需要修改的地方
- 提供修复建议

#### 步骤4：生成代码
- 点击 "Generate"
- 选择生成MEX文件
- App会自动编译并生成 `.mexw64` 文件

### 3. 使用MATLAB Profiler识别热点

```matlab
% 打开性能分析器
profile on

% 运行您的MPM模拟
Test_Strip_Footing()

% 查看分析结果
profile viewer
```

在Profiler中：
1. 找到耗时最长的函数（P2G、G2P映射）
2. 查看具体的循环和操作
3. 确定需要MEX化的具体代码段

### 4. 使用Live Editor创建加速函数

#### 在Live Editor中：
1. 新建Live Script
2. 复制P2G映射的核心循环
3. 添加输入参数定义
4. 使用 "Run and Time" 测试性能
5. 使用 "Generate Function" 创建独立函数

### 5. 推荐的实施顺序

#### 第一阶段：准备（15分钟）
1. 使用Profiler确认热点
2. 在Live Editor中测试核心循环
3. 创建独立的加速函数

#### 第二阶段：MEX生成（15分钟）
1. 打开MATLAB Coder App
2. 导入加速函数
3. 定义输入类型
4. 生成MEX文件

#### 第三阶段：测试（10分钟）
1. 替换原始调用
2. 验证结果正确性
3. 测试性能提升

### 6. 可视化工具的优势

- **无需编写C++代码**：MATLAB自动生成
- **交互式调试**：可以逐步测试
- **自动类型推断**：App帮助确定数据类型
- **错误检查**：提前发现兼容性问题
- **性能分析**：集成Profiler工具

### 7. 立即开始的操作

1. **打开MATLAB Profiler**：`profile on` 然后运行模拟
2. **识别具体热点**：查看哪个循环最耗时
3. **使用Live Editor**：提取并测试核心循环
4. **打开Coder App**：生成MEX文件

这样您可以完全通过可视化界面完成加速，无需手动编写任何C++代码。