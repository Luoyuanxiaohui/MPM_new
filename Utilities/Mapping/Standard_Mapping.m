classdef Standard_Mapping
    %% # 标准MPM映射策略类
    
    methods
        %% # P2G映射方法
        function [Grid, performance_time] = particle_to_grid(obj, Grid, Particle, weight_table, weight_gradient_table, base_all, gravity, dtime)
            % 实现标准P2G映射
            tic;
            
            % 重置网格节点质量、动量和力
            Grid = Grid.reset_grid_mass_momentum_force();
            
            particles_num = Particle.particles_num;
            
            % 预计算应力张量 - 向量化优化
            stress_tensors = zeros(2, 2, particles_num);
            stress_xx = Particle.particle_stress(:, 1);
            stress_yy = Particle.particle_stress(:, 2);
            stress_xy = Particle.particle_stress(:, 3);
            
            % 向量化构建应力张量
            stress_tensors(1,1,:) = stress_xx;
            stress_tensors(2,2,:) = stress_yy;
            stress_tensors(1,2,:) = stress_xy;
            stress_tensors(2,1,:) = stress_xy;
            
            % 预计算所有质点的有效索引和权重 - 向量化优化
            for p = 1:particles_num
                base = base_all(p, :);
                stress_tensor = stress_tensors(:,:,p);
                
                % 预计算当前质点的所有有效索引
                valid_indices = [];
                valid_weights = [];
                valid_gradients = [];
                
                idx = 1;
                for i = 1:3
                    for j = 1:3
                        offset = [i, j] - 1;
                        weight = weight_table(p, idx);
                        grad_weight = squeeze(weight_gradient_table(p, idx, :))';
                        
                        index = base + offset;
                        
                        if all(index >= 0) && index(1) <= Grid.gridnum_x && index(2) <= Grid.gridnum_y
                            index_whole = index(1) * (Grid.gridnum_y + 1) + index(2) + 1;
                            if index_whole <= Grid.grid_node_num
                                valid_indices = [valid_indices; index_whole];
                                valid_weights = [valid_weights; weight];
                                valid_gradients = [valid_gradients; grad_weight];
                            end
                        end
                        idx = idx + 1;
                    end
                end
                
                % 批量处理有效节点 - 向量化优化
                if ~isempty(valid_indices)
                    % 质量映射 - 向量化
                    mass_contributions = valid_weights * Particle.particle_mass(p);
                    Grid.grid_mass(valid_indices) = Grid.grid_mass(valid_indices) + mass_contributions;
                    
                    % 动量映射 - 向量化优化
                    particle_velocity = Particle.particle_velocity(p,:);
                    momentum_x = mass_contributions * particle_velocity(1);
                    momentum_y = mass_contributions * particle_velocity(2);
                    
                    Grid.grid_momentum(valid_indices, 1) = Grid.grid_momentum(valid_indices, 1) + momentum_x;
                    Grid.grid_momentum(valid_indices, 2) = Grid.grid_momentum(valid_indices, 2) + momentum_y;
                    
                    % 应力力映射 - 向量化优化
                    particle_volume = Particle.particle_volume(p);
                    for k = 1:length(valid_indices)
                        stress_force = -particle_volume * (stress_tensor * valid_gradients(k,:)')';
                        Grid.grid_force(valid_indices(k), :) = Grid.grid_force(valid_indices(k), :) + stress_force;
                    end
                end
            end
            
            % 应用重力到网格节点
            Grid = Grid.apply_external_force(gravity);
            
            % 向量化更新网格速度
            Grid = Grid.update_grid_velocity(dtime);
            
            performance_time = toc;
        end
        
        %% # G2P映射方法
        function [Particle, performance_time] = grid_to_particle(obj, Grid, Particle, weight_table, base_all, Xp_all, dtime)
            % 实现标准G2P映射
            tic;
            
            particles_num = Particle.particles_num;
            
            % 预分配内存
            new_velocities = zeros(particles_num, 2);
            velocity_gradients = zeros(2, 2, particles_num);
            
            for p = 1:particles_num
                base = base_all(p, :);
                
                % 预计算当前质点的所有有效索引和权重
                valid_indices = [];
                valid_weights = [];
                valid_offsets = [];
                
                % 使用预计算的形函数权重
                idx = 1;
                for i = 1:3
                    for j = 1:3
                        offset = [i, j] - 1;
                        weight = weight_table(p, idx);
                        
                        index = base + offset;
                        
                        if all(index >= 0) && index(1) <= Grid.gridnum_x && index(2) <= Grid.gridnum_y
                            index_whole = index(1) * (Grid.gridnum_y + 1) + index(2) + 1;
                            if index_whole <= Grid.grid_node_num
                                valid_indices = [valid_indices; index_whole];
                                valid_weights = [valid_weights; weight];
                                valid_offsets = [valid_offsets; offset];
                            end
                        end
                        idx = idx + 1;
                    end
                end
                
                % 批量处理有效节点 - 向量化优化
                if ~isempty(valid_indices)
                    % 预计算网格速度
                    grid_velocities = Grid.grid_velocity(valid_indices, :);
                    
                    % 速度映射 - 向量化
                    velocity_contributions = valid_weights .* grid_velocities;
                    new_velocities(p, :) = sum(velocity_contributions, 1);
                    
                    % 速度梯度计算 - 向量化优化
                    velocity_gradient = zeros(2, 2);
                    for k = 1:length(valid_indices)
                        dpos = (valid_offsets(k,:) - (Xp_all(p, :) - base)) .* Grid.grid_size;
                        velocity_gradient = velocity_gradient + valid_weights(k) * (grid_velocities(k,:)' * dpos) / (Grid.grid_size(1) * Grid.grid_size(2));
                    end
                    velocity_gradients(:,:,p) = velocity_gradient;
                end
            end
            
            % 批量更新质点信息 - 完全向量化
            Particle.particle_velocity = new_velocities;
            Particle.particles_coord = Particle.particles_coord + new_velocities * dtime;
            
            % 批量更新变形梯度 F 和应变 - 向量化优化
            for p = 1:particles_num
                F_old = reshape(Particle.particle_F(p, :), 2, 2);
                deformation_gradient_increment = eye(2) + dtime * velocity_gradients(:,:,p);
                F_new = deformation_gradient_increment * F_old;
                Particle.particle_F(p, :) = F_new(:)';
                Particle.particle_J(p) = det(F_new);
                
                % 计算格林应变张量
                C = F_new' * F_new;  % 右柯西-格林张量
                E_green = 0.5 * (C - eye(2));  % 格林应变张量
                
                % 存储应变 [ε_xx, ε_yy, ε_xy]
                Particle.particle_strain(p, :) = [E_green(1,1), E_green(2,2), 2*E_green(1,2)];
            end
            
            performance_time = toc;
        end
    end
end
