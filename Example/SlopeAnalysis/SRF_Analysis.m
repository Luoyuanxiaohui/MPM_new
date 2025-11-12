% 强度折减法（SRF）分析类
% 实现边坡稳定性分析中的强度折减法
% 用于计算边坡安全系数（FOS）
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月10日
% ================================================================

classdef SRF_Analysis
    %% # 强度折减法分析类 - 边坡安全系数计算
    
    methods (Static)
        %% # 强度折减法主函数
        function [FOS, results] = strength_reduction_analysis(slope_points, material_params, varargin)
            % strength_reduction_analysis - 强度折减法边坡稳定性分析
            %
            % 语法:
            %   [FOS, results] = SRF_Analysis.strength_reduction_analysis(slope_points, material_params)
            %   [FOS, results] = SRF_Analysis.strength_reduction_analysis(slope_points, material_params, 'SRF_range', [1.0, 3.0])
            %
            % 输入参数:
            %   slope_points - 边坡几何形状点 [N x 2]
            %   material_params - 材料参数结构体
            %   varargin - 可选参数:
            %       'SRF_range' - SRF范围 [min, max] (默认: [1.0, 3.0])
            %       'SRF_steps' - SRF步数 (默认: 20)
            %       'grid_size' - 网格大小 [dx, dy] (默认: [1.0, 1.0])
            %       'particles_per_cell' - 每单元质点数 (默认: 36)
            %       'output_dir' - 输出目录 (默认: './output_srf')
            %
            % 输出参数:
            %   FOS - 安全系数
            %   results - 分析结果结构体
            
            % 解析可选参数
            p = inputParser;
            addParameter(p, 'SRF_range', [1.0, 3.0], @(x) isnumeric(x) && length(x) == 2);
            addParameter(p, 'SRF_steps', 20, @(x) isnumeric(x) && x > 0);
            addParameter(p, 'grid_size', [1.0, 1.0], @(x) isnumeric(x) && length(x) == 2);
            addParameter(p, 'particles_per_cell', 36, @(x) isnumeric(x) && x > 0);
            addParameter(p, 'output_dir', './output_srf', @ischar);
            parse(p, varargin{:});
            
            SRF_range = p.Results.SRF_range;
            SRF_steps = p.Results.SRF_steps;
            grid_size = p.Results.grid_size;
            particles_per_cell = p.Results.particles_per_cell;
            output_dir = p.Results.output_dir;
            
            fprintf('=== 强度折减法边坡稳定性分析 ===\n');
            fprintf('SRF范围: [%.1f, %.1f]\n', SRF_range(1), SRF_range(2));
            fprintf('SRF步数: %d\n', SRF_steps);
            fprintf('网格大小: [%.1f, %.1f]\n', grid_size(1), grid_size(2));
            fprintf('每单元质点数: %d\n', particles_per_cell);
            
            % 创建SRF值数组
            SRF_values = linspace(SRF_range(1), SRF_range(2), SRF_steps);
            
            % 初始化结果存储
            results.SRF = SRF_values;
            results.max_displacement = zeros(SRF_steps, 1);
            results.converged = true(SRF_steps, 1);
            results.computation_time = zeros(SRF_steps, 1);
            results.material_params = cell(SRF_steps, 1);
            
            % 创建输出目录
            if ~exist(output_dir, 'dir')
                mkdir(output_dir);
            end
            
            % 对每个SRF值进行分析
            for i = 1:length(SRF_values)
                SRF = SRF_values(i);
                fprintf('\n--- SRF = %.2f (步骤 %d/%d) ---\n', SRF, i, length(SRF_values));
                
                % 计算折减后的材料参数
                reduced_params = SRF_Analysis.reduce_material_parameters(material_params, SRF);
                
                % 运行MPM分析
                [max_disp, converged, comp_time] = SRF_Analysis.run_mpm_analysis(...
                    slope_points, reduced_params, grid_size, particles_per_cell, SRF, output_dir);
                
                % 存储结果
                results.max_displacement(i) = max_disp;
                results.converged(i) = converged;
                results.computation_time(i) = comp_time;
                results.material_params{i} = reduced_params;
                
                % 计算无量纲位移 (Eδ_max/(γH²))
                E = material_params.E;
                gamma = material_params.gamma;
                H = 10;  % 边坡高度
                dimensionless_disp = E * max_disp / (gamma * H^2);
                results.dimensionless_displacement(i) = dimensionless_disp;
                
                fprintf('   最大位移: %.6f m\n', max_disp);
                fprintf('   无量纲位移: %.6f\n', dimensionless_disp);
                fprintf('   收敛状态: %s\n', mat2str(converged));
                fprintf('   计算时间: %.2f s\n', comp_time);
            end
            
            % 确定安全系数 (第一个不收敛的SRF值)
            first_failure_idx = find(~results.converged, 1);
            if isempty(first_failure_idx)
                FOS = SRF_range(2);  % 所有SRF都收敛
                fprintf('\n安全系数 FOS > %.2f\n', FOS);
            else
                FOS = SRF_values(first_failure_idx);
                fprintf('\n安全系数 FOS = %.2f\n', FOS);
            end
            
            % 保存结果
            save(fullfile(output_dir, 'srf_analysis_results.mat'), 'results', 'FOS');
            fprintf('分析结果已保存到: %s\n', fullfile(output_dir, 'srf_analysis_results.mat'));
        end
        
        %% # 折减材料参数
        function reduced_params = reduce_material_parameters(material_params, SRF)
            % reduce_material_parameters - 根据SRF折减材料参数
            %
            % 输入参数:
            %   material_params - 原始材料参数结构体
            %   SRF - 强度折减系数
            %
            % 输出参数:
            %   reduced_params - 折减后的材料参数结构体
            
            reduced_params = material_params;
            
            % 折减粘聚力: c_f = c / SRF
            reduced_params.coh = material_params.coh / SRF;
            
            % 折减内摩擦角: φ_f = arctan(tan(φ) / SRF)
            phi_rad = deg2rad(material_params.phi);
            phi_f_rad = atan(tan(phi_rad) / SRF);
            reduced_params.phi = rad2deg(phi_f_rad);
            
            % 其他参数保持不变
            reduced_params.E = material_params.E;
            reduced_params.nu = material_params.nu;
            reduced_params.gamma = material_params.gamma;
            reduced_params.dia = material_params.dia;
        end
        
        %% # 运行MPM分析
        function [max_displacement, converged, computation_time] = run_mpm_analysis(...
                slope_points, material_params, grid_size, particles_per_cell, SRF, output_dir)
            % run_mpm_analysis - 运行单个SRF值的MPM分析
            %
            % 输入参数:
            %   slope_points - 边坡几何形状
            %   material_params - 材料参数结构体
            %   grid_size - 网格大小
            %   particles_per_cell - 每单元质点数
            %   SRF - 当前SRF值
            %   output_dir - 输出目录
            %
            % 输出参数:
            %   max_displacement - 最大位移
            %   converged - 是否收敛
            %   computation_time - 计算时间
            
            tic;
            
            try
                % 创建网格
                grid_limits = [-5, 65, -5, 20];
                Grid = Grid_2D(grid_size, grid_limits);
                
                % 生成边坡质点
                Particle = Particle_2D();
                Particle = Particle.generate_particles_in_polygon(slope_points, grid_size, particles_per_cell);
                
                % 创建材料对象
                g = 9.8;
                rho = material_params.gamma * 1000 / g;
                material = Material_Parameters.create_mohrcoulomb(...
                    material_params.E, material_params.nu, rho, ...
                    material_params.phi, material_params.dia, material_params.coh);
                
                % 设置材料参数
                Particle = Particle.set_material_parameters(material);
                
                % 创建模拟控制器
                simulation = MPM_Simulation();
                simulation.dtime = 1e-4;
                simulation.target_total_time = 5;  % 缩短模拟时间用于SRF分析
                simulation.gravity = [0, -g];
                simulation.boundary_type = 'fixed';
                simulation.solver_type = 'explicit';
                simulation.mapping_type = 'apic';
                simulation.enable_CFL = true;
                simulation.CFL_number = 0.1;
                simulation.shape_function_type = 'gimp';
                
                Grid.damping_coefficient = 0.9;
                
                % 设置边界条件
                Grid = Boundary_Conditions.precompute_boundary_indices(Grid, 3);
                
                % 底部固定边界
                bottom_coords = [grid_limits(1), grid_limits(2), grid_limits(3), 0];
                Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'bottom', [1, 1], [0, 0], bottom_coords);
                
                % 左侧滚动边界
                left_coords = [grid_limits(1), 0, grid_limits(3), grid_limits(4)];
                Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'left', [1, 0], [0, 0], left_coords);
                
                % 右侧滚动边界
                right_coords = [60, grid_limits(2), grid_limits(3), grid_limits(4)];
                Grid = Boundary_Conditions.set_displacement_boundary(Grid, 'right', [1, 0], [0, 0], right_coords);
                
                % 应用K0地应力平衡
                K0 = 1 - sind(material_params.phi);
                Particle = Geostatic_Equilibrium.apply_K0_geostatic_stress(...
                    Particle, simulation.gravity, material, 'K0', K0);
                
                % 创建实时动画窗口
                % 使用新的静态可视化管理器
                static_visualizer = VisualizerFactory.create_visualizer('static');
                [h_fig, h_ax] = static_visualizer.show_initial_state(Grid, Particle);
                hold on;
                plot(slope_points(:,1), slope_points(:,2), 'r-', 'LineWidth', 2);
                plot([slope_points(end,1), slope_points(1,1)], [slope_points(end,2), slope_points(1,2)], 'r-', 'LineWidth', 2);
                title(sprintf('边坡稳定性分析 - SRF = %.2f', SRF));
                
                % 运行模拟
                sim_config.total_time = simulation.target_total_time;
                sim_config.save_interval = 100;
                sim_config.progress_interval = 50;
                sim_config.plot_interval = 50;  % 增加图形更新频率
                sim_config.enable_realtime_animation = true;  % 启用实时动画
                sim_config.h_fig = h_fig;
                sim_config.h_ax = h_ax;
                sim_config.output_dir = fullfile(output_dir, sprintf('SRF_%.2f', SRF));
                sim_config.enable_vtk_output = false;  % 关闭VTK输出以提高速度

                [simulation, Grid, Particle] = simulation.solve(Grid, Particle, sim_config);
                
                % 关闭图形窗口以释放资源
                if isvalid(h_fig)
                    close(h_fig);
                end
                
                % 计算最大位移
                particle_displacements = sqrt(sum(Particle.particle_velocity.^2, 2)) * simulation.dtime * simulation.current_step;
                max_displacement = max(particle_displacements);
                
                % 判断收敛性（简化判断：如果最大位移小于阈值则认为收敛）
                convergence_threshold = 0.1;  % 10cm
                converged = max_displacement < convergence_threshold;
                
                computation_time = toc;
                
            catch ME
                % 如果模拟失败，认为不收敛
                fprintf('警告: SRF=%.2f 的模拟失败: %s\n', SRF, ME.message);
                max_displacement = inf;
                converged = false;
                computation_time = toc;
            end
        end
        
        %% # 绘制SRF分析结果
        function plot_srf_results(results, FOS)
            % plot_srf_results - 绘制SRF分析结果
            %
            % 输入参数:
            %   results - SRF分析结果结构体
            %   FOS - 安全系数
            
            figure('Position', [100, 100, 1200, 800]);
            
            % 子图1: SRF vs 无量纲位移
            subplot(2,2,1);
            plot(results.SRF, results.dimensionless_displacement, 'b-o', 'LineWidth', 2, 'MarkerSize', 6);
            hold on;
            plot([FOS, FOS], [0, max(results.dimensionless_displacement)], 'r--', 'LineWidth', 2);
            xlabel('强度折减系数 SRF');
            ylabel('无量纲位移 Eδ_{max}/(γH²)');
            title('SRF vs 无量纲位移');
            grid on;
            legend('MPM结果', sprintf('FOS = %.2f', FOS), 'Location', 'northwest');
            
            % 子图2: SRF vs 最大位移
            subplot(2,2,2);
            plot(results.SRF, results.max_displacement, 'g-o', 'LineWidth', 2, 'MarkerSize', 6);
            hold on;
            plot([FOS, FOS], [0, max(results.max_displacement)], 'r--', 'LineWidth', 2);
            xlabel('强度折减系数 SRF');
            ylabel('最大位移 δ_{max} (m)');
            title('SRF vs 最大位移');
            grid on;
            legend('MPM结果', sprintf('FOS = %.2f', FOS), 'Location', 'northwest');
            
            % 子图3: 收敛状态
            subplot(2,2,3);
            bar(results.SRF, double(results.converged), 'FaceColor', [0.2, 0.6, 0.2]);
            hold on;
            plot([FOS, FOS], [0, 1], 'r--', 'LineWidth', 2);
            xlabel('强度折减系数 SRF');
            ylabel('收敛状态 (1=收敛, 0=不收敛)');
            title('收敛状态');
            grid on;
            ylim([0, 1.2]);
            
            % 子图4: 计算时间
            subplot(2,2,4);
            plot(results.SRF, results.computation_time, 'm-o', 'LineWidth', 2, 'MarkerSize', 6);
            xlabel('强度折减系数 SRF');
            ylabel('计算时间 (s)');
            title('计算时间分析');
            grid on;
            
            sgtitle(sprintf('边坡稳定性分析 - 安全系数 FOS = %.2f', FOS));
        end
    end
end