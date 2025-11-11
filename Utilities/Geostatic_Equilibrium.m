% K0地应力平衡函数
% 实现MPM方法中的K0地应力平衡计算
% 直接施加基于K0系数的初始地应力，用于岩土工程问题
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月6日
% ================================================================

classdef Geostatic_Equilibrium
    %% # K0地应力平衡类 - 实现基于K0系数的初始地应力平衡
    
    methods (Static)
        %% # K0地应力平衡方法
        function Particle = apply_K0_geostatic_stress(Particle, gravity, material_params, varargin)
            % K0地应力平衡 - 直接施加基于K0系数的初始地应力
            % 输入:
            %   Particle - Particle_2D对象
            %   gravity - 重力加速度向量 [gx, gy]
            %   material_params - 材料参数对象
            %   varargin - 可选参数:
            %       'K0' - 静止土压力系数 (默认: 0.5)
            %       'reference_y' - 参考高度 (默认: 0)
            % 输出:
            %   Particle - 更新应力后的Particle_2D对象
            
            % 解析可选参数
            p = inputParser;
            addParameter(p, 'K0', 0.5, @(x) isnumeric(x) && x > 0);
            addParameter(p, 'reference_y', 0, @(x) isnumeric(x));
            parse(p, varargin{:});
            
            K0 = p.Results.K0;
            reference_y = p.Results.reference_y;
            
            fprintf('应用K0地应力平衡...\n');
            fprintf('   K0系数: %.2f\n', K0);
            fprintf('   参考高度: %.3f m\n', reference_y);
            
            % 获取质点坐标
            particles_coord = Particle.particles_coord;
            particles_num = Particle.particles_num;
            
            % 提取材料参数
            rho = material_params.rho;
            
            % 计算初始应力 - 使用4分量格式 [σ_xx, σ_yy, σ_z, σ_xy]
            initial_stress = zeros(particles_num, 4);  % [σ_xx, σ_yy, σ_z, σ_xy]

            for p = 1:particles_num
                % 获取质点坐标
                x = particles_coord(p, 1);
                y = particles_coord(p, 2);
                
                % 计算相对于参考高度的深度
                depth = max(0, y - reference_y);
                
                % 垂直应力 (σ_yy = ρ * g * depth) - 压应力为负
                % 根据内力计算约定：f_int = V_p * (∇N * σ^T)
                % 压应力为负，拉应力为正
                % 注意：gravity(2) 已经是负值（如 [0, -10]），所以直接相乘得到负值
                sigma_yy = rho * gravity(2) * depth;  % 压应力为负
                
                % 水平应力 (σ_xx = K0 * σ_yy) - 压应力为负
                sigma_xx = K0 * sigma_yy;
                
                % 平面应变假设：σ_z = ν(σ_xx + σ_yy)
                nu = material_params.nu;
                sigma_z = nu * (sigma_xx + sigma_yy);
                
                % 剪应力为0 (σ_xy = 0)
                sigma_xy = 0;
                
                % 设置初始应力 - 4分量格式
                initial_stress(p, :) = [sigma_xx, sigma_yy, sigma_z, sigma_xy];
            end
            
            % 更新质点应力
            Particle.particle_stress = initial_stress;
            
            fprintf('   K0地应力平衡完成\n');
            fprintf('   最大垂直应力: %.3f Pa\n', max(initial_stress(:, 2)));
            fprintf('   最大水平应力: %.3f Pa\n', max(initial_stress(:, 1)));
        end
    end
end