
# 性能优化指南

## 概述

本文档提供MPM项目的性能优化策略和最佳实践，帮助用户提高计算效率、减少内存使用并优化模拟性能。

## 性能分析工具

### MATLAB内置工具

#### 性能分析器
```matlab
% 启动性能分析
profile on

% 运行模拟
Test_Beam();

% 停止分析并查看结果
profile off
profile viewer
```

#### 内存使用分析
```matlab
% 检查内存使用
mem_before = memory;
fprintf('初始内存使用: %.2f MB\n', mem_before.MemUsedMATLAB/1e6);

% 运行计算
% ...

mem_after = memory;
fprintf('最终内存使用: %.2f MB\n', mem_after.MemUsedMATLAB/1e6);
fprintf('内存增量: %.2f MB\n', (mem_after.MemUsedMATLAB - mem_before.MemUsedMATLAB)/1e6);
```

#### 计时函数
```matlab
% 精确计时
tic;
% 需要计时的代码
elapsed_time = toc;
fprintf('执行时间: %.4f 秒\n', elapsed_time);
```

### 自定义性能监控

```matlab
classdef PerformanceMonitor
    % PerformanceMonitor - 性能监控类
    
    properties
        start_time
        step_times = []
        memory_usage = []
        current_step = 0
    end
    
    methods
        function obj = start_monitoring(obj)
            obj.start_time = tic;
            obj.step_times = [];
            obj.memory_usage = [];
            obj.current_step = 0;
        end
        
        function obj = record_step(obj, step)
            obj.current_step = step;
            step_time = toc(obj.start_time);
            obj.step_times(step) = step_time;
            
            % 记录内存使用
            mem_info = memory;
            obj.memory_usage(step) = mem_info.MemUsedMATLAB;
        end
        
        function generate_report(obj)
            fprintf('=== 性能报告 ===\n');
            fprintf('总步数: %d\n', obj.current_step);
            fprintf('总时间: %.2f 秒\n', obj.step_times(end));
            fprintf('平均每步时间: %.4f 秒\n', mean(diff(obj.step_times)));
            fprintf('峰值内存使用: %.2f MB\n', max(obj.memory_usage)/1e6);
            
            % 绘制性能图表
            figure;
            subplot(2,1,1);
            plot(1:obj.current_step, diff([0, obj.step_times]));
            title('每步执行时间');
            xlabel('步数'); ylabel('时间 (秒)');
            
            subplot(2,1,2);
            plot(1:obj.current_step, obj.memory_usage/1e6);
            title('内存使用');
            xlabel('步数'); ylabel('内存 (MB)');
        end
    end
end
```

## 算法优化策略

### 1. 邻居搜索优化

#### 空间哈希算法
```matlab
classdef SpatialHash
    % SpatialHash - 空间哈希类，优化邻居搜索
    
    properties
        cell_size
        hash_table
        grid_limits
    end
    
    methods
        function obj = SpatialHash(cell_size, grid_limits)
            obj.cell_size = cell_size;
            obj.grid_limits = grid_limits;
            obj.hash_table = containers.Map('KeyType', 'int32', 'ValueType', 'any');
        end
        
        function obj = update_hash(obj, particles)
            % 清空哈希表
            obj.hash_table = containers.Map('KeyType', 'int32', 'ValueType', 'any');
            
            % 为每个质点计算哈希键
            for i = 1:particles.num_particles
                pos = particles.position(i,:);
                key = obj.compute_hash_key(pos);
                
                if isKey(obj.hash_table, key)
                    obj.hash_table(key) = [obj.hash_table(key), i];
                else
                    obj.hash_table(key) = i;
                end
            end
        end
        
        function neighbor_indices = find_neighbors(obj, position, search_radius)
            % 查找指定位置附近的质点
            neighbor_indices = [];
            
            % 计算搜索范围内的所有单元格
            search_cells = obj.get_search_cells(position, search_radius);
            
            for i = 1:size(search_cells, 1)
                key = search_cells(i, 3);
                if isKey(obj.hash_table, key)
                    neighbor_indices = [neighbor_indices, obj.hash_table(key)];
                end
            end
        end
    end
end
```

