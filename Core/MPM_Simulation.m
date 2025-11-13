% MPM模拟控制器类
% 实现MPM模拟流程管理和求解器控制
% 基于MPM方法的模拟流程管理
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月13日
% ================================================================
classdef MPM_Simulation
    %% # MPM模拟控制器类 - 主控制器，专注于模拟流程管理

    properties (SetAccess = public, GetAccess = public)
        % 时间控制参数
        dtime = 1e-4;           % 时间步长
        total_time = 0.0;       % 当前时间
        target_total_time = 5.0; % 目标总时间
        gravity = [0.0, -9.8];  % 重力加速度
        enable_CFL = false;     % CFL条件开关 (默认关闭，现在只用于初始检查)
        CFL_number = 0.1;       % CFL数 (默认0.1)
        cfl_output_interval = 100; % CFL信息输出间隔 (保留属性以确保向后兼容)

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
        
        % 内存和资源管理配置
        enable_memory_monitoring = true;     % 启用内存监控
        memory_warning_threshold = 0.8;      % 内存警告阈值 (80%)
        memory_limit_threshold = 0.9;        % 内存限制阈值 (90%)
        max_concurrent_simulations = 2;      % 最大并发模拟数
        enable_cpu_monitoring = true;        % 启用CPU监控
        cpu_warning_threshold = 0.85;        % CPU警告阈值 (85%)
        resource_check_interval = 100;       % 资源检查间隔 (步数)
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
            %   simulation = MPM_Simulation(config)  % 使用ConfigManager配置
            %
            % 输入参数:
            %   dtime - 时间步长 (可选)
            %   gravity - 重力加速度向量 [gx, gy] (可选)
            %   solver_type - 求解器类型 (可选)
            %   config - ConfigManager创建的配置结构体 (可选)
            %
            % 输出参数:
            %   simulation - MPM_Simulation对象

            % 使用ConfigManager处理配置
            if nargin == 1 && isstruct(varargin{1})
                % 使用配置结构体
                config = varargin{1};
                obj = obj.apply_config(config);
            else
                % 使用传统参数方式
                if nargin >= 1
                    obj.dtime = varargin{1};
                end
                if nargin >= 2
                    obj.gravity = varargin{2};
                end
                if nargin >= 3
                    obj.solver_type = varargin{3};
                end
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
            %   obj = obj.set_solver_parameters(config)  % 使用ConfigManager配置
            %
            % 输入参数:
            %   varargin - 参数名值对或配置结构体，支持的参数包括:
            %       'dtime' - 时间步长
            %       'gravity' - 重力加速度向量 [gx, gy]
            %       'solver_type' - 求解器类型
            %       'boundary_type' - 边界类型
            %       'constitutive_model' - 本构模型类型
            %       'shape_function_type' - 形函数类型
            %       'mapping_type' - 映射策略类型
            %       'enable_CFL' - CFL条件开关（现在只用于初始检查）
            %       'CFL_number' - CFL数
            %       config - ConfigManager创建的配置结构体
            %
            % 输出参数:
            %   obj - 更新后的MPM_Simulation对象

            % 使用ConfigManager简化参数处理
            if length(varargin) == 1 && isstruct(varargin{1})
                % 使用配置结构体
                config = varargin{1};
                obj = obj.apply_config(config);
            else
                % 使用传统参数名值对
                config = struct();
                for i = 1:2:length(varargin)
                    param_name = varargin{i};
                    param_value = varargin{i+1};
                    config.(param_name) = param_value;
                end
                obj = obj.apply_config(config);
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

            % 性能优化：直接计算网格尺寸，避免persistent变量
            % persistent变量在MEX文件中可能有问题
            h = min(Grid.grid_size);

            % 性能优化：计算最大质点速度（使用向量化操作）
            particle_velocities = Particle.particle_velocity;
            velocity_norms = sqrt(sum(particle_velocities.^2, 2));
            max_velocity = max(velocity_norms);

            % 实时计算材料波速（不使用缓存，确保使用当前材料参数）
            material = Particle.material_parameters;

            % 提取材料参数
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
            %       target_total_time - 目标总时间
            %       current_step - 当前步数
            %       is_initialized - 是否已初始化
            %       solver_type - 求解器类型
            %       boundary_type - 边界类型
            %       constitutive_model - 本构模型类型
            %       shape_function_type - 形函数类型
            %       mapping_type - 映射策略类型
            %       enable_CFL - CFL条件开关
            %       CFL_number - CFL数
            
            % 使用直接赋值简化状态设置，避免循环开销
            status.dtime = obj.dtime;
            status.total_time = obj.total_time;
            status.target_total_time = obj.target_total_time;
            status.current_step = obj.current_step;
            status.is_initialized = obj.is_initialized;
            status.solver_type = obj.solver_type;
            status.boundary_type = obj.boundary_type;
            status.constitutive_model = obj.constitutive_model;
            status.shape_function_type = obj.shape_function_type;
            status.mapping_type = obj.mapping_type;
            status.enable_CFL = obj.enable_CFL;
            status.CFL_number = obj.CFL_number;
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
            fprintf('目标总时间: %.4f s\n', obj.target_total_time);
            fprintf('当前步数: %d\n', obj.current_step);
            fprintf('求解器类型: %s\n', obj.solver_type);
            fprintf('映射策略类型: %s\n', obj.mapping_type);
            fprintf('边界类型: %s\n', obj.boundary_type);
            fprintf('本构模型: %s\n', obj.constitutive_model);
            fprintf('形函数类型: %s\n', obj.shape_function_type);
            fprintf('是否已初始化: %s\n', mat2str(obj.is_initialized));
            fprintf('重力: [%.1f, %.1f] m/s²\n', obj.gravity(1), obj.gravity(2));
            fprintf('CFL条件: %s\n', mat2str(obj.enable_CFL));
            fprintf('CFL数: %.2f\n', obj.CFL_number);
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
            [obj, solver_func, total_start_time, progress_check_interval] = ...
                obj.initialize_solver(config, Grid, Particle);

            % 执行主求解循环
            [obj, Grid, Particle, actual_total_steps] = obj.execute_main_loop(config, Grid, Particle, ...
                solver_func, total_start_time, progress_check_interval);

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
            % 使用直接赋值简化默认值设置，避免循环开销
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
            output_config.simulation_obj = obj;
            output_config.verbose = false; % 简化输出信息
            
            % 设置案例类型（从配置中获取或使用默认值）
            if isfield(config, 'case_type')
                output_config.case_type = config.case_type;
            else
                output_config.case_type = DirectoryManager.CASE_BEAM; % 默认案例类型
            end
            
            % 设置输出目录
            output_config.output_dir = DirectoryManager.get_case_output_dir(output_config.case_type);
            
            % 在创建输出管理器之前清理输出目录
            % 保留目录结构，只删除文件，避免重复创建目录
            DirectoryManager.clean_output_dir(output_config.case_type, 'keep_structure', true, 'recursive', true);
            
            % 根据配置创建输出管理器
            if config.enable_hdf5_output
                output_config.save_interval = config.hdf5_save_interval;
                hdf5_manager = obj.output_manager_factory.create('hdf5', output_config);
                obj.output_managers{end+1} = hdf5_manager;
            end
            
            if config.enable_vtk_output
                output_config.save_interval = config.vtk_save_interval;
                output_config.vtk_output_format = config.vtk_output_format;
                vtk_manager = obj.output_manager_factory.create('vtk', output_config);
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
                    % 在调用输出管理器之前，更新其模拟对象引用
                    % 确保输出管理器能够访问当前的模拟状态（特别是时间信息）
                    if ismethod(output_manager, 'set_simulation_obj')
                        output_manager.set_simulation_obj(obj);
                    end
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

        %% # 应用配置方法
        function obj = apply_config(obj, config)
            % apply_config - 应用配置结构体到对象属性
            %
            % 输入参数:
            %   config - 配置结构体
            %
            % 输出参数:
            %   obj - 更新后的MPM_Simulation对象
            
            % 使用ErrorHandler验证配置
            try
                [is_valid, issues] = ConfigManager.validate_config(config, 'simulation');
                if ~is_valid
                    warning('配置验证发现问题: %s', strjoin(issues, '; '));
                end
            catch ME
                warning('配置验证失败: %s', ME.message);
            end
            
            % 应用配置参数
            % 使用直接赋值简化配置应用，避免循环开销
            if isfield(config, 'dtime')
                obj.dtime = config.dtime;
            end
            if isfield(config, 'gravity')
                obj.gravity = config.gravity;
            end
            if isfield(config, 'solver_type')
                obj.solver_type = config.solver_type;
            end
            if isfield(config, 'target_total_time')
                obj.target_total_time = config.target_total_time;
            end
            if isfield(config, 'enable_CFL')
                obj.enable_CFL = config.enable_CFL;
            end
            if isfield(config, 'CFL_number')
                obj.CFL_number = config.CFL_number;
            end
            if isfield(config, 'boundary_type')
                obj.boundary_type = config.boundary_type;
            end
            if isfield(config, 'constitutive_model')
                obj.constitutive_model = config.constitutive_model;
            end
            if isfield(config, 'shape_function_type')
                obj.shape_function_type = config.shape_function_type;
            end
            if isfield(config, 'mapping_type')
                obj.mapping_type = config.mapping_type;
            end
            if isfield(config, 'enable_vtk_output')
                obj.enable_vtk_output = config.enable_vtk_output;
            end
            if isfield(config, 'vtk_save_interval')
                obj.vtk_save_interval = config.vtk_save_interval;
            end
            if isfield(config, 'enable_hdf5_output')
                obj.enable_hdf5_output = config.enable_hdf5_output;
            end
            if isfield(config, 'hdf5_save_interval')
                obj.hdf5_save_interval = config.hdf5_save_interval;
            end
            if isfield(config, 'enable_memory_monitoring')
                obj.enable_memory_monitoring = config.enable_memory_monitoring;
            end
            if isfield(config, 'memory_warning_threshold')
                obj.memory_warning_threshold = config.memory_warning_threshold;
            end
            if isfield(config, 'memory_limit_threshold')
                obj.memory_limit_threshold = config.memory_limit_threshold;
            end
            if isfield(config, 'enable_cpu_monitoring')
                obj.enable_cpu_monitoring = config.enable_cpu_monitoring;
            end
            if isfield(config, 'cpu_warning_threshold')
                obj.cpu_warning_threshold = config.cpu_warning_threshold;
            end
            if isfield(config, 'resource_check_interval')
                obj.resource_check_interval = config.resource_check_interval;
            end
        end
        
        %% # 检查系统资源方法
        function [memory_usage, cpu_usage, is_safe] = check_system_resources(obj)
            % check_system_resources - 检查系统资源使用情况
            %
            % 语法:
            %   [memory_usage, cpu_usage, is_safe] = obj.check_system_resources()
            %
            % 输出参数:
            %   memory_usage - 内存使用率 (0-1)
            %   cpu_usage - CPU使用率 (0-1)
            %   is_safe - 是否安全继续运行
            %
            % 说明:
            %   检查当前系统的内存和CPU使用情况，防止系统崩溃
            
            if ~obj.enable_memory_monitoring && ~obj.enable_cpu_monitoring
                memory_usage = 0;
                cpu_usage = 0;
                is_safe = true;
                return;
            end
            
            % 获取内存信息
            if obj.enable_memory_monitoring
                try
                    % MATLAB内存使用信息
                    mem_info = memory;
                    memory_usage = mem_info.MemUsedMATLAB / mem_info.MaxPossibleArrayBytes;
                catch
                    % 备用方法：使用系统命令
                    try
                        [~, mem_output] = system('wmic OS get FreePhysicalMemory,TotalVisibleMemorySize /Value');
                        mem_lines = strsplit(mem_output, '\n');
                        total_mem = 0;
                        free_mem = 0;
                        for i = 1:length(mem_lines)
                            if contains(mem_lines{i}, 'TotalVisibleMemorySize')
                                total_mem = str2double(extractAfter(mem_lines{i}, '='));
                            elseif contains(mem_lines{i}, 'FreePhysicalMemory')
                                free_mem = str2double(extractAfter(mem_lines{i}, '='));
                            end
                        end
                        if total_mem > 0
                            memory_usage = 1 - (free_mem / total_mem);
                        else
                            memory_usage = 0.5; % 默认值
                        end
                    catch
                        memory_usage = 0.5; % 默认值
                    end
                end
            else
                memory_usage = 0;
            end
            
            % 获取CPU信息
            if obj.enable_cpu_monitoring
                try
                    % 使用系统命令获取CPU使用率
                    [~, cpu_output] = system('wmic cpu get loadpercentage /Value');
                    cpu_lines = strsplit(cpu_output, '\n');
                    for i = 1:length(cpu_lines)
                        if contains(cpu_lines{i}, 'LoadPercentage')
                            cpu_usage = str2double(extractAfter(cpu_lines{i}, '=')) / 100;
                            break;
                        end
                    end
                catch
                    cpu_usage = 0.5; % 默认值
                end
            else
                cpu_usage = 0;
            end
            
            % 检查是否安全
            is_safe = true;
            
            if obj.enable_memory_monitoring && memory_usage > obj.memory_limit_threshold
                warning('内存使用率过高 (%.1f%%)，建议停止部分模拟', memory_usage * 100);
                is_safe = false;
            elseif obj.enable_memory_monitoring && memory_usage > obj.memory_warning_threshold
                warning('内存使用率较高 (%.1f%%)，请关注', memory_usage * 100);
            end
            
            if obj.enable_cpu_monitoring && cpu_usage > obj.cpu_warning_threshold
                warning('CPU使用率较高 (%.1f%%)，建议减少并发模拟数量', cpu_usage * 100);
            end
            
            % 记录到性能管理器
            if ~isempty(obj.performance_manager)
                obj.performance_manager = obj.performance_manager.update_performance_stats(...
                    'ResourceMonitor', 0, 'memory_usage', memory_usage, 'cpu_usage', cpu_usage);
            end
        end
        
        %% # 检查是否可以安全启动新模拟
        function can_start = can_start_new_simulation(obj)
            % can_start_new_simulation - 检查是否可以安全启动新模拟
            %
            % 语法:
            %   can_start = obj.can_start_new_simulation()
            %
            % 输出参数:
            %   can_start - 是否可以启动新模拟
            
            [memory_usage, cpu_usage, is_safe] = obj.check_system_resources();
            
            if ~is_safe
                can_start = false;
                fprintf('系统资源不足，无法启动新模拟:\n');
                fprintf('  内存使用率: %.1f%%\n', memory_usage * 100);
                fprintf('  CPU使用率: %.1f%%\n', cpu_usage * 100);
                return;
            end
            
            % 检查并发模拟数量限制
            % 这里需要实现一个全局的模拟计数器
            % 暂时返回true，后续可以完善
            can_start = true;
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
                % 使用target_total_time创建默认配置
                config = ConfigManager.create_simulation_config('target_total_time', obj.target_total_time);
            elseif length(varargin) == 1
                if isstruct(varargin{1})
                    % 使用配置结构体
                    config = varargin{1};
                else
                    % 使用总时间创建配置
                    config = ConfigManager.create_simulation_config('total_time', varargin{1});
                end
            else
                % 使用配置结构体
                config = varargin{1};
            end

            % 设置默认配置
            config = obj.set_default_config(config);
        end


        %% # 处理CFL条件
        function obj = handle_cfl_condition(obj, step, Grid, Particle)
            % handle_cfl_condition - 处理CFL条件检查和调整
            %
            % 输入参数:
            %   step - 当前步数
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %
            % 输出参数:
            %   obj - 更新后的MPM_Simulation对象

            % 只在第一步检查CFL条件，然后使用固定时间步长
            if step == 1
                [cfl_dtime, max_velocity, wave_speed] = obj.compute_CFL_condition(Grid, Particle);
                
                % 检查用户设置是否超过CFL限制
                if obj.dtime > cfl_dtime
                    fprintf('警告：时间步长 %.6e 超过CFL限制 %.6e，建议减小时间步长\n', obj.dtime, cfl_dtime);
                else
                    fprintf('CFL条件检查: 网格尺寸=%.6f, 最大速度=%.6f, 波速=%.6f, CFL限制=%.6e, 当前步长=%.6e\n', ...
                        min(Grid.grid_size), max_velocity, wave_speed, cfl_dtime, obj.dtime);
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
                % 使用固定时间步长计算进度
                actual_progress = min(100, obj.total_time / total_time * 100);
                % 计算当前累计CPU时间
                current_cpu_time = toc(total_start_time);
                fprintf('进度: %.1f%% (步数: %d, 时间: %.4f s, 时间步长: %.6e, CPU成本: %.4f s)\n', ...
                    actual_progress, step, obj.total_time, obj.dtime, current_cpu_time);
                last_progress_output = step;
            end
        end


        %% # 初始化求解器
        function [obj, solver_func, total_start_time, progress_check_interval] = initialize_solver(obj, config, Grid, Particle)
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

            % 提取配置参数
            total_time = config.total_time;
            enable_realtime_animation = config.enable_realtime_animation;
            h_fig = config.h_fig;
            h_ax = config.h_ax;
            particle_region = config.particle_region;

            fprintf('开始MPM模拟...\n');
            fprintf('总时间: %.4f s, 时间步长: %.2e s, 求解器: %s, 形函数: %s\n', ...
                total_time, obj.dtime, obj.solver_type, obj.shape_function_type);

            % 使用求解器工厂创建求解器
            solver_func = Solver_Factory.create(obj.solver_type);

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
                
                obj.visualizer = VisualizerFactory.create('realtime', visualizer_config);
            else
                obj.visualizer = [];
            end

            % 主循环
            total_start_time = tic;

            % 性能优化：预计算进度输出间隔
            % 进度检查间隔将在主循环中基于目标总步数计算
            progress_check_interval = 0; % 将在主循环中重新计算
        end

        %% # 执行主求解循环
        function [obj, Grid, Particle, actual_total_steps] = execute_main_loop(obj, config, Grid, Particle, ...
                solver_func, total_start_time, progress_check_interval)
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
            %
            % 输出参数:
            %   obj - 更新后的MPM_Simulation对象
            %   Grid - 更新后的Grid_2D对象
            %   Particle - 更新后的Particle_2D对象
            %   actual_total_steps - 实际总步数

            % 提取配置参数 - 只提取实际使用的参数
            total_time = config.total_time;
            progress_interval = config.progress_interval;
            plot_interval = config.plot_interval;
            enable_realtime_animation = config.enable_realtime_animation;

            % 基于步数控制的主循环（固定时间步长模式）
            step = 0;
            actual_total_steps = 0;
            last_progress_output = 0;
            
            % 计算目标总步数
            target_total_steps = ceil(total_time / obj.dtime);
            
            % 重新计算进度检查间隔（基于目标总步数）
            progress_check_interval = max(1, round(target_total_steps/100)); % 每1%进度检查一次

            while step < target_total_steps
                step = step + 1;
                actual_total_steps = step;

                % 只在第一步检查CFL条件
                if step == 1
                    obj = obj.handle_cfl_condition(step, Grid, Particle);
                end

                % 定期检查系统资源（使用全局参数控制间隔）
                if obj.resource_check_interval > 0 && rem(step, obj.resource_check_interval) == 0
                    [memory_usage, cpu_usage, is_safe] = obj.check_system_resources();
                    if ~is_safe
                        warning('系统资源不足，提前终止模拟 (内存使用率: %.1f%%, CPU使用率: %.1f%%)', ...
                            memory_usage * 100, cpu_usage * 100);
                        break;
                    end
                end

                % 使用求解器执行单步计算
                [Grid, Particle, obj] = solver_func(Grid, Particle, obj, obj.mapping_type);

                % 更新求解器状态
                obj.current_step = step;
                obj.total_time = obj.total_time + obj.dtime;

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

            % 使用固定时间步长计算实际总时间
            actual_total_time = actual_total_steps * obj.dtime;
            obj.total_time = actual_total_time;

            fprintf('模拟完成！实际步数: %d, 最终时间: %.4f s\n', actual_total_steps, obj.total_time);

            % 保存最终状态 - 使用新的输出管理器
            if actual_total_steps > 0
                obj = obj.handle_outputs(actual_total_steps, Grid, Particle);
            end

            % 显示性能报告
            obj.performance_manager.display_performance_report();

            % 生成详细性能报告文件
            if isfield(config, 'case_type') && ~isempty(config.case_type)
                output_dir = DirectoryManager.get_case_output_dir(config.case_type);
                report_filename = fullfile(output_dir, 'performance_report.txt');
                obj.performance_manager.generate_performance_report(report_filename);

                % PVD文件已在模拟过程中实时更新，不再需要最终创建
            else
                % 如果没有指定案例类型，使用默认输出目录
                default_output_dir = DirectoryManager.get_case_output_dir(DirectoryManager.CASE_BEAM);
                report_filename = fullfile(default_output_dir, 'performance_report.txt');
                obj.performance_manager.generate_performance_report(report_filename);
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

            % 优化条件判断：只有当启用动画且存在可视化管理器时才更新
            if enable_realtime_animation && ~isempty(obj.visualizer) && step > 0 && rem(step, plot_interval) == 0
                title_text = ['Time = ', num2str(obj.total_time, '%.4f'), ' s, Step = ', num2str(step)];
                
                obj.visualizer = obj.visualizer.update_animation(Grid, Particle, title_text);
                
                % 添加短暂暂停确保图形显示稳定
                pause(0.01);
            end
        end
    end

end
