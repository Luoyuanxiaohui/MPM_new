% 标准MPM映射策略类
% 实现标准MPM映射算法 (PIC/MUSL)
% 基于Zhou2025论文的标准MPM算法实现
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月11日
% ================================================================

classdef Standard_Mapping
    %% # 标准MPM映射策略类

    methods (Static)
        %% # 检查节点索引是否有效
        function [is_valid, index_whole] = check_node_validity(Grid, base, offset)
            % check_node_validity - 检查节点索引是否在有效范围内
            %
            % 语法:
            %   [is_valid, index_whole] = Standard_Mapping.check_node_validity(Grid, base, offset)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   base - 基节点索引 [i, j]
            %   offset - 偏移量 [di, dj]
            %
            % 输出参数:
            %   is_valid - 是否有效 (true/false)
            %   index_whole - 全局节点索引
            %
            % 说明:
            %   消除重复的边界检查代码，提高代码复用性
            
            index = base + offset;
            
            % 检查边界条件
            if all(index >= 0) && index(1) <= Grid.gridnum_x && index(2) <= Grid.gridnum_y
                index_whole = index(1) * (Grid.gridnum_y + 1) + index(2) + 1;
                if index_whole <= Grid.grid_node_num
                    is_valid = true;
                    return;
                end
            end
            
            is_valid = false;
            index_whole = 0;
        end
    end
    
    methods
        %% # P2G映射方法
        function [Grid, performance_time] = particle_to_grid(obj, Grid, Particle, weight_table, weight_gradient_table, base_all, gravity, dtime, shape_func)
            % particle_to_grid - 实现标准P2G映射
            %
            % 语法:
            %   [Grid, performance_time] = obj.particle_to_grid(Grid, Particle, weight_table, weight_gradient_table, base_all, gravity, dtime)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   weight_table - 形函数权重表
            %   weight_gradient_table - 形函数梯度表
            %   base_all - 所有质点的基节点索引
            %   gravity - 重力加速度向量
            %   dtime - 时间步长
            %
            % 输出参数:
            %   Grid - 更新后的Grid_2D对象
            %   performance_time - 计算时间
            %
            % 说明:
            %   实现质点到网格的映射，包括质量、速度、加速度、力等物理量的映射
            tic;

            % 重置网格节点质量、动量和力
            % zhou(2025)论文第一步
            Grid = Grid.reset_grid_mass_momentum_force();

            particles_num = Particle.particles_num;

            % 预计算应力张量 - 直接使用应力向量，避免构建完整张量
            % 应力格式: [σ_xx, σ_yy, σ_z, σ_xy] (4分量)
            stress_xx = Particle.particle_stress(:, 1);
            stress_yy = Particle.particle_stress(:, 2);
            stress_z = Particle.particle_stress(:, 3);  % σ_z是第3分量
            stress_xy = Particle.particle_stress(:, 4);  % σ_xy是第4分量

            % zhou(2025)论文第二步
            % 预计算所有质点的有效索引和权重 - 向量化优化
            % 预计算形状函数偏移范围（避免重复计算）
            [offset_start, offset_end] = shape_func.get_offset_range();
            offset_range = offset_start:offset_end;

            % 性能优化：预计算所有质点的有效索引和权重
            % 使用向量化操作减少循环开销
            % 预分配内存，避免在循环中重复分配
            particle_mass = Particle.particle_mass;
            particle_velocity = Particle.particle_velocity;
            particle_acceleration = Particle.particle_acceleration;
            particle_volume = Particle.particle_volume;
            
            % 性能优化：预分配固定大小数组，适合Taichi迁移
            max_support_nodes = (offset_end - offset_start + 1)^2;
            
            for p = 1:particles_num
                base = base_all(p, :);
                % 最优直接索引方式：直接使用应力分量计算，避免构建完整张量
                sigma_xx = stress_xx(p);
                sigma_yy = stress_yy(p);
                sigma_xy = stress_xy(p);

                % 预分配固定大小数组，避免动态增长
                valid_indices = zeros(max_support_nodes, 1);
                valid_weights = zeros(max_support_nodes, 1);
                valid_gradients = zeros(max_support_nodes, 2);
                valid_count = 0;

                idx = 1;
                for i = offset_range
                    for j = offset_range
                        offset = [i, j] - 1;  % 根据存档版本，偏移需要减1
                        weight = weight_table(p, idx);
                        % 最优直接索引方式：直接访问梯度分量
                        grad_x = weight_gradient_table(p, idx, 1);  % 直接访问x分量
                        grad_y = weight_gradient_table(p, idx, 2);  % 直接访问y分量
                        grad_weight = [grad_x, grad_y];             % 构建梯度向量

                        % 使用辅助方法检查节点有效性
                        [is_valid, index_whole] = Standard_Mapping.check_node_validity(Grid, base, offset);
                        
                        if is_valid
                            valid_count = valid_count + 1;
                            valid_indices(valid_count) = index_whole;
                            valid_weights(valid_count) = weight;
                            valid_gradients(valid_count, :) = grad_weight;
                        end
                        idx = idx + 1;
                    end
                end
                
                % 截取有效部分并处理有效节点
                if valid_count > 0
                    valid_indices = valid_indices(1:valid_count);
                    valid_weights = valid_weights(1:valid_count);
                    valid_gradients = valid_gradients(1:valid_count, :);

                    % 批量处理有效节点 - 向量化优化
                    % zhou(2025)公式16
                    
                    % 预计算质量贡献
                    mass_contributions = valid_weights * particle_mass(p);

                    % 质量映射 公式16-1 - 向量化
                    Grid.grid_mass(valid_indices) = Grid.grid_mass(valid_indices) + mass_contributions;

                    % 速度映射（带质量权重）- 向量化
                    velocity_x = mass_contributions * particle_velocity(p,1);
                    velocity_y = mass_contributions * particle_velocity(p,2);

                    Grid.grid_velocity(valid_indices, 1) = Grid.grid_velocity(valid_indices, 1) + velocity_x;
                    Grid.grid_velocity(valid_indices, 2) = Grid.grid_velocity(valid_indices, 2) + velocity_y;

                    % 加速度映射（带质量权重）- 向量化
                    acceleration_x = mass_contributions * particle_acceleration(p,1);
                    acceleration_y = mass_contributions * particle_acceleration(p,2);

                    Grid.grid_acceleration(valid_indices, 1) = Grid.grid_acceleration(valid_indices, 1) + acceleration_x;
                    Grid.grid_acceleration(valid_indices, 2) = Grid.grid_acceleration(valid_indices, 2) + acceleration_y;

                    % 重力力映射 - 向量化
                    gravity_x = mass_contributions * gravity(1);
                    gravity_y = mass_contributions * gravity(2);

                    % zhou(2025)表1-4 步骤5
                    Grid.grid_external_force(valid_indices, 1) = Grid.grid_external_force(valid_indices, 1) + gravity_x;
                    Grid.grid_external_force(valid_indices, 2) = Grid.grid_external_force(valid_indices, 2) + gravity_y;

                    % 应力力映射 - 最优直接索引方式
                    % zhou(2025)表1-3 步骤5
                    % 直接使用应力分量计算应力力，避免矩阵乘法
                    p_volume = particle_volume(p);
                    for k = 1:valid_count
                        grad_x = valid_gradients(k, 1);
                        grad_y = valid_gradients(k, 2);
                        
                        % 应力力分量：σ_ij * ∂N_I/∂x_j
                        stress_force_x = p_volume * (sigma_xx * grad_x + sigma_xy * grad_y);
                        stress_force_y = p_volume * (sigma_xy * grad_x + sigma_yy * grad_y);
                        
                        % 更新内部力
                        Grid.grid_internal_force(valid_indices(k), 1) = Grid.grid_internal_force(valid_indices(k), 1) + stress_force_x;
                        Grid.grid_internal_force(valid_indices(k), 2) = Grid.grid_internal_force(valid_indices(k), 2) + stress_force_y;
                    end
                end
            end

            % 归一化速度、加速度并计算位移增量 - 向量化优化
            valid_nodes = find(Grid.grid_mass > 1e-16);

            if ~isempty(valid_nodes)
                % 归一化速度公式16-2 - 向量化
                Grid.grid_velocity(valid_nodes, 1) = Grid.grid_velocity(valid_nodes, 1) ./ Grid.grid_mass(valid_nodes);
                Grid.grid_velocity(valid_nodes, 2) = Grid.grid_velocity(valid_nodes, 2) ./ Grid.grid_mass(valid_nodes);

                % 归一化加速度公式16-3 - 向量化
                Grid.grid_acceleration(valid_nodes, 1) = Grid.grid_acceleration(valid_nodes, 1) ./ Grid.grid_mass(valid_nodes);
                Grid.grid_acceleration(valid_nodes, 2) = Grid.grid_acceleration(valid_nodes, 2) ./ Grid.grid_mass(valid_nodes);

                % zhou(2025)公式17 步骤3 - 计算网格位移增量 - 向量化
                Grid.grid_displacement(valid_nodes, 1) = Grid.grid_velocity(valid_nodes, 1) * dtime + 0.5 * Grid.grid_acceleration(valid_nodes, 1) * dtime^2;
                Grid.grid_displacement(valid_nodes, 2) = Grid.grid_velocity(valid_nodes, 2) * dtime + 0.5 * Grid.grid_acceleration(valid_nodes, 2) * dtime^2;
            end

            % 在P2G阶段应用固定边界条件 - 调用边界条件模块
            Grid = Boundary_Conditions.apply_fixed_boundary_P2G(Grid, dtime);

            performance_time = toc;
        end

        %% # G2P映射方法
        function [Particle, performance_time] = grid_to_particle(obj, Grid, Particle, weight_table, weight_gradient_table, base_all, Xp_all, dtime, shape_func)
            % grid_to_particle - 实现标准G2P映射
            %
            % 语法:
            %   [Particle, performance_time] = obj.grid_to_particle(Grid, Particle, weight_table, weight_gradient_table, base_all, Xp_all, dtime)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   weight_table - 形函数权重表
            %   weight_gradient_table - 形函数梯度表
            %   base_all - 所有质点的基节点索引
            %   Xp_all - 所有质点的相对坐标
            %   dtime - 时间步长
            %
            % 输出参数:
            %   Particle - 更新后的Particle_2D对象
            %   performance_time - 计算时间
            %
            % 说明:
            %   实现网格到质点的映射，包括速度、加速度、位移增量等物理量的映射
            tic;

            particles_num = Particle.particles_num;

            % 预分配内存 - 优化版本（明确数据类型，适合Taichi迁移）
            new_velocities = zeros(particles_num, 2, 'double');
            displacement_increments = zeros(particles_num, 2, 'double');
            displacement_gradients = zeros(2, 2, particles_num, 'double');  % 位移梯度
            new_accelerations = zeros(particles_num, 2, 'double');

            % 预计算形状函数偏移范围（避免重复计算）
            [offset_start, offset_end] = shape_func.get_offset_range();
            offset_range = offset_start:offset_end;

            % 预计算所有质点的有效索引和权重 - 向量化优化
            for p = 1:particles_num
                base = base_all(p, :);

                % 使用动态数组，避免过度预分配
                valid_indices = [];
                valid_weights = [];

                % 使用预计算的形函数权重
                idx = 1;
                for i = offset_range
                    for j = offset_range
                        offset = [i, j] - 1;  % 根据存档版本，偏移需要减1
                        weight = weight_table(p, idx);

                        % 使用辅助方法检查节点有效性
                        [is_valid, index_whole] = Standard_Mapping.check_node_validity(Grid, base, offset);
                        
                        if is_valid
                            valid_indices = [valid_indices; index_whole];
                            valid_weights = [valid_weights; weight];
                        end
                        idx = idx + 1;
                    end
                end

                % 批量处理有效节点 - 向量化优化版本
                if ~isempty(valid_indices)
                    % 预计算网格物理量 - 一次性获取
                    grid_velocities = Grid.grid_velocity(valid_indices, :);
                    grid_accelerations = Grid.grid_acceleration(valid_indices, :);
                    grid_displacements = Grid.grid_displacement(valid_indices, :);

                    % 向量化计算速度、加速度、位移增量
                    ve = sum(valid_weights .* grid_velocities, 1);
                    ac = sum(valid_weights .* grid_accelerations, 1);
                    du = sum(valid_weights .* grid_displacements, 1);

                    % 向量化计算位移梯度
                    displacement_gradient = zeros(2, 2);
                    num_valid = length(valid_indices);
                    local_idx = 1;
                    for k = 1:num_valid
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
            % 更新质点加速度
            Particle.particle_acceleration = new_accelerations;
            % 使用位移增量更新位置
            Particle.particles_coord = Particle.particles_coord + displacement_increments;

            % 批量更新变形梯度 F - 向量化优化
            % 根据Zhou2025公式(112): F_ij^{t+Δt} = (δ_ik + ∑_I Δu_il B_lk^0(x)) F_kj^t
            % 其中: ∑_I Δu_il B_lk^0(x) = displacement_gradient (位移梯度张量)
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
            % 根据Zhou2025公式(110): Δε_ij(x) = 1/2(Δu_i,j(x) + Δu_j,i(x))
            Particle.particle_strain_increment = zeros(particles_num, 4);
            for p = 1:particles_num
                displacement_gradient = displacement_gradients(:,:,p);
                strain_increment_tensor = 0.5 * (displacement_gradient + displacement_gradient');  % 对称化位移梯度
                % 4分量应变增量: [Δε_xx, Δε_yy, Δε_xy, Δε_z]，其中Δε_z = 0 (平面应变假设)
                Particle.particle_strain_increment(p, :) = [strain_increment_tensor(1,1), strain_increment_tensor(2,2), strain_increment_tensor(1,2), 0];

                % 调试：检查边界质点的位移梯度
                x = Particle.particles_coord(p, 1);
                y = Particle.particles_coord(p, 2);
                is_boundary_particle = (x <= Grid.grid_limits(1) + Grid.grid_size(1)) || ...
                                      (x >= Grid.grid_limits(2) - Grid.grid_size(1)) || ...
                                      (y <= Grid.grid_limits(3) + Grid.grid_size(2)) || ...
                                      (y >= Grid.grid_limits(4) - Grid.grid_size(2));
                
                if is_boundary_particle
                    if any(isnan(displacement_gradient(:))) || any(isinf(displacement_gradient(:))) || any(abs(displacement_gradient(:)) > 10)
                        warning('边界质点位移梯度异常: 位置[%.3f,%.3f], 梯度=[%.3e,%.3e;%.3e,%.3e]', ...
                            x, y, displacement_gradient(1,1), displacement_gradient(1,2), ...
                            displacement_gradient(2,1), displacement_gradient(2,2));
                    end
                end

                % 更新总应变: ε^{t+Δt} = ε^t + Δε
                Particle.particle_strain(p, :) = Particle.particle_strain(p, :) + Particle.particle_strain_increment(p, :);
            end

            performance_time = toc;
        end

    end
end