### 2. 向量化计算

#### 避免循环的向量化操作
```matlab
% 不好的做法 - 使用循环
for i = 1:num_particles
    particle_velocity(i,:) = particle_velocity(i,:) + acceleration(i,:) * dt;
end

% 好的做法 - 向量化
particle_velocity = particle_velocity + acceleration * dt;

% 不好的做法 - 逐个计算形函数权重
for i = 1:num_particles
    for j = 1:num_nodes
        weights(i,j) = shape_function(particle_position(i,:), node_coords(j,:));
    end
end

% 好的做法 - 使用矩阵运算
relative_pos = particle_position - node_coords';
weights = shape_function_matrix(relative_pos);
```

#### 批量矩阵运算
```matlab
% 批量计算形函数梯度
function gradients = compute_gradients_batch(particle_pos, node_coords, shape_func)
    num_particles = size(particle_pos, 1);
    num_nodes = size(node_coords, 1);
    
    % 预分配内存
    gradients = zeros(num_particles, num_nodes, 2);
    
    % 批量计算
    for dim = 1:2
        relative_pos = particle_pos(:,dim) - node_coords(:,dim)';
        gradients(:,:,dim) = shape_func.gradient(relative_pos);
    end
end
```

### 3. 内存管理优化

#### 预分配数组
```matlab
% 预分配所有数组
function initialize_arrays(config)
    num_particles = estimate_particle_count(config);
    num_nodes = estimate_node_count(config);
    
    % 预分配质点数组
    particle_position = zeros(num_particles, 2);
    particle_velocity = zeros(num_particles, 2);
    particle_stress = zeros(num_particles, 4);
    particle_strain = zeros(num_particles, 4);
    
    % 预分配网格数组
    node_mass = zeros(num_nodes, 1);
    node_velocity = zeros(num_nodes, 2);
    node_force = zeros(num_nodes, 2);
end
```

#### 使用稀疏矩阵
```matlab
% 对于大型系统使用稀疏矩阵
if num_nodes > 10000
    mass_matrix = sparse(num_nodes, num_nodes);
    stiffness_matrix = sparse(num_nodes, num_nodes);
    
    % 只存储非零元素
    [rows, cols] = find(connectivity_matrix);
    values = compute_stiffness_values(rows, cols);
    stiffness_matrix = sparse(rows, cols, values, num_nodes, num_nodes);
end
```

## 配置参数优化

### 时间步长优化

#### CFL条件控制
```matlab
function optimal_dt = compute_optimal_timestep(Grid, Particle, material)
    % 基于CFL条件计算最优时间步长
    
    % 计算波速
    wave_speed = sqrt(material.youngs_modulus / material.density);
    
    % 计算特征长度 (最小网格尺寸)
    min_grid_size = min(Grid.dx, Grid.dy);
    
    % CFL条件: dt <= CFL * min_grid_size / wave_speed
    CFL_number = 0.1;  % 安全系数
    optimal_dt = CFL_number * min_grid_size / wave_speed;
    
    fprintf('计算的最优时间步长: %.2e\n', optimal_dt);
end
```

#### 自适应时间步长
```matlab
classdef AdaptiveTimeStepper
    % AdaptiveTimeStepper - 自适应时间步长控制器
    
    properties
        min_dt = 1e-6
        max_dt = 1e-3
        current_dt = 1e-4
        safety_factor = 0.8
        max_ratio = 2.0
        min_ratio = 0.5
    end
    
    methods
        function new_dt = adjust_timestep(obj, stability_indicator)
            % 根据稳定性指标调整时间步长
            
            if stability_indicator > 1.0
                % 不稳定，减小时间步长
                new_dt = obj.current_dt * obj.min_ratio;
            elseif stability_indicator < 0.5
                % 很稳定，增大时间步长
                new_dt = min(obj.current_dt * obj.max_ratio, obj.max_dt);
            else
                % 保持当前时间步长
                new_dt = obj.current_dt;
            end
            
            % 确保在允许范围内
            new_dt = max(obj.min_dt, min(new_dt, obj.max_dt));
            obj.current_dt = new_dt;
        end
    end
end
```

