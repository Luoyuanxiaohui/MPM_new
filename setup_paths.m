function setup_paths()
%% # 路径设置脚本 - 确保所有模块都能正确加载
% 运行此脚本以添加所有必要的路径

% 获取当前目录
current_dir = fileparts(mfilename('fullpath'));

% 添加所有子目录到MATLAB路径
addpath(fullfile(current_dir, 'Core'));
addpath(fullfile(current_dir, 'Solvers'));
addpath(fullfile(current_dir, 'Materials'));
addpath(fullfile(current_dir, 'DataIO'));
addpath(fullfile(current_dir, 'Visualization'));
addpath(fullfile(current_dir, 'PostProcessing'));
addpath(fullfile(current_dir, 'Utilities'));
addpath(fullfile(current_dir, 'Utilities/ShapeFunctions'));
addpath(fullfile(current_dir, 'Utilities/Mapping'));
addpath(fullfile(current_dir, 'Utilities/Boundary'));
addpath(fullfile(current_dir, 'Example'));

% 显示添加的路径
fprintf('已添加以下路径到MATLAB路径:\n');
fprintf('  - %s\n', fullfile(current_dir, 'Core'));
fprintf('  - %s\n', fullfile(current_dir, 'Solvers'));
fprintf('  - %s\n', fullfile(current_dir, 'Materials'));
fprintf('  - %s\n', fullfile(current_dir, 'DataIO'));
fprintf('  - %s\n', fullfile(current_dir, 'Visualization'));
fprintf('  - %s\n', fullfile(current_dir, 'PostProcessing'));
fprintf('  - %s\n', fullfile(current_dir, 'Utilities'));
fprintf('  - %s\n', fullfile(current_dir, 'Utilities/ShapeFunctions'));
fprintf('  - %s\n', fullfile(current_dir, 'Utilities/Mapping'));
fprintf('  - %s\n', fullfile(current_dir, 'Utilities/Boundary'));
fprintf('  - %s\n', fullfile(current_dir, 'Example'));
fprintf('\n路径设置完成！\n');

% 检查关键文件是否存在
fprintf('\n检查关键文件...\n');
files_to_check = {
    'Core/MPM_Simulation.m',
    'Core/Grid_2D.m',
    'Core/Particle_2D.m',
    'Materials/Constitutive_Model_Base.m',
    'Materials/Elastic_Model.m',
    'Materials/Elastoplastic_Model.m',
    'Materials/Constitutive_Model_Factory.m',
    'Materials/Material_Parameters.m',
    'Visualization/PlotConfig.m',
    'Utilities/ShapeFunctions/ShapeFunction_2D.m',
    'Utilities/Mapping/P2G_Mapping.m',
    'Utilities/Mapping/G2P_Mapping.m',
    'Utilities/Boundary/Boundary_Conditions.m',
    'DataIO/DataManager.m',
    'Solvers/MPM_Explicit_Solver_2D.m',
    'PostProcessing/PostProcess_Beam.m',
    'Visualization/Visualizer.m',
    'Visualization/PlotConfig.m'
    };

for i = 1:length(files_to_check)
    file_path = fullfile(current_dir, files_to_check{i});
    if exist(file_path, 'file')
        fprintf('  ✓ %s\n', files_to_check{i});
    else
        fprintf('  ✗ %s (缺失)\n', files_to_check{i});
    end
end

fprintf('\n所有路径设置完成，可以开始使用MPM求解器！\n');
end