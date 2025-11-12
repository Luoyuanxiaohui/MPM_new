% 路径设置脚本
% 实现MPM项目所有模块路径的统一管理
% 确保所有核心类和工具类都能正确加载
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================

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
addpath(fullfile(current_dir, 'Projection'));
addpath(fullfile(current_dir, 'Utilities'));
addpath(fullfile(current_dir, 'Utilities/ShapeFunctions'));
addpath(fullfile(current_dir, 'Utilities/Mapping'));
addpath(fullfile(current_dir, 'Utilities/Boundary'));
addpath(fullfile(current_dir, 'Example'));
addpath(fullfile(current_dir, 'Example/SlopeAnalysis'));

% 显示添加的路径
fprintf('已添加以下路径到MATLAB路径:\n');
fprintf('  - %s\n', fullfile(current_dir, 'Core'));
fprintf('  - %s\n', fullfile(current_dir, 'Solvers'));
fprintf('  - %s\n', fullfile(current_dir, 'Materials'));
fprintf('  - %s\n', fullfile(current_dir, 'DataIO'));
fprintf('  - %s\n', fullfile(current_dir, 'Visualization'));
fprintf('  - %s\n', fullfile(current_dir, 'PostProcessing'));
fprintf('  - %s\n', fullfile(current_dir, 'Projection'));
fprintf('  - %s\n', fullfile(current_dir, 'Utilities'));
fprintf('  - %s\n', fullfile(current_dir, 'Utilities/ShapeFunctions'));
fprintf('  - %s\n', fullfile(current_dir, 'Utilities/Mapping'));
fprintf('  - %s\n', fullfile(current_dir, 'Utilities/Boundary'));
fprintf('  - %s\n', fullfile(current_dir, 'Example'));
fprintf('  - %s\n', fullfile(current_dir, 'Example/SlopeAnalysis'));
fprintf('\n路径设置完成！\n');

% 检查关键文件是否存在
fprintf('\n检查关键文件...\n');
files_to_check = {
    'Core/MPM_Simulation.m',
    'Core/Grid_2D.m',
    'Core/Particle_2D.m',
    'Materials/Constitutive_Model_Base.m',
    'Materials/Elastic_Model.m',
    'Materials/MohrCoulomb_Model.m',
    'Materials/Constitutive_Model_Factory.m',
    'Materials/Material_Parameters.m',
    'Visualization/PlotConfig.m',
    'Projection/ProjectionScheme.m',
    'Projection/ProjectionGrid_2D.m',
    'Utilities/ShapeFunctions/ShapeFunction_Base.m',
    'Utilities/ShapeFunctions/Standard_ShapeFunction.m',
    'Utilities/ShapeFunctions/BsplineLinear_ShapeFunction.m',
    'Utilities/ShapeFunctions/BsplineQuadratic_ShapeFunction.m',
    'Utilities/ShapeFunctions/GIMP_ShapeFunction.m',
    'Utilities/ShapeFunctions/ShapeFunction_Factory.m',
    'Utilities/Mapping/Standard_Mapping.m',
    'Utilities/Mapping/APIC_Mapping.m',
    'Utilities/Mapping/Mapping_Factory.m',
    'Utilities/Boundary/Boundary_Conditions.m',
    'DataIO/HDF5OutputManager.m',
    'DataIO/VTKOutputManager.m',
    'DataIO/JSONOutputManager.m',
    'DataIO/MATOutputManager.m',
    'DataIO/DirectoryManager.m',
    'DataIO/OutputManagerBase.m',
    'DataIO/OutputManagerFactory.m',
    'Solvers/MPM_Explicit_Solver_2D.m',
    'Visualization/PlotConfig.m',
    'Visualization/VisualizerBase.m',
    'Visualization/VisualizerFactory.m',
    'Visualization/RealtimeAnimationManager.m',
    'Visualization/StaticVisualizer.m',
    'Visualization/AnalysisVisualizer.m',
    'Visualization/AnimationGenerator.m',
    'Example/SlopeAnalysis/SRF_Analysis.m',
    'Example/SlopeAnalysis/LEM_Comparison.m'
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