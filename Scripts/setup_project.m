% setup_project - MPM项目路径设置脚本
% 自动添加项目所有模块路径到MATLAB路径
%
% 作者: Zi-Qi Luo
% 创建时间: 2025年11月13日
% ================================================================
function setup_project()
    % setup_project - 设置MPM项目路径
    %
    % 语法:
    %   setup_project()
    %
    % 说明:
    %   自动添加项目所有模块路径到MATLAB路径，确保所有功能模块可访问
    
    % 获取项目根目录
    project_root = fileparts(mfilename('fullpath'));
    project_root = fileparts(project_root); % 回到项目根目录
    
    fprintf('正在设置MPM项目路径...\n');
    
    % 定义需要添加的模块路径
    module_paths = {
        'Core',                    % 核心类
        'Solvers',                 % 求解器
        'Materials',               % 材料模型
        'Utilities',               % 工具类
        'Utilities/Core',          % 核心工具
        'Utilities/ErrorHandling', % 错误处理
        'Utilities/Performance',   % 性能管理
        'Utilities/Physics',       % 物理工具
        'Utilities/Boundary',      % 边界条件
        'Utilities/Mapping',       % 映射策略
        'Utilities/ShapeFunctions',% 形函数系统
        'DataIO',                  % 数据输入输出
        'Visualization',           % 可视化
        'Projection',              % 投影方案
        'Examples',                % 示例
        'PostProcessing',          % 后处理
        'Config',                  % 配置管理
        'Scripts',                 % 脚本文件
        'Tests',                   % 测试文件
        'Tests/UnitTests',         % 单元测试
        'Tests/IntegrationTests'   % 集成测试
    };
    
    % 添加所有模块路径
    added_paths = 0;
    for i = 1:length(module_paths)
        module_path = fullfile(project_root, module_paths{i});
        if exist(module_path, 'dir')
            addpath(module_path);
            added_paths = added_paths + 1;
            fprintf('  添加路径: %s\n', module_paths{i});
        else
            fprintf('  警告: 路径不存在 - %s\n', module_paths{i});
        end
    end
    
    
    fprintf('MPM项目路径设置完成! 共添加了 %d 个模块路径\n\n', added_paths);
    
    % 显示项目信息
    display_project_info(project_root);
end

function display_project_info(project_root)
    % display_project_info - 显示项目基本信息
    %
    % 输入参数:
    %   project_root - 项目根目录路径
    
    fprintf('=== MPM项目信息 ===\n');
    fprintf('项目根目录: %s\n', project_root);
    fprintf('项目版本: 基于MATLAB的MPM物质点法模拟系统\n');
    fprintf('主要功能模块:\n');
    
    % 检查主要模块状态
    modules = {
        'Core', '核心模拟类', 'Core/MPM_Simulation.m';
        'Solvers', '求解器实现', 'Solvers/MPM_Explicit_Solver_2D.m';
        'Materials', '材料模型', 'Materials/Constitutive_Model_Factory.m';
        'Utilities', '工具类', 'Utilities/Core/ConfigManager.m';
        'DataIO', '数据输入输出', 'DataIO/OutputManagerFactory.m';
        'Visualization', '可视化', 'Visualization/VisualizerFactory.m';
        'Examples', '示例案例', 'Examples/Test_Beam_New.m';
        'Config', '配置管理', 'Config/DefaultConfig.m';
    };
    
    for i = 1:size(modules, 1)
        module_path = fullfile(project_root, modules{i,3});
        if exist(module_path, 'file')
            status = '✓ 正常';
        else
            status = '✗ 缺失';
        end
        fprintf('  %s (%s): %s\n', modules{i,1}, modules{i,2}, status);
    end
    
    fprintf('\n快速开始:\n');
    fprintf('  1. 运行梁案例: Test_Beam_New()\n');
    fprintf('  2. 查看配置: config = DefaultConfig(); config.display_config()\n');
    fprintf('  3. 运行所有示例: run_all_examples()\n');
    fprintf('========================\n\n');
end
