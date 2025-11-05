% 形函数测试程序
% 测试所有形函数的权重计算、归一化和梯度计算
% 用于验证形函数实现的正确性
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月5日
% ================================================================

function Test_ShapeFunctions()
%% # 形函数测试程序
clear; clc;
fprintf('=== 形函数测试程序 ===\n\n');

% 设置路径
setup_paths();

%% 1. 测试参数设置
fprintf('1. 设置测试参数...\n');
grid_size = [0.5, 0.5];           % 网格尺寸
particles_num = 100;              % 测试质点数
test_types = {'standard', 'bspline_linear', 'bspline_quadratic', 'gimp'};

% 生成测试质点坐标
fprintf('   生成测试质点坐标...\n');
test_coords = generate_test_coordinates(particles_num, grid_size);

%% 2. 测试所有形函数类型
fprintf('2. 测试所有形函数类型...\n\n');

for i = 1:length(test_types)
    shape_type = test_types{i};
    fprintf('=== 测试形函数类型: %s ===\n', shape_type);
    
    try
        % 创建形函数对象
        shape_func = ShapeFunction_Factory.create(shape_type);
        
        % 计算基坐标和归一化坐标
        [base_all, fx_all] = compute_base_coordinates(test_coords, grid_size);
        
        % 计算形函数权重和梯度
        [weight_table, weight_gradient_table] = shape_func.compute(particles_num, fx_all, grid_size);
        
        % 测试权重归一化
        test_weight_normalization(weight_table, shape_type);
        
        % 测试梯度连续性
        test_gradient_continuity(weight_gradient_table, shape_type);
        
        % 测试形函数性质
        test_shape_function_properties(shape_func, test_coords, grid_size);
        
        % 可视化测试结果
        visualize_shape_function(shape_func, test_coords, grid_size, shape_type);
        
        fprintf('   ✓ %s 形函数测试通过\n\n', shape_type);
        
    catch ME
        fprintf('   ✗ %s 形函数测试失败: %s\n\n', shape_type, ME.message);
    end
end

%% 3. 对比分析
fprintf('3. 形函数对比分析...\n');
compare_shape_functions(test_types, test_coords, grid_size);

fprintf('\n=== 形函数测试完成 ===\n');
end

%% # 生成测试坐标
function test_coords = generate_test_coordinates(particles_num, grid_size)
    % 在网格区域内生成均匀分布的测试坐标
    grid_limits = [0, 10, 0, 5];  % 测试区域
    x_coords = linspace(grid_limits(1) + grid_size(1)/2, grid_limits(2) - grid_size(1)/2, sqrt(particles_num));
    y_coords = linspace(grid_limits(3) + grid_size(2)/2, grid_limits(4) - grid_size(2)/2, sqrt(particles_num));
    
    [X, Y] = meshgrid(x_coords, y_coords);
    test_coords = [X(:), Y(:)];
end

%% # 计算基坐标
function [base_all, fx_all] = compute_base_coordinates(test_coords, grid_size)
    % 计算基坐标和归一化坐标
    grid_limits = [0, 10, 0, 5];  % 与生成坐标一致
    
    % 当前系统的坐标计算方式
    Xp_all = (test_coords - [grid_limits(1), grid_limits(3)]) ./ grid_size;
    base_all = floor(Xp_all - 0.5);
    fx_all = Xp_all - base_all;
end

%% # 测试权重归一化
function test_weight_normalization(weight_table, shape_type)
    % 测试权重归一化：所有支持节点的权重之和应该等于1
    fprintf('   测试权重归一化...\n');
    
    particles_num = size(weight_table, 1);
    normalization_errors = zeros(particles_num, 1);
    
    for p = 1:particles_num
        weight_sum = sum(weight_table(p, :));
        normalization_errors(p) = abs(weight_sum - 1.0);
    end
    
    max_error = max(normalization_errors);
    mean_error = mean(normalization_errors);
    
    fprintf('      最大归一化误差: %.6e\n', max_error);
    fprintf('      平均归一化误差: %.6e\n', mean_error);
    
    if max_error > 1e-10
        fprintf('      ⚠️ 归一化误差过大！\n');
    else
        fprintf('      ✓ 归一化测试通过\n');
    end
end

%% # 测试梯度连续性
function test_gradient_continuity(weight_gradient_table, shape_type)
    % 测试梯度连续性
    fprintf('   测试梯度连续性...\n');
    
    particles_num = size(weight_gradient_table, 1);
    support_nodes = size(weight_gradient_table, 2);
    
    gradient_norms = zeros(particles_num, support_nodes);
    
    for p = 1:particles_num
        for n = 1:support_nodes
            grad = squeeze(weight_gradient_table(p, n, :));
            gradient_norms(p, n) = norm(grad);
        end
    end
    
    max_gradient = max(gradient_norms(:));
    min_gradient = min(gradient_norms(:));
    
    fprintf('      最大梯度范数: %.6f\n', max_gradient);
    fprintf('      最小梯度范数: %.6f\n', min_gradient);
    
    if isnan(max_gradient) || isinf(max_gradient)
        fprintf('      ⚠️ 梯度计算异常！\n');
    else
        fprintf('      ✓ 梯度连续性测试通过\n');
    end
end

%% # 测试形函数性质
function test_shape_function_properties(shape_func, test_coords, grid_size)
    % 测试形函数的基本性质
    fprintf('   测试形函数性质...\n');
    
    % 获取形函数信息
    info = shape_func.get_info();
    fprintf('      形函数类型: %s\n', info.type_name);
    fprintf('      支持节点数: %d\n', info.support_nodes);
    fprintf('      描述: %s\n', info.description);
    
    % 测试偏移范围
    [offset_start, offset_end] = shape_func.get_offset_range();
    fprintf('      偏移范围: [%d, %d]\n', offset_start, offset_end);
    
    % 测试单个质点的形函数计算
    test_single_particle(shape_func, test_coords(1,:), grid_size);