### 网格和质点优化

#### 自适应网格细化
```matlab
function [refined_grid, refined_particles] = adaptive_refinement(grid, particles, error_indicator)
    % 基于误差指标进行自适应网格细化
    
    threshold = 0.1;  % 误差阈值
    
    % 识别需要细化的区域
    refine_regions = error_indicator > threshold;
    
    if any(refine_regions(:))
        % 细化网格
        refined_grid = refine_grid_locally(grid, refine_regions);
        
        % 相应细化质点分布
        refined_particles = refine_particles_locally(particles, refine_regions);
        
        fprintf('网格已局部细化\n');
    else
        refined_grid = grid;
        refined_particles = particles;
    end
end
```

#### 质点重分布
```matlab
function particles = redistribute_particles(particles, quality_metric)
    % 基于质量指标重新分布质点
    
    low_quality = quality_metric < 0.3;  % 质量阈值
    
    if sum(low_quality) > 0.1 * particles.num_particles
        % 需要重分布
        particles = perform_redistribution(particles, low_quality);
        fprintf('质点已重分布，改善计算质量\n');
    end
end
```

## 并行计算优化

### MATLAB并行计算

#### 使用parfor循环
```matlab
% 并行化质点到网格的映射
function Grid = particle_to_grid_parallel(Grid, Particle, shape_func)
    num_nodes = Grid.num_nodes;
    node_mass = zeros(num_nodes, 1);
    node_velocity = zeros(num_nodes, 2);
    node_force = zeros(num_nodes, 2);
    
    % 并行处理每个质点
    parfor p = 1:Particle.num_particles
        particle_pos = Particle.position(p,:);
        particle_mass = Particle.mass(p);
        particle_velocity = Particle.velocity(p,:);
        particle_force = Particle.force(p,:);
        
        % 找到影响的节点
        [node_indices, weights] = shape_func.get_influenced_nodes(particle_pos, Grid);
        
        % 累加到网格节点
        for i = 1:length(node_indices)
            n = node_indices(i);
            w = weights(i);
            
            node_mass(n) = node_mass(n) + w * particle_mass;
            node_velocity(n,:) = node_velocity(n,:) + w * particle_mass * particle_velocity;
            node_force(n,:) = node_force(n,:) + w * particle_force;
        end
    end
    
    % 更新网格
    Grid.node_mass = node_mass;
    Grid.node_velocity = node_velocity ./ max(node_mass, 1e-10);
    Grid.node_force = node_force;
end
```

#### 使用spmd进行数据并行
```matlab
% 使用spmd进行域分解
function result = domain_decomposition_solve(Grid, Particle, config)
    num_workers = config.num_workers;
    
    spmd (num_workers)
        % 每个worker处理部分域
        [local_grid, local_particles] = decompose_domain(labindex, num_workers, Grid, Particle);
        
        % 局部求解
        local_result = local_solve(local_grid, local_particles, config);
        
        % 返回局部结果
        result = local_result;
    end
    
    % 合并结果
    final_result = merge_results(result);
end
```

### GPU加速

#### GPU数组计算
```matlab
function gpu_accelerated_calculation(Grid, Particle)
    % 将数据转移到GPU
    if gpuDeviceCount > 0
        gpu_position = gpuArray(Particle.position);
        gpu_velocity = gpuArray(Particle.velocity);
        gpu_mass = gpuArray(Particle.mass);
        
        % 在GPU上执行计算
        gpu_acceleration = compute_acceleration_gpu(gpu_position, gpu_velocity, gpu_mass);
        
        % 将结果转移回CPU
        acceleration = gather(gpu_acceleration);
    else
        % 回退到CPU计算
        acceleration = compute_acceleration_cpu(Particle.position, Particle.velocity, Particle.mass);
    end
end
```

