% Test_ShapeFunctions - 形函数单元测试
% 验证所有形函数实现的正确性
%
% 作者: Zi-Qi Luo
% 创建时间: 2025年11月13日
% ================================================================
function Test_ShapeFunctions()
    % Test_ShapeFunctions - 形函数单元测试
    %
    % 语法:
    %   Test_ShapeFunctions()
    %
    % 说明:
    %   验证所有形函数实现的正确性，包括权重归一化和梯度计算
    
    fprintf('开始形函数单元测试...\n\n');
    
    % 测试参数
    test_points = [0, 0; 0.5, 0.5; 1, 1]; % 测试点坐标
    tolerance = 1e-10; % 容差
    
    % 测试的形函数类型
    shape_function_types = {
        'standard', '标准线性形函数';
        'bspline_linear', '线性B样条形函数';
        'bspline_quadratic', '二次B样条形函数';
        'gimp', 'GIMP形函数';
    };
    
    total_tests = 0;
    passed_tests = 0;
    
    for i = 1:size(shape_function_types, 1)
        shape_type = shape_function_types{i,1};
        shape_desc = shape_function_types{i,2};
        
        fprintf('=== 测试 %s (%s) ===\n', shape_desc, shape_type);
        
        try
            % 创建形函数对象
            shape_function = ShapeFunction_Factory.create(shape_type);
            
            % 测试1: 权重归一化
            test_passed = test_weight_normalization(shape_function, test_points, tolerance);
            total_tests = total_tests + 1;
            if test_passed
                passed_tests = passed_tests + 1;
                fprintf('  ✓ 权重归一化测试通过\n');
            else
                fprintf('  ✗ 权重归一化测试失败\n');
            end
            
            % 测试2: 梯度计算
            test_passed = test_gradient_calculation(shape_function, test_points, tolerance);
            total_tests = total_tests + 1;
            if test_passed
                passed_tests = passed_tests + 1;
                fprintf('  ✓ 梯度计算测试通过\n');
            else
                fprintf('  ✗ 梯度计算测试失败\n');
            end
            
            % 测试3: 形函数值范围
            test_passed = test_value_range(shape_function, test_points);
            total_tests = total_tests + 1;
            if test_passed
                passed_tests = passed_tests + 1;
                fprintf('  ✓ 形函数值范围测试通过\n');
            else
                fprintf('  ✗ 形函数值范围测试失败\n');
            end
            
        catch ME
            fprintf('  ✗ 测试失败: %s\n', ME.message);
            total_tests = total_tests + 3; % 三个测试都失败
        end
        
        fprintf('\n');
    end
    
    % 显示测试结果
    fprintf('=== 形函数测试结果 ===\n');
    fprintf('总测试数: %d\n', total_tests);
    fprintf('通过测试: %d\n', passed_tests);
    fprintf('失败测试: %d\n', total_tests - passed_tests);
    fprintf('成功率: %.1f%%\n', (passed_tests / total_tests) * 100);
    
    if passed_tests == total_tests
        fprintf('\n🎉 所有形函数测试通过!\n');
    else
        fprintf('\n⚠️ 部分形函数测试失败，请检查实现。\n');
    end
end

function test_passed = test_weight_normalization(shape_function, test_points, tolerance)
    % test_weight_normalization - 测试权重归一化
    %
    % 输入参数:
    %   shape_function - 形函数对象
    %   test_points - 测试点坐标
    %   tolerance - 容差
    %
    % 输出参数:
    %   test_passed - 测试是否通过
    
    test_passed = true;
    
    for i = 1:size(test_points, 1)
        point = test_points(i, :);
        
        % 计算形函数权重
        [weights, ~] = shape_function.evaluate(point);
        
        % 检查权重和是否为1
        weight_sum = sum(weights);
        if abs(weight_sum - 1.0) > tolerance
            fprintf('    点 [%.1f, %.1f] 权重和 = %.6f (期望: 1.0)\n', ...
                point(1), point(2), weight_sum);
            test_passed = false;
        end
    end
end

function test_passed = test_gradient_calculation(shape_function, test_points, tolerance)
    % test_gradient_calculation - 测试梯度计算
    %
    % 输入参数:
    %   shape_function - 形函数对象
    %   test_points - 测试点坐标
    %   tolerance - 容差
    %
    % 输出参数:
    %   test_passed - 测试是否通过
    
    test_passed = true;
    
    for i = 1:size(test_points, 1)
        point = test_points(i, :);
        
        % 计算形函数梯度和权重
        [weights, gradients] = shape_function.evaluate(point);
        
        % 检查梯度维度
        if size(gradients, 1) ~= length(weights) || size(gradients, 2) ~= 2
            fprintf('    梯度维度不正确\n');
            test_passed = false;
            continue;
        end
        
        % 检查梯度值是否合理（非NaN，非Inf）
        if any(isnan(gradients(:))) || any(isinf(gradients(:)))
            fprintf('    梯度包含NaN或Inf值\n');
            test_passed = false;
        end
    end
end

function test_passed = test_value_range(shape_function, test_points)
    % test_value_range - 测试形函数值范围
    %
    % 输入参数:
    %   shape_function - 形函数对象
    %   test_points - 测试点坐标
    %
    % 输出参数:
    %   test_passed - 测试是否通过
    
    test_passed = true;
    
    for i = 1:size(test_points, 1)
        point = test_points(i, :);
        
        % 计算形函数权重
        [weights, ~] = shape_function.evaluate(point);
        
        % 检查权重值范围 [0, 1]
        if any(weights < 0) || any(weights > 1)
            fprintf('    权重值超出范围 [0, 1]\n');
            test_passed = false;
        end
    end
end

% 如果直接运行此脚本，自动执行测试
if ~exist('test_points', 'var')
    Test_ShapeFunctions();
end