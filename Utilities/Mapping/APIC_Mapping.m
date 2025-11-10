% APIC映射策略类
% 实现仿射粒子动力学映射算法
% 基于Zhou2025论文的APIC算法实现
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月3日
% ================================================================

classdef APIC_Mapping
    %% # APIC映射策略类
    % 实现仿射粒子动力学映射算法

    methods
        %% # P2G映射方法
        function [Grid, performance_time] = particle_to_grid(obj, Grid, Particle, weight_table, weight_gradient_table, base_all, gravity, dtime, shape_func)
            % particle_to_grid - 实现APIC P2G映射（基于标准映射添加仿射速度场）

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
            stress_xx = Particle.particle_stress(:, 1);
            stress_yy = Particle.particle_stress(:, 2);
            stress_z = Particle.particle_stress(:, 3);  % 注意：σ_z现在是第3分量
            stress_xy = Particle.particle_stress(:, 4);  % σ_xy现在是第4分量

            % zhou(2025)论文第二步
            % 预计算所有质点的有效索引和权重 - 向量化优化
            % 预分配内存，避免重复分配
            particle_mass = Particle.particle_mass;
            particle_velocity = Particle.particle_velocity;
            particle_acceleration = Particle.particle_acceleration;
            particle_volume = Particle.particle_volume;
            particles_coord = Particle.particles_coord;
            
            % 预计算形状函数偏移范围（避免重复计算）
            [offset_start, offset_end] = shape_func.get_offset_range();
            offset_range = offset_start:offset_end;
            
            for p = 1:particles_num
                base = base_all(p, :);
                % 直接使用应力分量，避免构建完整张量
                stress_tensor = [stress_xx(p), stress_xy(p); stress_xy(p), stress_yy(p)];

                % 使用动态数组，避免过度预分配
                valid_indices = [];
                valid_weights = [];
                valid_gradients = [];

                idx = 1;
                for i = offset_range
                    for j = offset_range
                        offset = [i, j] - 1;  % 根据存档版本，偏移需要减1
                        weight = weight_table(p, idx);
                        grad_weight = squeeze(weight_gradient_table(p, idx, :))';

                        index = base + offset;

                        if all(index >= 0) && index(1) <= Grid.gridnum_x && index(2) <= Grid.gridnum_y
                            index_whole = index(1) * (Grid.gridnum_y + 1) + index(2) + 1;
                            if index_whole <= Grid.grid_node_num
                                valid_indices = [valid_indices; index_whole];
                                valid_weights = [valid_weights; weight];
                                valid_gradients = [valid_gradients; grad_weight];
                                
                                % 调试：检查边界节点
                                if index(1) == 0 || index(1) == Grid.gridnum_x || index(2) == 0 || index(2) == Grid.gridnum_y
                                    % 边界节点，记录调试信息
                                    if weight < 0 || weight > 1
                                        warning('APIC边界节点权重异常: 节点[%d,%d], 权重=%.6f, 质点[%.3f,%.3f]', ...
                                            index(1), index(2), weight, Particle.particles_coord(p,1), Particle.particles_coord(p,2));
                                    end
                                end
                            end
                        end
                        idx = idx + 1;
                    end
                end

                % 处理有效节点
                if ~isempty(valid_indices)

                    % 批量处理有效节点 - 向量化优化
                    % zhou(2025)公式16
                    
                    % 质量映射 公式16-1
                    mass_contributions = valid_weights * particle_mass(p);
                    Grid.grid_mass(valid_indices) = Grid.grid_mass(valid_indices) + mass_contributions;

                    % APIC P2G映射 - 关键公式：
                    % 1. 惯性矩阵D: D_ij = ∑_I N_Ip (x_iI - x_ip)(x_jI - x_jp)
                    % 2. 仿射系数矩阵C: C = B * inv(D)
                    % 3. 仿射速度场: v_APIC = C * (x_I - x_p)
                    % 4. 总速度: v_total = v_particle + v_APIC
                    % 5. 动量映射: m_I v_I = ∑_p N_Ip m_p v_total

                    % 计算惯性矩阵D - 公式: D_ij = ∑_I N_Ip (x_iI - x_ip)(x_jI - x_jp)
                    % zhou(2025)公式108-1 - 向量化优化
                    node_coords = Grid.grid_nodes(valid_indices, :);
                    dx_vectors = node_coords - particles_coord(p, :);
                    
                    % 使用矩阵乘法计算D矩阵: D = ∑_k w_k * (dx_k' * dx_k)
                    D = zeros(2, 2);
                    for k = 1:length(valid_indices)
                        dx = dx_vectors(k, :);
                        D = D + valid_weights(k) * (dx' * dx);  % 外积: dx' * dx
                    end

                    % 计算仿射系数矩阵C - 公式: C = B * inv(D) * m_p (参考代码实现)
                    % zhou(2025)公式108-2
                    Bp = reshape(Particle.particle_Bmatrix(p, :), [2, 2]);
                    if det(D) > 1e-12  % 避免奇异矩阵
                        C = Bp / D ;  % 等价于 C = Bp * inv(D)
                    else
                        C = zeros(2, 2);
                    end

                    % 存储C矩阵（用于调试）
                    Particle.particle_Cmatrix(p, :) = C(:)';

                    % APIC速度映射 - 使用仿射速度场 - 向量化优化
                    p_velocity = particle_velocity(p,:);

                    % 预计算所有节点的相对位置向量
                    node_coords = Grid.grid_nodes(valid_indices, :);
                    dx_vectors = node_coords - particles_coord(p, :);

                    % 向量化计算仿射速度场 - 公式: v_APIC = C * (x_I - x_p)^T
                    % zhou(2025)公式108-3
                    v_APIC_all = (C * dx_vectors')';  % 转置处理维度

                    % 存储APIC速度（用于调试）- 只存储最后一个节点的值
                    Particle.particle_APIC_velocity(p, :) = v_APIC_all(end, :);

                    % 向量化计算总速度映射
                    % 使用总速度进行映射 - 参考代码实现方式:
                    % 质点速度部分乘以质量，仿射速度场部分不乘以质量
                    velocity_x = valid_weights .* (particle_mass(p) * p_velocity(1)) + valid_weights .* v_APIC_all(:,1)* particle_mass(p); % 注意这里的乘法顺序
                    velocity_y = valid_weights .* (particle_mass(p) * p_velocity(2)) + valid_weights .* v_APIC_all(:,2)* particle_mass(p); 

                    % 动量映射到网格 - 公式: m_I v_I = ∑_p N_Ip m_p v_total
                    % zhou(2025)公式16
                    Grid.grid_velocity(valid_indices, 1) = Grid.grid_velocity(valid_indices, 1) + velocity_x;
                    Grid.grid_velocity(valid_indices, 2) = Grid.grid_velocity(valid_indices, 2) + velocity_y;

                    % 加速度映射（带质量权重）
                    p_acceleration = particle_acceleration(p,:);
                    acceleration_x = mass_contributions * p_acceleration(1);
                    acceleration_y = mass_contributions * p_acceleration(2);

                    Grid.grid_acceleration(valid_indices, 1) = Grid.grid_acceleration(valid_indices, 1) + acceleration_x;
                    Grid.grid_acceleration(valid_indices, 2) = Grid.grid_acceleration(valid_indices, 2) + acceleration_y;

                    % 重力力映射
                    gravity_x = mass_contributions * gravity(1);
                    gravity_y = mass_contributions * gravity(2);

                    % zhou(2025)表1-4 步骤5
                    Grid.grid_external_force(valid_indices, 1) = Grid.grid_external_force(valid_indices, 1) + gravity_x;
                    Grid.grid_external_force(valid_indices, 2) = Grid.grid_external_force(valid_indices, 2) + gravity_y;

                    % 应力力映射 - 向量化优化
                    % zhou(2025)表1-3 步骤5
                    p_volume = particle_volume(p);
                    % 预计算应力力分量 - 使用矩阵乘法避免循环
                    stress_force = p_volume * (valid_gradients * stress_tensor');
                    
                    % 向量化更新内部力
                    Grid.grid_internal_force(valid_indices, 1) = Grid.grid_internal_force(valid_indices, 1) + stress_force(:,1);
                    Grid.grid_internal_force(valid_indices, 2) = Grid.grid_internal_force(valid_indices, 2) + stress_force(:,2);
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
            % grid_to_particle - 实现APIC G2P映射（基于标准映射添加B矩阵更新）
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
            %   实现网格到质点的映射，包括速度、加速度、位移增量等物理量的映射，并更新APIC B矩阵
            tic;

            particles_num = Particle.particles_num;

            % 预分配内存
            new_velocities = zeros(particles_num, 2);
            displacement_increments = zeros(particles_num, 2);
            displacement_gradients = zeros(2, 2, particles_num);  % 位移梯度

            % 加速度映射 - 参考代码格式
            new_accelerations = zeros(particles_num, 2);

            % 预计算网格物理量，避免重复访问
            grid_velocity = Grid.grid_velocity;
            grid_acceleration = Grid.grid_acceleration;
            grid_displacement = Grid.grid_displacement;
            grid_nodes = Grid.grid_nodes;
            particles_coord = Particle.particles_coord;

            % 预计算形状函数偏移范围（避免重复计算）
            [offset_start, offset_end] = shape_func.get_offset_range();
            offset_range = offset_start:offset_end;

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

                        index = base + offset;
                        if all(index >= 0) && index(1) <= Grid.gridnum_x && index(2) <= Grid.gridnum_y
                            index_whole = index(1) * (Grid.gridnum_y + 1) + index(2) + 1;
                            if index_whole <= Grid.grid_node_num
                                valid_indices = [valid_indices; index_whole];
                                valid_weights = [valid_weights; weight];
                            end
                        end
                        idx = idx + 1;
                    end
                end

                % 处理有效节点
                if ~isempty(valid_indices)

                    % 批量处理有效节点
                    % 预计算网格物理量 - 一次性获取所有数据
                    grid_velocities = grid_velocity(valid_indices, :);
                    grid_accelerations = grid_acceleration(valid_indices, :);
                    grid_displacements = grid_displacement(valid_indices, :);
                    grid_node_coords = grid_nodes(valid_indices, :);

                    % 性能优化：向量化计算速度、加速度、位移增量
                    % zhou(2025)公式19-3 步骤7 - 速度映射
                    ve = sum(valid_weights .* grid_velocities, 1);
                    
                    % zhou(2025)公式19-2 步骤7 - 加速度映射
                    ac = sum(valid_weights .* grid_accelerations, 1);
                    
                    % zhou(2025)公式19-1 步骤7 - 位移增量映射
                    du = sum(valid_weights .* grid_displacements, 1);

                    % 计算位移梯度和B矩阵 - 进一步向量化优化
                    displacement_gradient = zeros(2, 2);
                    
                    % APIC G2P关键：更新B矩阵 - 公式: B_new = ∑_I N_Ip v_I (x_I - x_p)^T
                    B_new = zeros(2, 2);
                    xp = particles_coord(p, :);

                    % 预计算所有形函数梯度 - 避免重复squeeze操作
                    num_valid = length(valid_indices);
                    grad_weights = zeros(num_valid, 2);
                    for k = 1:num_valid
                        grad_weights(k, :) = squeeze(weight_gradient_table(p, k, :))';
                    end

                    % 向量化计算位移梯度 - 使用矩阵乘法替代循环
                    % 根据Zhou2025公式(111): Δu_i,j(x) = ∑_I Δu_iI * ∂N_I(x)/∂x_j
                    displacement_gradient(1,1) = sum(grid_displacements(:,1) .* grad_weights(:,1));
                    displacement_gradient(1,2) = sum(grid_displacements(:,1) .* grad_weights(:,2));
                    displacement_gradient(2,1) = sum(grid_displacements(:,2) .* grad_weights(:,1));
                    displacement_gradient(2,2) = sum(grid_displacements(:,2) .* grad_weights(:,2));

                    % 向量化计算B矩阵 - 使用矩阵乘法替代循环
                    % Zhou2025公式(109): B_new = ∑_I N_Ip v_I (x_I - x_p)^T
                    dx_vectors = grid_node_coords - xp;  % 所有节点的相对位置向量
                    weighted_velocities = valid_weights .* grid_velocities;  % 加权速度
                    
                    % 使用矩阵乘法计算B矩阵: B = ∑ (v_I * dx_I^T)
                    for k = 1:num_valid
                        B_new = B_new + weighted_velocities(k, :)' * dx_vectors(k, :);
                    end

                    new_velocities(p, :) = ve;
                    new_accelerations(p, :) = ac;
                    displacement_increments(p, :) = du;
                    displacement_gradients(:,:,p) = displacement_gradient;

                    % 存储更新后的B矩阵 - 用于下一时间步的P2G映射
                    Particle.particle_Bmatrix(p, :) = B_new(:)';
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
                F_old = reshape(Particle.particle_F(p, :), 2, 2);
                deformation_gradient_increment = eye(2) + displacement_gradients(:,:,p);
                F_new = deformation_gradient_increment * F_old;
                Particle.particle_F(p, :) = F_new(:)';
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

                % 更新总应变: ε^{t+Δt} = ε^t + Δε
                Particle.particle_strain(p, :) = Particle.particle_strain(p, :) + Particle.particle_strain_increment(p, :);
            end

            performance_time = toc;
        end
    end
end