## 输出优化

### 增量输出
```matlab
classdef IncrementalOutputManager < OutputManagerBase
    % IncrementalOutputManager - 增量输出管理器
    
    methods
        function write_step(obj, Grid, Particle, step, time)
            % 只写入变化的数据
            
            if step == 1
                % 第一次写入完整数据
                obj.write_complete_data(Grid, Particle, step, time);
            else
                % 后续步骤只写入增量
                obj.write_incremental_data(Grid, Particle, step, time);
            end
        end
        
        function write_incremental_data(obj, Grid, Particle, step, time)
            % 只写入发生变化的数据
            
            % 检测变化的质点
            changed_particles = detect_changes(Particle, obj.previous_state);
            
            if ~isempty(changed_particles)
                % 只写入变化的质点数据
                obj.write_partial_data(changed_particles, step, time);
            end
            
            % 更新前一个状态
            obj.previous_state = save_current_state(Particle);
        end
    end
end
```

### 数据压缩
```matlab
function compressed_data = compress_output_data(data, tolerance)
    % 压缩输出数据，减少存储空间
    
    % 应用容差压缩
    significant_bits = ceil(-log2(tolerance));
    compressed_data = round(data * 2^significant_bits) / 2^significant_bits;
    
    % 移除重复数据
    compressed_data = remove_duplicates(compressed_data);
    
    compression_ratio = numel(data) / numel(compressed_data);
    fprintf('数据压缩比: %.2f:1\n', compression_ratio);
end
```

## 案例特定的优化策略

### 小变形问题
```matlab
function config = optimize_for_small_deformation(config)
    % 小变形问题的优化配置
    
    config.shape_function_type = 'standard';      % 标准形函数足够
    config.mapping_type = 'standard';             % 标准映射
    config.dtime = 1e-3;                         % 较大的时间步长
    config.output_interval = 500;                % 较少的输出
end
```

### 大变形问题
```matlab
function config = optimize_for_large_deformation(config)
    % 大变形问题的优化配置
    
    config.shape_function_type = 'gimp';          % GIMP减少网格穿越
    config.mapping_type = 'apic';                 % APIC保持角动量
    config.dtime = 5e-5;                         % 较小的时间步长
    config.output_interval = 100;                % 较多的输出
end
```

### 冲击动力学问题
```matlab
function config = optimize_for_impact(config)
    % 冲击动力学问题的优化配置
    
    config.shape_function_type = 'bspline_quadratic'; % 高阶形函数
    config.mapping_type = 'apic';                 % 角动量守恒
    config.dtime = 1e-6;                         % 很小的时间步长
    config.output_interval = 50;                 % 频繁输出
end
```

## 性能基准测试

### 标准测试案例
```matlab
function run_performance_benchmarks()
    % 运行性能基准测试
    
    test_cases = {
        'Beam', 'Granular', 'Slope', 'StripFooting'
    };
    
    results = struct();
    
    for i = 1:length(test_cases)
        case_name = test_cases{i};
        fprintf('测试案例: %s\n', case_name);
        
        % 运行测试
        [execution_time, memory_usage, accuracy] = run_test_case(case_name);
        
        % 记录结果
        results.(case_name).execution_time = execution_time;
        results.(case_name).memory_usage = memory_usage;
        results.(case_name).accuracy = accuracy;
    end
    
    % 生成性能报告
    generate_performance_report(results);
end
```

### 性能比较
```matlab
function compare_performance(config1, config2)
    % 比较两种配置的性能
    
    fprintf('=== 性能比较 ===\n');
    
    % 测试配置1
    tic;
    [~, ~, Particle1] = run_simulation(config1);
    time1 = toc;
    mem1 = get_memory_usage();
    
    % 测试配置2  
    tic;
    [~, ~, Particle2] = run_simulation(config2);
    time2 = toc;
    mem2 = get_memory_usage();
    
    % 比较结果
    fprintf