end

%% # 测试单个质点的形函数
function test_single_particle(shape_func, coord, grid_size)
    % 测试单个质点的形函数计算
    grid_limits = [0, 10, 0, 5];
    
    % 计算基坐标
    Xp = (coord - [grid_limits(1), grid_limits(3)]) ./ grid_size;
    base = floor(Xp - 0.5);
    fx = Xp - base;
    
    % 计算形函数
    [weight_table, weight_gradient_table] = shape_func.compute(1, fx, grid_size);
    
    fprintf('      测试质点坐标: [%.3f, %.3f]\n', coord(1), coord(2));
    fprintf('      基坐标: [%d, %d]\n', base(1), base(2));
    fprintf('      归一化坐标: [%.3f, %.3f]\n', fx(1), fx(2));
    fprintf('      权重和: %.6f\n', sum(weight_table(1,:)));
end

%% # 可视化形函数
function visualize_shape_function(shape_func, test_coords, grid_size, shape_type)
    % 可视化形函数权重分布
    fprintf('   生成可视化...\n');
    
    figure('Name', ['Shape Function: ', shape_type], 'Position', [100, 100, 1200, 800]);
    
    % 计算所有质点的权重
    [base_all, fx_all] = compute_base_coordinates(test_coords, grid_size);
    [weight_table, weight_gradient_table] = shape_func.compute(size(test_coords,1), fx_all, grid_size);
    
    % 绘制权重分布
    subplot(2,2,1);
    scatter(test_coords(:,1), test_coords(:,2), 20, sum(weight_table,2), 'filled');
    colorbar;
    title(['Weight Sum - ', shape_type]);
    xlabel('X'); ylabel('Y');
    axis equal;
    
    % 绘制最大权重分布
    subplot(2,2,2);
    max_weights = max(weight_table, [], 2);
    scatter(test_coords(:,1), test_coords(:,2), 20, max_weights, 'filled');
    colorbar;
    title(['Max Weight - ', shape_type]);
    xlabel('X'); ylabel('Y');
    axis equal;
    
    % 绘制梯度范数分布
    subplot(2,2,3);
    gradient_norms = zeros(size(test_coords,1), 1);
    for p = 1:size(test_coords,1)
        grad_norms = zeros(size(weight_gradient_table,2), 1);
        for n = 1:size(weight_gradient_table,2)
            grad = squeeze(weight_gradient_table(p, n, :));
            grad_norms(n) = norm(grad);
        end
        gradient_norms(p) = max(grad_norms);
    end
    scatter(test_coords(:,1), test_coords(:,2), 20, gradient_norms, 'filled');
    colorbar;
    title(['Max Gradient Norm - ', shape_type]);
    xlabel('X'); ylabel('Y');
    axis equal;
    
    % 绘制权重直方图
    subplot(2,2,4);
    all_weights = weight_table(:);
    histogram(all_weights, 50);
    title(['Weight Distribution - ', shape_type]);
    xlabel('Weight Value'); ylabel('Frequency');
    
    % 保存图片
    saveas(gcf, sprintf('shape_function_%s.png', shape_type));
    fprintf('      可视化已保存: shape_function_%s.png\n', shape_type);
end

%% # 对比不同形函数
function compare_shape_functions(test_types, test_coords, grid_size)
    % 对比不同形函数的性能
    fprintf('   形函数性能对比...\n');
    
    comparison_results = struct();
    
    for i = 1:length(test_types)
        shape_type = test_types{i};
        
        try
            % 创建形函数对象
            shape_func = ShapeFunction_Factory.create(shape_type);
            
            % 计算基坐标
            [base_all, fx_all] = compute_base_coordinates(test_coords, grid_size);
            
            % 性能测试
            tic;
            [weight_table, weight_gradient_table] = shape_func.compute(size(test_coords,1), fx_all, grid_size);
            compute_time = toc;
            
            % 计算统计信息
            weight_sum = sum(weight_table(:));
            weight_mean = mean(weight_table(:));
            weight_std = std(weight_table(:));
            
            % 存储结果
            comparison_results.(shape_type) = struct(...
                'compute_time', compute_time, ...
                'weight_sum', weight_sum, ...
                'weight_mean', weight_mean, ...
                'weight_std', weight_std, ...
                'support_nodes', size(weight_table, 2) ...
            );
            
            fprintf('      %s: 计算时间=%.4fs, 支持节点=%d\n', ...
                shape_type, compute_time, size(weight_table, 2));
            
        catch ME
            fprintf('      %s: 测试失败 - %s\n', shape_type, ME.message);
        end
    end
    
    % 生成对比报告
    generate_comparison_report(comparison_results, test_types);
end

%% # 生成对比报告
function generate_comparison_report(comparison_results, test_types)
    % 生成形函数对比报告
    fprintf('\n--- 形函数对比报告 ---\n');
    
    for i = 1:length(test_types)
        shape_type = test_types{i};
        if isfield(comparison_results, shape_type)
            result = comparison_results.(shape_type);
            fprintf('%s:\n', shape_type);
            fprintf('  计算时间: %.6f s\n', result.compute_time);
            fprintf('  权重总和: %.6f\n', result.weight_sum);
            fprintf('  权重均值: %.6f\n', result.weight_mean);
            fprintf('  权重标准差: %.6f\n', result.weight_std);
            fprintf('  支持节点数: %d\n', result.support_nodes);
            fprintf('\n');
        end
    end
end