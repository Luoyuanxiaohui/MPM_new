function PostProcess_Beam()
%% # 梁模型后处理脚本 - 使用新的模块化架构
clear; clc;

fprintf('=== 梁模型后处理 ===\n\n');

%% 1. 设置路径
fprintf('1. 设置路径...\n');
setup_paths();

%% 2. 检查输出目录
possible_dirs = {'./output'};
output_dir = '';
for i = 1:length(possible_dirs)
    if exist(possible_dirs{i}, 'dir')
        output_dir = possible_dirs{i};
        break;
    end
end

if isempty(output_dir)
    error('输出目录不存在，请先运行模拟。尝试的目录: %s', strjoin(possible_dirs, ', '));
end

fprintf('   使用输出目录: %s\n', output_dir);

%% 3. 检查HDF5文件
h5_file = sprintf('%s/mpm_simulation.h5', output_dir);
if ~exist(h5_file, 'file')
    error('HDF5文件不存在，请先运行模拟');
end

%% 4. 从HDF5文件读取网格信息
fprintf('2. 读取网格信息...\n');
try
    grid_limits = h5read(h5_file, '/metadata/grid_limits');
    grid_size = h5read(h5_file, '/metadata/grid_size');
    particles_num = h5read(h5_file, '/metadata/particles_num');
    total_steps = h5read(h5_file, '/metadata/total_steps');

    % 创建网格对象用于绘图
    Grid = Grid_2D(grid_size, grid_limits);
    fprintf('   网格信息读取成功: %d x %d 网格节点\n', Grid.gridnum_x+1, Grid.gridnum_y+1);
    fprintf('   质点数量: %d\n', particles_num);
    fprintf('   总步数: %d\n', total_steps);
catch ME
    error('无法读取HDF5文件中的网格信息: %s', ME.message);
end

% %% 5. 绘制力-位移曲线
% fprintf('3. 绘制力-位移曲线...\n');
% try
%     Visualizer.plot_force_displacement(Grid, [], output_dir);
%     fprintf('   力-位移曲线绘制完成\n');
% catch ME
%         error_ME = MException('MPM:ForceDisplacementError', '无法绘制力-位移曲线: %s', ME.message);
%         throw(error_ME);
% end

%% 6. 生成动画
fprintf('4. 生成动画...\n');
try
    Visualizer.generate_animation('stress_xx', Grid, output_dir, 10);
    fprintf('   动画生成完成\n');
catch ME
    error_ME = MException('MPM:AnimationError', '无法生成动画: %s', ME.message);
    throw(error_ME);
end

%% 7. 绘制最终状态云图
fprintf('5. 绘制最终状态云图...\n');
try
    Visualizer.plot_timestep_cloud(total_steps, 'stress_xx', Grid, output_dir);
    fprintf('   最终状态云图绘制完成\n');
catch ME
    error_ME = MException('MPM:CloudPlotError', '无法绘制最终状态云图: %s', ME.message);
    throw(error_ME);
end

%% 8. 绘制其他物理量云图
fprintf('6. 绘制其他物理量云图...\n');
try
    % 绘制速度云图
    Visualizer.plot_timestep_cloud(total_steps, 'velocity_y', Grid, output_dir);
    fprintf('   速度云图绘制完成\n');

    % 绘制应变云图
    Visualizer.plot_timestep_cloud(total_steps, 'strain_xx', Grid, output_dir);
    fprintf('   应变云图绘制完成\n');
catch ME
    error_ME = MException('MPM:MultiCloudPlotError', '无法绘制其他物理量云图: %s', ME.message);
    throw(error_ME);
end

fprintf('\n=== 后处理完成 ===\n');
fprintf('所有后处理结果已保存到 %s 目录中\n', output_dir);

end