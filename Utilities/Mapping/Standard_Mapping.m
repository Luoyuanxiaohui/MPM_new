% 标准MPM映射策略类
% 实现标准MPM映射算法 (PIC/MUSL)
% 基于Zhou2025论文的标准MPM算法实现
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月11日
% ================================================================

classdef Standard_Mapping < Mapping_Base
    %% # 标准MPM映射策略类

    methods (Static)
        %% # 获取映射策略信息
        function info = get_mapping_info()
            % get_mapping_info - 获取标准映射策略信息
            %
            % 语法:
            %   info = Standard_Mapping.get_mapping_info()
            %
            % 输出参数:
            %   info - 映射策略信息结构体

            info = struct();
            info.type_name = 'standard';
            info.description = '标准MPM映射 (PIC/MUSL算法)';
            info.algorithm = 'PIC/MUSL';
            info.accuracy = '中等';
            info.stability = '条件稳定';
            info.implementation = '已实现';
        end
    end

    methods
        %% # P2G映射方法 - 向量化优化版本
        function [Grid, performance_time] = particle_to_grid(obj, Grid, Particle, weight_table, weight_gradient_table, base_all, gravity, dtime, shape_func)
            % particle_to_grid - 实现优化的P2G映射
            %
            % 语法:
            %   [Grid, performance_time] = obj.particle_to_grid(Grid, Particle, weight_table, weight_gradient_table, base_all, gravity, dtime, shape_func)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   weight_table - 形函数权重表
            %   weight_gradient_table - 形函数梯度表
            %   base_all - 所有质点的基节点索引
            %   gravity - 重力加速度向量
            %   dtime - 时间步长
            %   shape_func - 形状函数对象
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %   performance_time - 计算时间
            %
            % 说明:
            %   实现质点到网格的映射，使用向量化优化减少循环开销
            tic;

            % 重置网格节点质量、动量和力
            Grid = Grid.reset_grid_mass_momentum_force();

            particles_num = Particle.particles_num;

            % 预计算应力张量 - 直接使用应力向量，避免构建完整张量
            stress_xx = Particle.particle_stress(:, 1);
            stress_yy = Particle.particle_stress(:, 2);
            stress_xy = Particle.particle_stress(:, 4);

            % 预计算所有质点的有效索引和权重 - 向量化优化
            offset_range = Mapping_Base.precompute_offset_range(shape_func);
            shape_info = shape_func.get_info();
            max_support_nodes = shape_info.support_nodes;
            
            % 预分配批量处理数组 - 内存预分配优化
            particle_mass = Particle.particle_mass;
            particle_velocity = Particle.particle_velocity;
            particle_acceleration = Particle.particle_acceleration;
            particle_volume = Particle.particle_volume;

            % 批量处理所有质点 - 向量化优化
            for p = 1:particles_num
                base = base_all(p, :);

                % 使用基类方法预计算有效节点
                [actual_indices, actual_weights, actual_gradients, valid_count] = ...
                    Mapping_Base.precompute_valid_nodes(Grid, base, weight_table, weight_gradient_table, max_support_nodes, offset_range, p);

                % 批量处理有效节点 - 向量化优化版本
                if valid_count > 0
                    % 批量计算质量贡献 - 向量化
                    mass_contributions = actual_weights * particle_mass(p);

                    % 质量映射 - 向量化
                    Grid.grid_mass(actual_indices) = Grid.grid_mass(actual_indices) + mass_contributions;

                    % 速度映射（带质量权重）- 向量化
                    velocity_x = mass_contributions * particle_velocity(p,1);
                    velocity_y = mass_contributions * particle_velocity(p,2);
                    Grid.grid_velocity(actual_indices, 1) = Grid.grid_velocity(actual_indices, 1) + velocity_x;
                    Grid.grid_velocity(actual_indices, 2) = Grid.grid_velocity(actual_indices, 2) + velocity_y;

                    % 加速度映射（带质量权重）- 向量化
                    acceleration_x = mass_contributions * particle_acceleration(p,1);
                    acceleration_y = mass_contributions * particle_acceleration(p,2);
                    Grid.grid_acceleration(actual_indices, 1) = Grid.grid_acceleration(actual_indices, 1) + acceleration_x;
                    Grid.grid_acceleration(actual_indices, 2) = Grid.grid_acceleration(actual_indices, 2) + acceleration_y;

                    % 重力力映射 - 向量化
                    gravity_x = mass_contributions * gravity(1);
                    gravity_y = mass_contributions * gravity(2);
                    Grid.grid_external_force(actual_indices, 1) = Grid.grid_external_force(actual_indices, 1) + gravity_x;
                    Grid.grid_external_force(actual_indices, 2) = Grid.grid_external_force(actual_indices, 2) + gravity_y;

                    % 应力力映射 - 优化内层循环
                    p_volume = particle_volume(p);
                    sigma_xx = stress_xx(p);
                    sigma_yy = stress_yy(p);
                    sigma_xy = stress_xy(p);

                    for k = 1:valid_count
                        grad_x = actual_gradients(k, 1);
                        grad_y = actual_gradients(k, 2);

                        % 应力力分量：σ_ij * ∂N_I/∂x_j
                        stress_force_x = p_volume * (sigma_xx * grad_x + sigma_xy * grad_y);
                        stress_force_y = p_volume * (sigma_xy * grad_x + sigma_yy * grad_y);

                        % 更新内部力
                        Grid.grid_internal_force(actual_indices(k), 1) = Grid.grid_internal_force(actual_indices(k), 1) + stress_force_x;
                        Grid.grid_internal_force(actual_indices(k), 2) = Grid.grid_internal_force(actual_indices(k), 2) + stress_force_y;
                    end
                end
            end

            % 归一化速度、加速度并计算位移增量 - 向量化优化
            valid_nodes = find(Grid.grid_mass > 1e-16);

            if ~isempty(valid_nodes)
                % 归一化速度 - 向量化
                Grid.grid_velocity(valid_nodes, 1) = Grid.grid_velocity(valid_nodes, 1) ./ Grid.grid_mass(valid_nodes);
                Grid.grid_velocity(valid_nodes, 2) = Grid.grid_velocity(valid_nodes, 2) ./ Grid.grid_mass(valid_nodes);

                % 归一化加速度 - 向量化
                Grid.grid_acceleration(valid_nodes, 1) = Grid.grid_acceleration(valid_nodes, 1) ./ Grid.grid_mass(valid_nodes);
                Grid.grid_acceleration(valid_nodes, 2) = Grid.grid_acceleration(valid_nodes, 2) ./ Grid.grid_mass(valid_nodes);

                % 计算网格位移增量 - 向量化
                Grid.grid_displacement(valid_nodes, 1) = Grid.grid_velocity(valid_nodes, 1) * dtime + 0.5 * Grid.grid_acceleration(valid_nodes, 1) * dtime^2;
                Grid.grid_displacement(valid_nodes, 2) = Grid.grid_velocity(valid_nodes, 2) * dtime + 0.5 * Grid.grid_acceleration(valid_nodes, 2) * dtime^2;
            end

            performance_time = toc;
        end

        %% # G2P映射方法 - 向量化优化版本
        function [Particle, performance_time] = grid_to_particle(obj, Grid, Particle, weight_table, weight_gradient_table, base_all, Xp_all, dtime, shape_func)
            % grid_to_particle - 实现优化的G2P映射
            %
            % 语法:
            %   [Particle, performance_time] = obj.grid_to_particle(Grid, Particle, weight_table, weight_gradient_table, base_all, Xp_all, dtime, shape_func)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   weight_table - 形函数权重表
            %   weight_gradient_table - 形函数梯度表
            %   base_all - 所有质点的基节点索引
            %   Xp_all - 所有质点的相对坐标
            %   dtime - 时间步长
            %   shape_func - 形状函数对象
            %
            % 输出参数:
            %   Particle - 更新后的Particle_2D对象
            %   performance_time - 计算时间
            %
            % 说明:
            %   实现网格到质点的映射，使用向量化优化减少循环开销
            tic;

            particles_num = Particle.particles_num;

            % 预分配内存 - 优化版本（明确数据类型，适合Taichi迁移）
            new_velocities = zeros(particles_num, 2, 'double');
            displacement_increments = zeros(particles_num, 2, 'double');
            displacement_gradients = zeros(2, 2, particles_num, 'double');  % 位移梯度
            new_accelerations = zeros(particles_num, 2, 'double');

            % 预计算形状函数参数
            shape_info = shape_func.get_info();
            max_support_nodes = shape_info.support_nodes;
            offset_range = Mapping_Base.precompute_offset_range(shape_func);

            % 批量处理所有质点 - 向量化优化
            for p = 1:particles_num
                base = base_all(p, :);

                % 使用基类方法预计算有效节点（仅需要索引和权重）
                [actual_indices, actual_weights, ~, valid_count] = ...
                    Mapping_Base.precompute_valid_nodes(Grid, base, weight_table, weight_gradient_table, max_support_nodes, offset_range, p);

                % 批量处理有效节点 - 向量化优化版本
                if valid_count > 0
                    % 预计算网格物理量 - 一次性获取
                    grid_velocities = Grid.grid_velocity(actual_indices, :);
                    grid_accelerations = Grid.grid_acceleration(actual_indices, :);
                    grid_displacements = Grid.grid_displacement(actual_indices, :);

                    % 向量化计算速度、加速度、位移增量
                    ve = sum(actual_weights .* grid_velocities, 1);
                    ac = sum(actual_weights .* grid_accelerations, 1);
                    du = sum(actual_weights .* grid_displacements, 1);

                    % 向量化计算位移梯度
                    displacement_gradient = zeros(2, 2);
                    local_idx = 1;
                    for k = 1:valid_count
                        % 最优直接索引方式：直接访问梯度分量
                        grad_x = weight_gradient_table(p, local_idx, 1);  % 直接访问x分量
                        grad_y = weight_gradient_table(p, local_idx, 2);  % 直接访问y分量

                        % 根据Zhou2025公式(111)计算位移梯度: Δu_i,j(x) = ∑_I Δu_iI * ∂N_I(x)/∂x_j
                        displacement_gradient(1,1) = displacement_gradient(1,1) + grid_displacements(k,1) * grad_x;
                        displacement_gradient(1,2) = displacement_gradient(1,2) + grid_displacements(k,1) * grad_y;
                        displacement_gradient(2,1) = displacement_gradient(2,1) + grid_displacements(k,2) * grad_x;
                        displacement_gradient(2,2) = displacement_gradient(2,2) + grid_displacements(k,2) * grad_y;

                        local_idx = local_idx + 1;
                    end

                    new_velocities(p, :) = ve;
                    new_accelerations(p, :) = ac;
                    displacement_increments(p, :) = du;
                    displacement_gradients(:,:,p) = displacement_gradient;
                end
            end

            % 批量更新质点信息 - 完全向量化
            Particle.particle_velocity = new_velocities;
            Particle.particle_acceleration = new_accelerations;
            Particle.particles_coord = Particle.particles_coord + displacement_increments;

            % 批量更新变形梯度 F - 向量化优化
            for p = 1:particles_num
                % 最优直接索引方式：直接访问变形梯度分量
                F_old = [Particle.particle_F(p, 1), Particle.particle_F(p, 3);  % [F11, F12]
                        Particle.particle_F(p, 2), Particle.particle_F(p, 4)]; % [F21, F22]
                % 优化：避免重复创建eye(2)矩阵，直接构造增量矩阵
                displacement_gradient = displacement_gradients(:,:,p);
                deformation_gradient_increment = [1 + displacement_gradient(1,1), displacement_gradient(1,2);
                                                displacement_gradient(2,1), 1 + displacement_gradient(2,2)];
                F_new = deformation_gradient_increment * F_old;
                Particle.particle_F(p, :) = [F_new(1,1), F_new(2,1), F_new(1,2), F_new(2,2)];
                Particle.particle_J(p) = det(F_new);
            end

            % 计算应变增量并存储在质点对象中 - 向量化优化
            Particle.particle_strain_increment = zeros(particles_num, 4);
            for p = 1:particles_num
                displacement_gradient = displacement_gradients(:,:,p);
                strain_increment_tensor = 0.5 * (displacement_gradient + displacement_gradient');  % 对称化位移梯度
                % 4分量应变增量: [Δε_xx, Δε_yy, Δε_xy, Δε_z]，其中Δε_z = 0 (平面应变假设)
                Particle.particle_strain_increment(p, :) = [strain_increment_tensor(1,1), strain_increment_tensor(2,2), strain_increment_tensor(1,2), 0];

                % 更新总应变: ε^{t+Δt} = ε^t + Δε
                Particle.particle_strain(p, :) = Particle.particle_strain(p, :) + Particle.particle_strain_increment(p, :);
            end

            performance_time = toc;
        end

    end
end
