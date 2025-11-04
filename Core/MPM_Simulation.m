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

            % 获取网格尺寸 (取最小网格尺寸)
            h = min(Grid.grid_size);

            % 计算最大质点速度
            particle_velocities = Particle.particle_velocity;
            velocity_norms = sqrt(particle_velocities(:,1).^2 + particle_velocities(:,2).^2);
            max_velocity = max(velocity_norms);

            % 获取材料参数
            material = Particle.material_parameters;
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
            
            % 获取particle_region（如果存在）
            if isfield(config, 'particle_region')
                particle_region = config.particle_region;
            else
                particle_region = [];
            end

            % 计算总步数
            total_steps = round(total_time / obj.dtime);

            fprintf('开始MPM模拟...\n');
            fprintf('总时间: %.4f s, 时间步长: %.2e s\n', total_time, obj.dtime);
            fprintf('总步数: %d, 求解器类型: %s\n', total_steps, obj.solver_type);
            fprintf('形函数类型: %s\n', obj.shape_function_type);

            % 使用求解器工厂创建求解器
            solver_func = Solver_Factory.create_solver(obj.solver_type);

            h_particles = [];

            % 初始化实时动画
            if enable_realtime_animation
                fprintf('初始化实时动画...\n');
                if isempty(h_fig) || isempty(h_ax)
                    [h_fig, h_ax] = Visualizer.show_initial_state(Grid, Particle);
                    hold on;
                    h_particles = Particle.show_value(Particle.particle_stress(:, 1), Grid.grid_limits);
                    Grid.show_grid();
                    Grid.show_boundary();
                    PlotConfig.apply_colormap(gca);
                    colorbar;
                    % 设置初始标题
                    title_text = ['Time = ', num2str(0, '%.4f'), ' s, Step = 0'];
                    title(h_ax, title_text, 'FontSize', PlotConfig.Font.TitleSize);
                    drawnow;
                end
            end

            % 主循环
            for step = 1:total_steps
                tic_step = tic;

                % 检查CFL条件并调整时间步长
                [cfl_dtime, max_velocity, wave_speed] = obj.compute_CFL_condition(Grid, Particle);

                if obj.enable_CFL
                    % 情况1：CFL打开 - 自动调整
                    obj.dtime = cfl_dtime;
                    % 重新计算总步数
                    total_steps = round(total_time / obj.dtime);
                    
                    % 按指定间隔输出CFL信息
                    if rem(step, cfl_output_interval) == 0
                        fprintf('CFL条件: 网格尺寸=%.6f, 最大速度=%.6f, 波速=%.6f, CFL时间步长=%.6e\n', ...
                            min(Grid.grid_size), max_velocity, wave_speed, cfl_dtime);
                    end
                else
                    % 情况2：CFL关闭 - 安全检查
                    if obj.dtime > cfl_dtime
                        % 用户设置超过CFL限制，强制使用CFL限制
                        fprintf('警告：时间步长 %.6e 超过CFL限制 %.6e，强制使用CFL限制\n', obj.dtime, cfl_dtime);
                        obj.dtime = cfl_dtime;
                        % 重新计算总步数
                        total_steps = round(total_time / obj.dtime);
                    end
                    % 如果用户设置小于CFL限制，保持用户设置
                end

                % 使用求解器执行单步计算
                [Grid, Particle] = solver_func(Grid, Particle, obj, obj.mapping_type);

                % 更新求解器状态
                obj.current_step = step;
                obj.total_time = step * obj.dtime;

                % 定期输出进度（按指定间隔或每1%进度）
                if rem(step, progress_interval) == 0 || rem(step, max(1, round(total_steps/100))) == 0
                    progress = step / total_steps * 100;
                    fprintf('进度: %.1f%% (步数: %d/%d, 时间: %.4f s, 时间步长: %.6e, CPU成本: %.4f s)\n', ...
                        progress, step, total_steps, obj.total_time, obj.dtime, step_time);
                end

                % 更新实时动画
                if enable_realtime_animation && step > 0 && rem(step, plot_interval) == 0
                    title_text = ['Time = ', num2str(obj.total_time, '%.4f'), ' s, Step = ', num2str(step)];
                    Visualizer.update_realtime_animation(Grid, Particle, title_text, h_fig, h_ax, particle_region);
                end

                % 定期保存数据
                if exist('save_interval', 'var') && rem(step, save_interval) == 0
                    % 第一次保存时先保存模拟配置
                    if step == save_interval
                        DataManager.save_simulation_config(obj, Grid, Particle, output_dir);
                    end
                    DataManager.save_timestep_data(step, Grid, Particle, output_dir);
                end

                % 更新性能统计
                step_time = toc(tic_step);
                obj.performance_stats.Total = obj.performance_stats.Total + step_time;
                obj.performance_stats.Steps = obj.performance_stats.Steps + 1;
            end

            fprintf('模拟完成！总步数: %d, 最终时间: %.4f s\n', total_steps, obj.total_time);

            % 保存最终状态
            if total_steps > 0
                DataManager.save_timestep_data(total_steps, Grid, Particle, output_dir);
            end

            % 显示性能报告
            obj.display_performance_report();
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
                config.save_interval = 1000;
            end
            if ~isfield(config, 'progress_interval')
                config.progress_interval = 100;
            end
            if ~isfield(config, 'plot_interval')
                config.plot_interval = 500;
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
                config.cfl_output_interval = 100;  % 默认每100步输出一次CFL信息
            end
            if ~isfield(config, 'output_dir')
                config.output_dir = './output';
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
    end
end
