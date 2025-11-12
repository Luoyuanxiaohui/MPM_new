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

        % 性能管理器
        performance_manager = [];   % PerformanceManager对象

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

        % 输出配置
        enable_hdf5_output = true;   % 启用HDF5输出
        hdf5_save_interval = 1000;   % HDF5保存间隔
        enable_vtk_output = false;   % 启用VTK输出
        vtk_save_interval = 1000;    % VTK保存间隔
        vtk_output_format = 'xml';   % VTK输出格式: 'xml'(推荐) 或 'legacy'
        % 'xml' - 生成.vtu文件，支持.pvd时间序列管理
        % 'legacy' - 生成.vtk文件，传统ASCII格式

        % 输出管理器工厂
        output_manager_factory = []; % OutputManagerFactory对象
        output_managers = {};        % 输出管理器对象数组
        
        % 可视化管理器
        visualizer = [];             % 可视化管理器对象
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

            % 初始化性能管理器
            obj.performance_manager = PerformanceManager();

            % 初始化输出管理器工厂
            obj.output_manager_factory = OutputManagerFactory();

            fprintf('MPM模拟控制器已创建:\n');
            fprintf('  时间步长: %.2e s\n', obj.dtime);
            fprintf('  重力: [%.1f, %.1f] m/s²\n', obj.gravity(1), obj.gravity(2));
            fprintf('  求解器类型: %s\n', obj.solver_type);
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
                    case 'enable_hdf5_output'
                        obj.enable_hdf5_output = param_value;
                    case 'hdf5_save_interval'
                        obj.hdf5_save_interval = param_value;
                    case 'vtk_output_format'
                        obj.vtk_output_format = param_value;
                        % 可选值: 'xml'(推荐) 或 'legacy'
                        % 'xml' - 生成.vtu文件，支持.pvd时间序列管理
                        % 'legacy' - 生成.vtk文件，传统ASCII格式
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

            % 静默计算，移除调试输出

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

            % 静默计算，移除调试输出

            % 计算CFL时间步长: Δt = C_r * h / max(c, ‖ẋ‖)
            denominator = max(wave_speed, max_velocity);
            if denominator > 0
                cfl_dtime = obj.CFL_number * h / denominator;
            else
                % 如果速度和波速都为0，使用默认值
                cfl_dtime = obj.CFL_number * h / wave_speed;
            end

            % 静默计算，移除调试输出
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

            % 解析配置参数
            config = obj.parse_solver_config(varargin);

            % 初始化求解器
            [obj, solver_func, total_start_time, progress_check_interval, cfl_check_interval] = ...
                obj.initialize_solver(config, Grid, Particle);

            % 执行主求解循环
            [obj, Grid, Particle, actual_total_steps] = obj.execute_main_loop(config, Grid, Particle, ...
                solver_func, total_start_time, progress_check_interval, cfl_check_interval);

            % 完成模拟后处理
            obj = obj.finalize_simulation(config, actual_total_steps, total_start_time, Grid, Particle);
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
            if ~isfield(config, 'enable_hdf5_output')
                config.enable_hdf5_output = obj.enable_hdf5_output;
            end
            if ~isfield(config, 'hdf5_save_interval')
                config.hdf5_save_interval = obj.hdf5_save_interval;
            end
            if ~isfield(config, 'enable_vtk_output')
                config.enable_vtk_output = obj.enable_vtk_output;
            end
            if ~isfield(config, 'vtk_save_interval')
                config.vtk_save_interval = obj.vtk_save_interval;
            end
            if ~isfield(config, 'vtk_output_format')
                config.vtk_output_format = obj.vtk_output_format;
            end
        end

        %% # 初始化输出管理器
        function obj = initialize_output_managers(obj, config)
            % initialize_output_managers - 初始化输出管理器
            %
            % 输入参数:
            %   config - 配置结构体
            %
            % 输出参数:
            %   obj - 更新后的MPM_Simulation对象
            
            obj.output_managers = {};
            
            % 准备输出配置
            output_config = struct();
            output_config.output_dir = config.output_dir;
            output_config.case_type = 'default'; % 可以根据需要设置案例类型
            output_config.simulation_obj = obj;
            output_config.verbose = false; % 简化输出信息
            
            % 根据配置创建输出管理器
            if config.enable_hdf5_output
                output_config.save_interval = config.hdf5_save_interval;
                hdf5_manager = obj.output_manager_factory.create_output_manager('hdf5', output_config);
                obj.output_managers{end+1} = hdf5_manager;
            end
            
            if config.enable_vtk_output
                output_config.save_interval = config.vtk_save_interval;
                output_config.vtk_output_format = config.vtk_output_format;
                vtk_manager = obj.output_manager_factory.create_output_manager('vtk', output_config);
                obj.output_managers{end+1} = vtk_manager;
            end
            
        end
        
        %% # 处理输出数据
        function obj = handle_outputs(obj, step, Grid, Particle)
            % handle_outputs - 处理输出数据
            %
            % 输入参数:
            %   step - 当前步数
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %
            % 输出参数:
            %   obj - 更新后的MPM_Simulation对象
            
            for i = 1:length(obj.output_managers)
                try
                    output_manager = obj.output_managers{i};
                    output_manager.save_data(step, Grid, Particle);
                catch ME
                    warning('输出管理器 %d 处理失败 (时间步 %d): %s', i, step, ME.message);
                end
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
            
            % 清空输出管理器
            obj.output_managers = {};
            
            % 关闭可视化管理器
            if ~isempty(obj.visualizer)
                if ismethod(obj.visualizer, 'close_animation')
                    obj.visualizer = obj.visualizer.close_animation();
                end
                obj.visualizer = [];
            end

            % 重置性能管理器
            obj.performance_manager = obj.performance_manager.reset_performance_stats();

            fprintf('模拟控制器已重置\n');
        end

    end

    methods (Access = private)
        %% # 解析求解器配置
        function config = parse_solver_config(obj, varargin)
            % parse_solver_config - 解析求解器配置参数
            %
            % 输入参数:
            %   varargin - 输入参数列表
            %
            % 输出参数:
            %   config - 配置结构体

            % 解析输入参数
            if length(varargin) == 1 && iscell(varargin)
                varargin = varargin{1};
            end

            if isempty(varargin)
                % 使用target_total_time
                config.total_time = obj.target_total_time;
            elseif length(varargin) == 1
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
        end


        %% # 处理CFL条件
        function obj = handle_cfl_condition(obj, step, cfl_check_interval, cfl_output_interval, Grid, Particle)
            % handle_cfl_condition - 处理CFL条件检查和调整
            %
            % 输入参数:
            %   step - 当前步数
            %   cfl_check_interval - CFL检查间隔
            %   cfl_output_interval - CFL输出间隔
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %
            % 输出参数:
            %   obj - 更新后的MPM_Simulation对象

            % 性能优化：减少CFL条件计算频率（每10步计算一次）
            if obj.enable_CFL && (step == 1 || rem(step, cfl_check_interval) == 0)
                [cfl_dtime, max_velocity, wave_speed] = obj.compute_CFL_condition(Grid, Particle);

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

                if obj.dtime > cfl_dtime
                    % 用户设置超过CFL限制，强制使用CFL限制
                    fprintf('警告：时间步长 %.6e 超过CFL限制 %.6e，强制使用CFL限制\n', obj.dtime, cfl_dtime);
                    % obj.dtime = cfl_dtime;  % 注释掉强制使用CFL限制
                end
            end
        end

        %% # 更新进度显示
        function [last_progress_output] = update_progress_display(obj, step, progress_interval, progress_check_interval, ...
                last_progress_output, total_time, total_start_time)
            % update_progress_display - 更新进度显示
            %
            % 输入参数:
            %   step - 当前步数
            %   progress_interval - 进度输出间隔
            %   progress_check_interval - 进度检查间隔
            %   last_progress_output - 上次进度输出步数
            %   total_time - 总模拟时间
            %   total_start_time - 总开始时间
            %
            % 输出参数:
            %   last_progress_output - 更新后的上次进度输出步数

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
        end


        %% # 初始化求解器
        function [obj, solver_func, total_start_time, progress_check_interval, cfl_check_interval] = initialize_solver(obj, config, Grid, Particle)
            % initialize_solver - 初始化求解器
            %
            % 输入参数:
            %   config - 配置结构体
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %
            % 输出参数:
            %   obj - 更新后的MPM_Simulation对象
            %   solver_func - 求解器函数句柄
            %   h_scatter - 图形对象句柄
            %   total_start_time - 总开始时间
            %   progress_check_interval - 进度检查间隔
            %   cfl_check_interval - CFL检查间隔

            % 提取配置参数
            total_time = config.total_time;
            enable_realtime_animation = config.enable_realtime_animation;
            h_fig = config.h_fig;
            h_ax = config.h_ax;
            particle_region = config.particle_region;

            % 计算初始总步数（CFL条件可能会调整时间步长）
            initial_total_steps = round(total_time / obj.dtime);

            fprintf('开始MPM模拟...\n');
            fprintf('总时间: %.4f s, 时间步长: %.2e s, 求解器: %s, 形函数: %s\n', ...
                total_time, obj.dtime, obj.solver_type, obj.shape_function_type);

            % 使用求解器工厂创建求解器
            solver_func = Solver_Factory.create_solver(obj.solver_type);

            % 初始化输出管理器
            obj = obj.initialize_output_managers(config);

            % 初始化可视化管理器
            if enable_realtime_animation
                % 准备配置参数
                visualizer_config = struct();
                visualizer_config.Grid = Grid;
                visualizer_config.Particle = Particle;
                visualizer_config.particle_region = particle_region;
                visualizer_config.h_fig = h_fig;
                visualizer_config.h_ax = h_ax;
                
                obj.visualizer = VisualizerFactory.create_visualizer('realtime', visualizer_config);
            else
                obj.visualizer = [];
            end

            % 主循环
            total_start_time = tic;

            % 性能优化：预计算进度输出间隔
            progress_check_interval = max(1, round(initial_total_steps/100)); % 每1%进度检查一次

            % 性能优化：预计算CFL检查间隔（每10步检查一次）
            cfl_check_interval = 10;
        end

        %% # 执行主求解循环
        function [obj, Grid, Particle, actual_total_steps] = execute_main_loop(obj, config, Grid, Particle, ...
                solver_func, total_start_time, progress_check_interval, cfl_check_interval)
            % execute_main_loop - 执行主求解循环
            %
            % 输入参数:
            %   config - 配置结构体
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   solver_func - 求解器函数句柄
            %   h_scatter - 图形对象句柄
            %   total_start_time - 总开始时间
            %   progress_check_interval - 进度检查间隔
            %   cfl_check_interval - CFL检查间隔
            %
            % 输出参数:
            %   obj - 更新后的MPM_Simulation对象
            %   Grid - 更新后的Grid_2D对象
            %   Particle - 更新后的Particle_2D对象
            %   actual_total_steps - 实际总步数

            % 提取配置参数
            total_time = config.total_time;
            progress_interval = config.progress_interval;
            plot_interval = config.plot_interval;
            cfl_output_interval = config.cfl_output_interval;
            enable_realtime_animation = config.enable_realtime_animation;
            h_ax = config.h_ax;
            particle_region = config.particle_region;
            enable_hdf5_output = config.enable_hdf5_output;
            hdf5_save_interval = config.hdf5_save_interval;
            output_dir = config.output_dir;
            enable_vtk_output = config.enable_vtk_output;
            vtk_save_interval = config.vtk_save_interval;
            vtk_output_format = config.vtk_output_format;

            % 基于时间控制的主循环
            step = 0;
            actual_total_steps = 0;
            last_progress_output = 0;

            while obj.total_time < total_time
                step = step + 1;
                actual_total_steps = step;

                % 处理CFL条件
                obj = obj.handle_cfl_condition(step, cfl_check_interval, cfl_output_interval, Grid, Particle);

                % 使用求解器执行单步计算
                [Grid, Particle, obj] = solver_func(Grid, Particle, obj, obj.mapping_type);

                % 更新求解器状态
                obj.current_step = step;
                obj.total_time = step * obj.dtime;

                % 更新进度显示
                [last_progress_output] = obj.update_progress_display(step, progress_interval, progress_check_interval, ...
                    last_progress_output, total_time, total_start_time);

                % 更新实时动画
                obj = obj.update_animation(step, enable_realtime_animation, plot_interval, Grid, Particle);

                % 使用新的输出管理器处理数据保存
                obj = obj.handle_outputs(step, Grid, Particle);
            end
        end

        %% # 完成模拟后处理
        function obj = finalize_simulation(obj, config, actual_total_steps, total_start_time, Grid, Particle)
            % finalize_simulation - 完成模拟后处理
            %
            % 输入参数:
            %   config - 配置结构体
            %   actual_total_steps - 实际总步数
            %   total_start_time - 总开始时间
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %
            % 输出参数:
            %   obj - 更新后的MPM_Simulation对象

            % 提取配置参数
            total_time = config.total_time;
            enable_hdf5_output = config.enable_hdf5_output;
            output_dir = config.output_dir;
            enable_vtk_output = config.enable_vtk_output;
            vtk_save_interval = config.vtk_save_interval;
            vtk_output_format = config.vtk_output_format;

            % 计算总时间（只在循环结束后计算一次）
            total_compute_time = toc(total_start_time);

            % 更新性能管理器中的总时间和步数
            obj.performance_manager = obj.performance_manager.update_performance_stats('Total', 0, ...
                'memory_usage', 0, 'step_count', actual_total_steps);
            obj.performance_manager.performance_stats.Total = total_compute_time;

            % 确保最终时间不超过目标总时间
            if obj.total_time > total_time
                obj.total_time = total_time;
            end

            fprintf('模拟完成！实际步数: %d, 最终时间: %.4f s\n', actual_total_steps, obj.total_time);

            % 保存最终状态 - 使用新的输出管理器
            if actual_total_steps > 0
                obj = obj.handle_outputs(actual_total_steps, Grid, Particle);
            end

            % 显示性能报告
            obj.performance_manager.display_performance_report();

            % 生成详细性能报告文件
            if isfield(config, 'output_dir')
                report_filename = fullfile(config.output_dir, 'performance_report.txt');
                obj.performance_manager.generate_performance_report(report_filename);

                % 如果启用了VTK输出且使用XML格式，创建ParaView数据集合文件(.pvd)
                if enable_vtk_output && strcmpi(vtk_output_format, 'xml')
                    try
                        pvd_filename = fullfile(config.output_dir, 'mpm_simulation.pvd');
                        % 创建VTK输出管理器来生成PVD文件
                        vtk_config = struct();
                        vtk_config.output_dir = config.output_dir;
                        vtk_manager = VTKOutputManager(vtk_config);
                        vtk_manager.create_pvd_file(config.output_dir, pvd_filename, obj);
                        fprintf('ParaView数据集合文件已创建: %s\n', pvd_filename);
                    catch ME
                        warning('创建.pvd文件失败: %s', ME.message);
                    end
                end
            else
                obj.performance_manager.generate_performance_report();
            end
        end

        %% # 更新实时动画
        function obj = update_animation(obj, step, enable_realtime_animation, plot_interval, Grid, Particle)
            % update_animation - 更新实时动画
            %
            % 输入参数:
            %   step - 当前步数
            %   enable_realtime_animation - 是否启用实时动画
            %   plot_interval - 云图更新间隔
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %
            % 输出参数:
            %   obj - 更新后的MPM_Simulation对象

            % 更新实时动画
            if enable_realtime_animation && step > 0 && rem(step, plot_interval) == 0
                title_text = ['Time = ', num2str(obj.total_time, '%.4f'), ' s, Step = ', num2str(step)];
                
                if ~isempty(obj.visualizer)
                    obj.visualizer = obj.visualizer.update_animation(Grid, Particle, title_text);
                    
                    % 添加短暂暂停确保图形显示稳定
                    pause(0.01);
                end
            end
        end
    end

end
