% 动量方程求解函数
% 实现MPM方法中的动量方程求解
% 基于Zhou2025论文的动量方程求解算法
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================

function [Grid, Particle] = MPM_Solve_Momentum(Grid, Particle, dtime)
% MPM_Solve_Momentum - 动量方程求解函数
%
% 语法:
%   [Grid, Particle] = MPM_Solve_Momentum(Grid, Particle, dtime)
%
% 输入参数:
%   Grid - Grid_2D对象
%   Particle - Particle_2D对象
%   dtime - 时间步长
%
% 输出参数:
%   Grid - 更新后的Grid_2D对象
%   Particle - 更新后的Particle_2D对象
%
% 说明:
%   求解MPM动量方程，包括阻尼力计算和速度更新

% 获取阻尼系数
damping = Grid.damping_coefficient;

% 保存前一时刻的加速度
old_acceleration = Grid.grid_acceleration;

% 遍历所有网格节点
for i = 1:Grid.grid_node_num
    if Grid.grid_mass(i) > 1e-16
        % 计算净力（外力 - 内力）
        net_force_x = Grid.grid_external_force(i, 1) - Grid.grid_internal_force(i, 1);
        net_force_y = Grid.grid_external_force(i, 2) - Grid.grid_internal_force(i, 2);

        % 如果阻尼系数大于0，计算阻尼力
        if damping > 0
            net_force_x = net_force_x - damping * abs(net_force_x) * sign(Grid.grid_velocity(i, 1));
            net_force_y = net_force_y - damping * abs(net_force_y) * sign(Grid.grid_velocity(i, 2));
        end
        % zhou(2025)公式18-1 步骤6
        % 计算新时刻的加速度: ẍᵢᴵᵗ⁺Δᵗ = mᵢᴵ⁻¹(fᵢᴵᵉˣᵗ - fᵢᴵⁱⁿᵗ)
        eps = 1e-16;
        new_acceleration_x = net_force_x / (Grid.grid_mass(i) + eps);
        new_acceleration_y = net_force_y / (Grid.grid_mass(i) + eps);

        % 更新加速度
        Grid.grid_acceleration(i, 1) = new_acceleration_x;
        Grid.grid_acceleration(i, 2) = new_acceleration_y;

        % zhou(2025)公式18-2 步骤6
        % 使用前后加速度平均值更新速度: ẋᵢᴵᵗ⁺Δᵗ = ẋᵢᴵᵗ + ½(ẍᵢᴵᵗ + ẍᵢᴵᵗ⁺Δᵗ)Δt
        avg_acceleration_x = 0.5 * (old_acceleration(i, 1) + new_acceleration_x);
        avg_acceleration_y = 0.5 * (old_acceleration(i, 2) + new_acceleration_y);

        Grid.grid_velocity(i, 1) = Grid.grid_velocity(i, 1) + avg_acceleration_x * dtime;
        Grid.grid_velocity(i, 2) = Grid.grid_velocity(i, 2) + avg_acceleration_y * dtime;

        % 更新总力属性
        Grid.grid_force(i, 1) = net_force_x;
        Grid.grid_force(i, 2) = net_force_y;
    end
end


end