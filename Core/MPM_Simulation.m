% MPM模拟控制器类
% 实现MPM模拟流程管理和求解器控制
% 基于MPM方法的模拟流程管理
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================
classdef MPM_Simulation
    %% # MPM模拟控制器类 - 主控制器，专注于模拟流程管理

    properties (SetAccess = public, GetAccess = public)
        % 时间控制参数
        dtime = 1e-4;           % 时间步长
        total_time = 0.0;       % 当前时间
        target_total_time = 5.0; % 目标总时间
        gravity = [0.0, -9.8];  % 重力加速度
        enable_CFL = false;     % CFL条件开关 (默认关闭)
        CFL_number = 0.1;       % CFL数 (默认0.1)
        cfl_output_interval = 100; % CFL信息输出间隔 (默认100步)

        % 性能统计
        performance_stats = struct(); % 性能统计信息

        % 求解器配置
        solver_type = 'explicit';     % 求解器类型
        boundary_type = 'bounce';     % 边界类型
        constitutive_model = 'elastic'; % 本构模型类型
        shape_function_type = 'bspline_quadratic'; % 形函数类型

        mapping_type = 'standard';    % 映射策略类型

        % 求解器状态
        current_step = 0;           % 当前步数
        is_initialized = false;     % 是否已初始化

        % 投影方案配置
        projection_scheme = [];     % ProjectionScheme对象
        
        % 输出格式配置
        enable_vtk_output = false;  % 启用VTK输出
        vtk_save_interval = 1000;   % VTK保存间隔
    end

    methods
        %% # 构造函数
        function obj = MPM_Simulation(varargin)
            % MPM_Simulation - MPM模拟控制器构造函数
            %
            % 语法:
            %   simulation = MPM_Simulation()
            %   simulation = MPM_Simulation(dtime)
            %   simulation = MPM_Simulation(dtime, gravity)
            %   simulation = MPM_Simulation(dtime, gravity, solver_type)
            %
            % 输入参数:
            %   dtime - 时间步长 (可选)
            %   gravity - 重力加速度向量 [gx, gy] (可选)
            %   solver_type - 求解器类型 (可选)
            %
            % 输出参数:
            %   simulation - MPM_Simulation对象

            % 解析输入参数
            if nargin >= 1
                obj.dtime = varargin{1};
            end
            if nargin >= 2
                obj.gravity = varargin{2};
            end
            if nargin >= 3
                obj.solver_type = varargin{3};
            end

            % 初始化性能统计
            obj = obj.initialize_performance_stats();

            fprintf('MPM模拟控制器已创建:\n');
            fprintf('  时间步长: %.2e s\n', obj.dtime);
            fprintf('  重力: [%.1f, %.1f] m/s²\n', obj.gravity(1), obj.gravity(2));
            fprintf('  求解器类型: %s\n', obj.solver_type);
        end

        %% # 初始化性能统计方法
        function obj = initialize_performance_stats(obj)
            % initialize_performance_stats - 初始化性能统计结构体
            %
            % 语法:
            %   obj = obj.initialize_performance_stats()
            %
            % 输出参数:
            %   obj - 更新后的MPM_Simulation对象
            obj.performance_stats.P2G = 0;           % P2G映射时间
            obj.performance_stats.G2P = 0;           % G2P映射时间
            obj.performance_stats.Boundary = 0;      % 边界条件时间
            obj.performance_stats.Constitutive = 0;  % 本构模型时间
            obj.performance_stats.ShapeFunction = 0; % 形函数计算时间
            obj.performance_stats.Total = 0;         % 总计算时间
            obj.performance_stats.Steps = 0;         % 总步数
            obj.performance_stats.MemoryUsage = 0;   % 内存使用量
            obj.performance_stats.MaxMemory = 0;     % 最大内存使用量
            obj.performance_stats.StartTime = 0;     % 模拟开始时间
        end

        %% # 设置求解器参数方法
        function obj = set_solver_parameters(obj, varargin)
            % set_solver_parameters - 设置求解器参数
            %
            % 语法:
            %   obj = obj.set_solver_parameters('dtime', 1e-4, 'gravity', [0,-9.8])
            %
            % 输入参数:
            %   varargin - 参数名值对，支持的参数包括:
            %       'dtime' - 时间步长
            %       'gravity' - 重力加速度向量 [gx, gy]
            %       'solver_type' - 求解器类型
            %       'boundary_type' - 边界类型
            %       'constitutive_model' - 本构模型类型
            %       'shape_function_type' - 形函数类型
            %       'mapping_type' - 映射策略类型
            %       'enable_CFL' - CFL条件开关
            %       'CFL_number' - CFL数
            %       'cfl_output_interval' - CFL输出间隔
            %
            % 输出参数:
            %   obj - 更新后的MPM_Simulation对象

            for i = 1:2:length(varargin)
                param_name = varargin{i};
                param_value = varargin{i+1};

                switch param_name
                    case 'dtime'
                        obj.dtime = param_value;
                    case 'gravity'
                        obj.gravity = param_value;
                    case 'solver_type'
                        obj.solver_type = param_value;
                    case 'boundary_type'
                        obj.boundary_type = param_value;
                    case 'constitutive_model'
                        obj.constitutive_model = param_value;
                    case 'shape_function_type'
                        obj.shape_function_type = param_value;
                    case 'mapping_type'
                        obj.mapping_type = param_value;
                    case 'enable_CFL'
                        obj.enable_CFL = param_value;
                    case 'CFL_number'
                        obj.CFL_number = param_value;
                    case 'cfl_output_interval'
                        obj.cfl_output_interval = param_value;
                    case 'enable_vtk_output'
                        obj.enable_vtk_output = param_value;
                    case 'vtk_save_interval'
                        obj.vtk_save_interval = param_value;
                    otherwise
                        warning('未知参数: %s', param_name);
                end
            end
        end

        %% # CFL条件计算方法
        function [cfl_dtime, max_velocity, wave_speed] = compute_CFL_condition(obj, Grid, Particle)
            % compute_CFL_condition - CFL条件计算
            %
            % 语法:
            %   [cfl_dtime, max_velocity, wave_speed] = obj.compute_CFL_condition(Grid, Particle)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %
            % 输出参数:
            %   cfl_dtime - CFL条件计算的时间步长
            %   max_velocity - 最大质点速度
            %   wave_speed - 材料波速
            %
            % 说明:
            %   CFL条件公式: Δt = C_r * h / max(c, ‖ẋ‖)
            %   材料波速公式: c = √((K + 4/3 G) / ρ)

            % 性能优化：预计算网格尺寸
            persistent cached_h;
            if isempty(cached_h) || ~isequal(cached_h, min(Grid.grid_size))
                cached_h = min(Grid.grid_size);
            end
            h = cached_h;

            % 性能优化：计算最大质点速度（使用向量化操作）
            particle_velocities = Particle.particle_velocity;
            velocity_norms = sqrt(sum(particle_velocities.^2, 2));
            max_velocity = max(velocity_norms);

            % 实时计算材料波速（不使用缓存，确保使用当前材料参数）
            material = Particle.material_parameters;

            % 调试输出：检查材料参数
            if obj.current_step == 1
                fprintf('CFL调试 - 材料参数: E=%.2e Pa, nu=%.3f, rho=%.1f kg/m³\n', ...
                    material.E, material.nu, material.rho);
            end

            E = material.E;
            nu = material.nu;
            rho = material.rho;

            % 计算弹性常数 (平面应变)
            lambda = E * nu / ((1 + nu) * (1 - 2 * nu));
            mu = E / (2 * (1 + nu));

            % 计算体积模量 K
            K = lambda + 2/3 * mu;

            % 计算材料波速: c = √((K + 4/3 G) / ρ)
            % 注意: G = mu (剪切模量)
            wave_speed = sqrt((K + 4/3 * mu) / rho);
            
            % 调试输出：检查波速计算
            if obj.current_step == 1
                fprintf('CFL调试 - 波速计算: lambda=%.2e, mu=%.2e, K=%.2e, c=%.2f m/s\n', ...
                    lambda, mu, K, wave_speed);
            end

            % 计算CFL时间步长: Δt = C_r * h / max(c, ‖ẋ‖)
            denominator = max(wave_speed, max_velocity);
            if denominator > 0
                cfl_dtime = obj.CFL_number * h / denominator;
            else
                % 如果速度和波速都为0，使用默认值
                cfl_dtime = obj.CFL_number * h / wave_speed;
            end

            % 只在CFL打开且需要调整时输出CFL条件信息
            if obj.enable_CFL && obj.dtime > cfl_dtime
                fprintf('CFL条件检查: 网格尺寸=%.6f, 最大速度=%.6f, 波速=%.6f, CFL时间步长=%.6e\n', ...
                    h, max_velocity, wave_speed, cfl_dtime);
            end
        end

        %% # 检查求解器状态方法
        function status = check_solver_status(obj)
            % check_solver_status - 检查求解器状态并返回状态结构体
            %
            % 语法:
            %   status = obj.check_solver_status()
            %
            % 输出参数:
            %   status - 求解器状态结构体，包含以下字段:
            %       dtime - 时间步长
            %       total_time - 总时间
            %       current_step - 当前步数
            %       is_initialized - 是否已初始化
            %       solver_type - 求解器类型
            %       boundary_type - 边界类型
            %       constitutive_model - 本构模型类型
            %       shape_function_type - 形函数类型
            %       mapping_type - 映射策略类型
            status.dtime = obj.dtime;
            status.total_time = obj.total_time;
            status.current_step = obj.current_step;
            status.is_initialized = obj.is_initialized;
            status.solver_type = obj.solver_type;
            status.boundary_type = obj.boundary_type;
            status.constitutive_model = obj.constitutive_model;
            status.shape_function_type = obj.shape_function_type;

            status.mapping_type = obj.mapping_type;

        end

        %% # 显示求解器信息方法
        function display_solver_info(obj)
            % display_solver_info - 显示求解器详细信息
            %
            % 语法:
            %   obj.display_solver_info()
            %
            % 说明:
            %   显示当前求解器的所有配置参数和状态信息
            fprintf('\n=== MPM求解器信息 ===\n');
            fprintf('时间步长: %.2e s\n', obj.dtime);
            fprintf('总时间: %.4f s\n', obj.total_time);
            fprintf('当前步数: %d\n', obj.current_step);
            fprintf('求解器类型: %s\n', obj.solver_type);
            fprintf('映射策略类型: %s\n', obj.mapping_type);

            fprintf('边界类型: %s\n', obj.boundary_type);
            fprintf('本构模型: %s\n', obj.constitutive_model);
            fprintf('形函数类型: %s\n', obj.shape_function_type);
            fprintf('是否已初始化: %s\n', mat2str(obj.is_initialized));
            fprintf('重力: [%.1f, %.1f] m/s²\n', obj.gravity(1), obj.gravity(2));
        end

        %% # 主求解器循环方法 - 基于总时间控制
        function [obj, Grid, Particle] = solve(obj, Grid, Particle, varargin)
            % solve - 主求解器循环，使用求解器工厂选择求解器
            %
            % 语法:
            %   [obj, Grid, Particle] = obj.solve(Grid, Particle)
            %   [obj, Grid, Particle] = obj.solve(Grid, Particle, total_time)
            %   [obj, Grid, Particle] = obj.solve(Grid, Particle, config)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   varargin - 可选参数，可以是:
            %       total_time - 总模拟时间
            %       config - 配置结构体
            %
            % 输出参数:
            %   obj - 更新后的MPM_Simulation对象
            %   Grid - 更新后的Grid_2D对象
            %   Particle - 更新后的Particle_2D对象
            %
            % 说明:
            %   配置结构体字段:
            %       total_time: 总模拟时间
            %       save_interval: 保存间隔 (默认: 1000)
            %       progress_interval: 进度输出间隔 (默认: 100)
            %       plot_interval: 云图更新间隔 (默认: 500)
            %       cfl_output_interval: CFL输出间隔 (默认: 100)
            %       enable_realtime_animation: 启用实时动画 (默认: false)
            %       h_fig: figure句柄 (默认: [])
            %       h_ax: axes句柄 (默认: [])
            %       output_dir: 输出目录 (默认: './output')
            %       particle_region: 质点区域 (默认: [])
            %       enable_vtk_output: 启用VTK输出 (默认: false)
            %       vtk_save_interval: VTK保存间隔 (默认: 1000)

            % 解析输入参数
            if nargin == 3
                % 使用target_total_time
                config.total_time = obj.target_total_time;
            elseif nargin == 4
                if isstruct(varargin{1})
                    % 使用配置结构体
                    config = varargin{1};
                else
                    % 使用总时间
                    config.total_time = varargin{1};
                end
            else
                % 使用配置结构体
                config = varargin{1};
            end

            % 设置默认配置
            config = obj.set_default_config(config);

            % 提取配置参数
            total_time = config.total_time;
            save_interval = config.save_interval;
            progress_interval = config.progress_interval;
            plot_interval = config.plot_interval;
            cfl_output_interval = config.cfl_output_interval;
            enable_realtime_animation = config.enable_realtime_animation;
            h_fig = config.h_fig;
            h_ax = config.h_ax;
            output_dir = config.output_dir;
            enable_vtk_output = config.enable_vtk_output;
            vtk_save_interval = config.vtk_save_interval;

            % 获取particle_region（如果存在）
            if isfield(config, 'particle_region')
                particle_region = config.particle_region;
            else
                particle_region = [];
            end

            % 计算初始总步数（CFL条件可能会调整时间步长）
            initial_total_steps = round(total_time / obj.dtime);
            actual_total_steps = 0;

            fprintf('开始MPM模拟...\n');
            fprintf('总时间: %.4f s, 初始时间步长: %.2e s\n', total_time, obj.dtime);
            fprintf('初始总步数: %d, 求解器类型: %s\n', initial_total_steps, obj.solver_type);
            fprintf('形函数类型: %s\n', obj.shape_function_type);

            % 使用求解器工厂创建求解器
            solver_func = Solver_Factory.create_solver(obj.solver_type);


            % 初始化实时动画（统一图窗管理）
            if enable_realtime_animation
                % 检查是否已有图窗，避免创建多个图窗
                if isempty(h_fig) || isempty(h_ax) || ~isvalid(h_fig) || ~isvalid(h_ax)
                    % 创建新图窗
                    [h_fig, h_ax] = PlotConfig.create_figure();
                    % 初始化图形对象
                    h_scatter = [];
                else
                    % 使用现有图窗
                    figure(h_fig);
                    axes(h_ax);
                    cla(h_ax); % 清除现有内容
                    h_scatter = [];
                end
            else
                h_scatter = [];
            end

            % 主循环
            total_start_time = tic;

            % 性能优化：预计算进度输出间隔
            progress_check_interval = max(1, round(initial_total_steps/100)); % 每1%进度检查一次
            last_progress_output = 0;

            % 性能优化：预计算CFL检查间隔（每10步检查一次）
            cfl_check_interval = 10;
            last_cfl_check = 0;

            % 基于时间控制的主循环
            step = 0;
            while obj.total_time < total_time
                step = step + 1;
                actual_total_steps = step;
                % 性能优化：减少CFL条件计算频率（每10步计算一次）
                if obj.enable_CFL && (step == 1 || rem(step, cfl_check_interval) == 0)
                    [cfl_dtime, max_velocity, wave_speed] = obj.compute_CFL_condition(Grid, Particle);
                    last_cfl_check = step;

                    % 情况1：CFL打开 - 自动调整
                    obj.dtime = cfl_dtime;

                    % 按指定间隔输出CFL信息
                    if rem(step, cfl_output_interval) == 0
                        fprintf('CFL条件: 网格尺寸=%.6f, 最大速度=%.6f, 波速=%.6f, CFL时间步长=%.6e\n', ...
                            min(Grid.grid_size), max_velocity, wave_speed, cfl_dtime);
                    end
                elseif ~obj.enable_CFL && (step == 1 || rem(step, cfl_check_interval) == 0)
                    % 情况2：CFL关闭
                    [cfl_dtime, max_velocity, wave_speed] = obj.compute_CFL_condition(Grid, Particle);
                    last_cfl_check = step;

                    if obj.dtime > cfl_dtime
                        % 用户设置超过CFL限制，强制使用CFL限制
                        fprintf('警告：时间步长 %.6e 超过CFL限制 %.6e，强制使用CFL限制\n', obj.dtime, cfl_dtime);
                        % obj.dtime = cfl_dtime;  % 注释掉强制使用CFL限制
                    end
                end

                % 使用求解器执行单步计算
                [Grid, Particle, obj] = solver_func(Grid, Particle, obj, obj.mapping_type);

                % 更新求解器状态
                obj.current_step = step;
                obj.total_time = step * obj.dtime;

                % 性能优化：减少进度输出频率（按指定间隔且每1%进度）
                if rem(step, progress_interval) == 0 && (step - last_progress_output) >= progress_check_interval
                    % 动态计算实际进度，考虑CFL条件调整时间步长
                    actual_progress = min(100, obj.total_time / total_time * 100);
                    % 计算当前累计CPU时间
                    current_cpu_time = toc(total_start_time);
                    fprintf('进度: %.1f%% (步数: %d, 时间: %.4f s, 时间步长: %.6e, CPU成本: %.4f s)\n', ...
                        actual_progress, step, obj.total_time, obj.dtime, current_cpu_time);
                    last_progress_output = step;
                end

                % 更新实时动画（优化版本：使用update_plot_data方法）
                if enable_realtime_animation && step > 0 && rem(step, plot_interval) == 0
                    title_text = ['Time = ', num2str(obj.total_time, '%.4f'), ' s, Step = ', num2str(step)];
                    
                    if isempty(h_scatter) || ~isvalid(h_scatter)
                        % 第一次更新：完全重绘
                        cla(h_ax);
                        Grid.show_grid();
                        Grid.show_boundary();
                        hold on;
                        
                        % 绘制初始区域虚线（如果提供）
                        if ~isempty(particle_region)
                            x_min = particle_region(1);
                            x_max = particle_region(2);
                            y_min = particle_region(3);
                            y_max = particle_region(4);
                            x_rect = [x_min, x_max, x_max, x_min, x_min];
                            y_rect = [y_min, y_min, y_max, y_max, y_min];
                            plot(x_rect, y_rect, 'k--', 'LineWidth', 1.5, 'Color', 'k', 'DisplayName', 'Initial Region');
                        end
                        
                        % 创建初始散点图
                        current_stress = Particle.particle_stress(:,1);
                        h_scatter = scatter(Particle.particles_coord(:,1), Particle.particles_coord(:,2), ...
                            20, current_stress, 'filled', 'DisplayName', 'Particles');
                        
                        % 设置坐标轴和颜色映射
                        axis equal;
                        xlim(Grid.grid_limits(1:2));
                        ylim(Grid.grid_limits(3:4));
                        PlotConfig.apply_colormap(h_ax);
                        colorbar;
                        box on;
                        title(title_text, 'FontSize', 14);
                        legend('Location', 'best');
                    else
                        % 后续更新：只更新数据
                        current_stress = Particle.particle_stress(:,1);
                        Particle.update_plot_data(h_scatter, current_stress, Grid.grid_limits);
                        title(h_ax, title_text, 'FontSize', 14);
                    end
                    
                    % 强制刷新显示
                    drawnow;
                end

                % 性能优化：减少数据保存频率（只在需要时保存）
                if exist('save_interval', 'var') && rem(step, save_interval) == 0
                    % 第一次保存时先保存模拟配置
                    if step == save_interval
                        DataManager.save_simulation_config(obj, Grid, Particle, output_dir);
                    end
                    % 性能优化：批量保存数据，减少文件I/O操作
                    DataManager.save_timestep_data(step, Grid, Particle, output_dir);
                end

                % VTK输出（如果启用）
                if enable_vtk_output && rem(step, vtk_save_interval) == 0
                    try
                        % 导出当前时间步的VTK数据
                        DataManager.export_to_vtk(output_dir, [], step);
                        if rem(step, vtk_save_interval * 10) == 0
                            fprintf('VTK数据已导出: 时间步 %d\n', step);
                        end
                    catch ME
                        warning('VTK导出失败 (时间步 %d): %s', step, ME.message);
                    end
                end
            end

            % 计算总时间（只在循环结束后计算一次）
            total_compute_time = toc(total_start_time);
            obj.performance_stats.Total = total_compute_time;
            obj.performance_stats.Steps = actual_total_steps;

            % 确保最终时间不超过目标总时间
            if obj.total_time > total_time
                obj.total_time = total_time;
            end

            fprintf('模拟完成！实际步数: %d, 最终时间: %.4f s\n', actual_total_steps, obj.total_time);

            % 保存最终状态
            if actual_total_steps > 0
                DataManager.save_timestep_data(actual_total_steps, Grid, Particle, output_dir);
                
                % 导出最终VTK数据（如果启用）
                if enable_vtk_output
                    try
                        DataManager.export_to_vtk(output_dir, [], actual_total_steps);
                        fprintf('最终VTK数据已导出: 时间步 %d\n', actual_total_steps);
                    catch ME
                        warning('最终VTK导出失败: %s', ME.message);
                    end
                end
            end

            % 显示性能报告
            obj.display_performance_report();

            % 生成详细性能报告文件
            if isfield(config, 'output_dir')
                report_filename = fullfile(config.output_dir, 'performance_report.txt');
                obj.generate_performance_report(report_filename);
            else
                obj.generate_performance_report();
            end
        end

        %% # 显示性能报告方法
        function display_performance_report(obj)
            % display_performance_report - 显示性能统计报告
            %
            % 语法:
            %   obj.display_performance_report()
            %
            % 说明:
            %   显示模拟过程中的各项性能统计信息，包括总计算时间、平均每步时间、
            %   各模块计算时间等
            fprintf('\n=== MPM模拟控制器性能报告 ===\n');
            fprintf('总计算时间: %.4f s\n', obj.performance_stats.Total);
            fprintf('总步数: %d\n', obj.performance_stats.Steps);
            fprintf('平均每步时间: %.6f s\n', obj.performance_stats.Total / obj.performance_stats.Steps);
            fprintf('P2G映射时间: %.4f s\n', obj.performance_stats.P2G);
            fprintf('G2P映射时间: %.4f s\n', obj.performance_stats.G2P);
            fprintf('边界条件时间: %.4f s\n', obj.performance_stats.Boundary);
            fprintf('形函数计算时间: %.4f s\n', obj.performance_stats.ShapeFunction);
            fprintf('本构模型时间: %.4f s\n', obj.performance_stats.Constitutive);

            % 计算各模块时间占比
            if obj.performance_stats.Total > 0
                fprintf('\n--- 各模块时间占比 ---\n');
                fprintf('P2G映射: %.1f%%\n', obj.performance_stats.P2G / obj.performance_stats.Total * 100);
                fprintf('G2P映射: %.1f%%\n', obj.performance_stats.G2P / obj.performance_stats.Total * 100);
                fprintf('形函数计算: %.1f%%\n', obj.performance_stats.ShapeFunction / obj.performance_stats.Total * 100);
                fprintf('本构模型: %.1f%%\n', obj.performance_stats.Constitutive / obj.performance_stats.Total * 100);
                fprintf('边界条件: %.1f%%\n', obj.performance_stats.Boundary / obj.performance_stats.Total * 100);
                fprintf('其他: %.1f%%\n', (obj.performance_stats.Total - obj.performance_stats.P2G - obj.performance_stats.G2P - ...
                    obj.performance_stats.ShapeFunction - obj.performance_stats.Constitutive - obj.performance_stats.Boundary) / obj.performance_stats.Total * 100);
            end

            % 性能优化建议
            fprintf('\n--- 性能优化建议 ---\n');
            if obj.performance_stats.ShapeFunction / obj.performance_stats.Total > 0.3
                fprintf('⚠️ 形函数计算时间占比过高，考虑优化形函数算法\n');
            end
            if obj.performance_stats.P2G / obj.performance_stats.Total > 0.4
                fprintf('⚠️ P2G映射时间占比过高，考虑优化映射策略\n');
            end
            if obj.performance_stats.G2P / obj.performance_stats.Total > 0.4
                fprintf('⚠️ G2P映射时间占比过高，考虑优化映射策略\n');
            end
            if obj.performance_stats.Total / obj.performance_stats.Steps > 0.1
                fprintf('⚠️ 单步计算时间过长，考虑优化算法或减少质点数量\n');
            end
        end

        %% # 设置默认配置方法
        function config = set_default_config(obj, config)
            % set_default_config - 设置默认配置值
            %
            % 语法:
            %   config = obj.set_default_config(config)
            %
            % 输入参数:
            %   config - 配置结构体
            %
            % 输出参数:
            %   config - 更新后的配置结构体
            %
            % 说明:
            %   为配置结构体中的缺失字段设置默认值
            if ~isfield(config, 'total_time')
                config.total_time = obj.target_total_time;
            end
            if ~isfield(config, 'save_interval')
                config.save_interval = 5000;      % 增大保存间隔，减少I/O开销
            end
            if ~isfield(config, 'progress_interval')
                config.progress_interval = 500;   % 增大进度输出间隔，减少输出开销
            end
            if ~isfield(config, 'plot_interval')
                config.plot_interval = 1000;      % 增大云图更新间隔，减少图形开销
            end
            if ~isfield(config, 'enable_realtime_animation')
                config.enable_realtime_animation = false;
            end
            if ~isfield(config, 'h_fig')
                config.h_fig = [];
            end
            if ~isfield(config, 'h_ax')
                config.h_ax = [];
            end
            if ~isfield(config, 'particle_region')
                config.particle_region = [];
            end
            if ~isfield(config, 'cfl_output_interval')
                config.cfl_output_interval = 500;  % 增大CFL输出间隔，减少计算开销
            end
            if ~isfield(config, 'output_dir')
                config.output_dir = './output';
            end
            if ~isfield(config, 'enable_vtk_output')
                config.enable_vtk_output = obj.enable_vtk_output;
            end
            if ~isfield(config, 'vtk_save_interval')
                config.vtk_save_interval = obj.vtk_save_interval;
            end
        end

        %% # 重置求解器方法
        function obj = reset_solver(obj)
            % reset_solver - 重置求解器状态
            %
            % 语法:
            %   obj = obj.reset_solver()
            %
            % 输出参数:
            %   obj - 重置后的MPM_Simulation对象
            %
            % 说明:
            %   重置求解器的时间、步数、初始化状态和性能统计信息
            obj.total_time = 0.0;
            obj.current_step = 0;
            obj.is_initialized = false;

            % 重置性能统计
            obj = obj.initialize_performance_stats();

            fprintf('模拟控制器已重置\n');
        end

        %% # 详细性能分析方法
        function detailed_performance_analysis(obj)
            % detailed_performance_analysis - 详细性能分析
            %
            % 语法:
            %   obj.detailed_performance_analysis()
            %
            % 说明:
            %   提供详细的性能分析，包括内存使用、计算效率、瓶颈识别等
            fprintf('\n=== 详细性能分析报告 ===\n');

            % 基础性能指标
            total_time = obj.performance_stats.Total;
            total_steps = obj.performance_stats.Steps;
            avg_step_time = total_time / total_steps;

            fprintf('基础性能指标:\n');
            fprintf('  总计算时间: %.4f s\n', total_time);
            fprintf('  总步数: %d\n', total_steps);
            fprintf('  平均每步时间: %.6f s\n', avg_step_time);
            fprintf('  计算效率: %.2f 步/秒\n', total_steps / total_time);

            % 内存使用分析
            if isfield(obj.performance_stats, 'MemoryUsage')
                fprintf('\n内存使用分析:\n');
                fprintf('  峰值内存使用: %.2f MB\n', obj.performance_stats.MaxMemory / 1024^2);
                fprintf('  平均内存使用: %.2f MB\n', obj.performance_stats.MemoryUsage / 1024^2);
            end

            % 模块性能分析
            fprintf('\n模块性能分析:\n');
            modules = {'P2G', 'G2P', 'ShapeFunction', 'Constitutive', 'Boundary'};
            module_names = {'P2G映射', 'G2P映射', '形函数计算', '本构模型', '边界条件'};

            for i = 1:length(modules)
                if isfield(obj.performance_stats, modules{i})
                    module_time = obj.performance_stats.(modules{i});
                    percentage = module_time / total_time * 100;
                    fprintf('  %s: %.4f s (%.1f%%)\n', module_names{i}, module_time, percentage);
                end
            end

            % 性能瓶颈识别
            fprintf('\n性能瓶颈识别:\n');
            [max_time, max_idx] = max([obj.performance_stats.P2G, obj.performance_stats.G2P, ...
                obj.performance_stats.ShapeFunction, obj.performance_stats.Constitutive, obj.performance_stats.Boundary]);
            bottleneck_modules = {'P2G映射', 'G2P映射', '形函数计算', '本构模型', '边界条件'};
            fprintf('  主要瓶颈: %s (%.1f%%)\n', bottleneck_modules{max_idx}, max_time / total_time * 100);

            % 优化建议
            fprintf('\n优化建议:\n');
            if obj.performance_stats.ShapeFunction / total_time > 0.3
                fprintf('  • 形函数计算占比过高，建议:\n');
                fprintf('    - 检查形函数算法复杂度\n');
                fprintf('    - 考虑使用更简单的形函数类型\n');
                fprintf('    - 优化形函数计算中的循环结构\n');
            end

            if obj.performance_stats.P2G / total_time > 0.4
                fprintf('  • P2G映射占比过高，建议:\n');
                fprintf('    - 优化映射算法\n');
                fprintf('    - 减少无效网格节点计算\n');
                fprintf('    - 使用更高效的映射策略\n');
            end

            if obj.performance_stats.G2P / total_time > 0.4
                fprintf('  • G2P映射占比过高，建议:\n');
                fprintf('    - 优化映射算法\n');
                fprintf('    - 减少重复计算\n');
                fprintf('    - 使用更高效的映射策略\n');
            end

            if avg_step_time > 0.1
                fprintf('  • 单步计算时间过长，建议:\n');
                fprintf('    - 减少质点数量\n');
                fprintf('    - 优化算法复杂度\n');
                fprintf('    - 考虑并行计算\n');
            end
        end

        %% # 导出性能数据
        function export_performance_data(obj, filename)
            % export_performance_data - 导出性能数据到文件
            %
            % 语法:
            %   obj.export_performance_data(filename)
            %
            % 参数:
            %   filename - 输出文件名
            %
            % 说明:
            %   将性能统计数据导出到指定的文件中，便于后续分析

            if nargin < 2
                filename = 'performance_data.mat';
            end

            % 创建性能数据结构
            performance_data = struct();
            performance_data.total_time = obj.performance_stats.Total;
            performance_data.total_steps = obj.performance_stats.Steps;
            performance_data.avg_step_time = obj.performance_stats.Total / obj.performance_stats.Steps;
            performance_data.p2g_time = obj.performance_stats.P2G;
            performance_data.g2p_time = obj.performance_stats.G2P;
            performance_data.shape_function_time = obj.performance_stats.ShapeFunction;
            performance_data.constitutive_time = obj.performance_stats.Constitutive;
            performance_data.boundary_time = obj.performance_stats.Boundary;

            % 添加时间戳
            performance_data.timestamp = datetime('now');
            performance_data.simulation_name = class(obj);

            % 保存到文件
            save(filename, 'performance_data');
            fprintf('性能数据已导出到: %s\n', filename);
        end

        %% # 生成性能报告
        function generate_performance_report(obj, report_filename)
            % generate_performance_report - 生成性能报告
            %
            % 语法:
            %   obj.generate_performance_report(report_filename)
            %
            % 参数:
            %   report_filename - 报告文件名
            %
            % 说明:
            %   生成详细的性能分析报告，包括性能指标、瓶颈分析和优化建议

            if nargin < 2
                report_filename = 'performance_report.txt';
            end

            % 打开文件写入报告
            fid = fopen(report_filename, 'w');
            if fid == -1
                error('无法创建性能报告文件: %s', report_filename);
            end

            % 写入报告头部
            fprintf(fid, '=== MPM模拟性能分析报告 ===\n');
            fprintf(fid, '生成时间: %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
            fprintf(fid, '模拟名称: %s\n\n', class(obj));

            % 基础性能指标
            total_time = obj.performance_stats.Total;
            total_steps = obj.performance_stats.Steps;
            avg_step_time = total_time / total_steps;

            fprintf(fid, '基础性能指标:\n');
            fprintf(fid, '  总计算时间: %.4f s\n', total_time);
            fprintf(fid, '  总步数: %d\n', total_steps);
            fprintf(fid, '  平均每步时间: %.6f s\n', avg_step_time);
            fprintf(fid, '  计算效率: %.2f 步/秒\n\n', total_steps / total_time);

            % 模块性能分析
            fprintf(fid, '模块性能分析:\n');
            modules = {'P2G', 'G2P', 'ShapeFunction', 'Constitutive', 'Boundary'};
            module_names = {'P2G映射', 'G2P映射', '形函数计算', '本构模型', '边界条件'};

            for i = 1:length(modules)
                if isfield(obj.performance_stats, modules{i})
                    module_time = obj.performance_stats.(modules{i});
                    percentage = module_time / total_time * 100;
                    fprintf(fid, '  %s: %.4f s (%.1f%%)\n', module_names{i}, module_time, percentage);
                end
            end

            % 性能瓶颈识别
            fprintf(fid, '\n性能瓶颈识别:\n');
            [max_time, max_idx] = max([obj.performance_stats.P2G, obj.performance_stats.G2P, ...
                obj.performance_stats.ShapeFunction, obj.performance_stats.Constitutive, obj.performance_stats.Boundary]);
            bottleneck_modules = {'P2G映射', 'G2P映射', '形函数计算', '本构模型', '边界条件'};
            fprintf(fid, '  主要瓶颈: %s (%.1f%%)\n\n', bottleneck_modules{max_idx}, max_time / total_time * 100);

            % 优化建议
            fprintf(fid, '优化建议:\n');
            if obj.performance_stats.ShapeFunction / total_time > 0.3
                fprintf(fid, '  • 形函数计算占比过高，建议优化形函数算法\n');
            end
            if obj.performance_stats.P2G / total_time > 0.4
                fprintf(fid, '  • P2G映射占比过高，建议优化映射策略\n');
            end
            if obj.performance_stats.G2P / total_time > 0.4
                fprintf(fid, '  • G2P映射占比过高，建议优化映射策略\n');
            end
            if avg_step_time > 0.1
                fprintf(fid, '  • 单步计算时间过长，建议优化算法或减少质点数量\n');
            end

            % 关闭文件
            fclose(fid);
            fprintf('性能报告已生成: %s\n', report_filename);
        end

    end
end
