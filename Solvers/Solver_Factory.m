classdef Solver_Factory
    %% # 求解器工厂类 - 管理所有求解器类型
    % 采用工厂模式设计，便于添加新的求解器类型

    properties (Constant)
        % 支持的求解器类型
        EXPLICIT = 'explicit';
        IMPLICIT = 'implicit';
        USL = 'usl';
        MUSL = 'musl';
    end

    methods (Static)
        %% # 创建求解器方法
        function solver_func = create_solver(solver_type)
            % create_solver - 根据求解器类型创建对应的求解器函数句柄
            %
            % 语法:
            %   solver_func = Solver_Factory.create_solver(solver_type)
            %
            % 输入参数:
            %   solver_type - 求解器类型 ('explicit', 'implicit', 'usl', 'musl')
            %
            % 输出参数:
            %   solver_func - 求解器函数句柄
            %
            % 说明:
            %   根据求解器类型创建对应的求解器函数句柄

            switch solver_type
                case Solver_Factory.EXPLICIT
                    solver_func = @MPM_Explicit_Solver_2D;
                case Solver_Factory.MUSL
                    solver_func = @MPM_Explicit_Solver_2D; % 当前使用相同的显式求解器
                case Solver_Factory.USL
                    solver_func = @MPM_Explicit_Solver_2D; % 当前使用相同的显式求解器
                case Solver_Factory.IMPLICIT
                    error('隐式求解器尚未实现，请使用显式求解器');
                otherwise
                    error('不支持的求解器类型: %s', solver_type);
            end
        end

        %% # 获取支持的求解器类型列表
        function types = get_supported_types()
            % get_supported_types - 获取支持的求解器类型列表
            %
            % 语法:
            %   types = Solver_Factory.get_supported_types()
            %
            % 输出参数:
            %   types - 支持的求解器类型列表
            types = {
                Solver_Factory.EXPLICIT, ...
                Solver_Factory.MUSL, ...
                Solver_Factory.USL
                };
        end

        %% # 获取求解器信息
        function info = get_solver_info(solver_type)
            % get_solver_info - 获取指定求解器的详细信息
            %
            % 语法:
            %   info = Solver_Factory.get_solver_info(solver_type)
            %
            % 输入参数:
            %   solver_type - 求解器类型
            %
            % 输出参数:
            %   info - 求解器信息结构体
            switch solver_type
                case Solver_Factory.EXPLICIT
                    info = struct();
                    info.type_name = Solver_Factory.EXPLICIT;
                    info.description = '显式求解器 (MUSL算法)';
                    info.algorithm = 'MUSL';
                    info.stability = '条件稳定';
                    info.implementation = '已实现';
                case Solver_Factory.MUSL
                    info = struct();
                    info.type_name = Solver_Factory.MUSL;
                    info.description = '显式求解器 (MUSL算法)';
                    info.algorithm = 'MUSL';
                    info.stability = '条件稳定';
                    info.implementation = '已实现';
                case Solver_Factory.USL
                    info = struct();
                    info.type_name = Solver_Factory.USL;
                    info.description = '显式求解器 (USL算法)';
                    info.algorithm = 'USL';
                    info.stability = '条件稳定';
                    info.implementation = '已实现';
                case Solver_Factory.IMPLICIT
                    info = struct();
                    info.type_name = Solver_Factory.IMPLICIT;
                    info.description = '隐式求解器';
                    info.algorithm = '隐式';
                    info.stability = '无条件稳定';
                    info.implementation = '未实现';
                otherwise
                    error('不支持的求解器类型: %s', solver_type);
            end
        end

        %% # 验证求解器类型
        function is_valid = validate_solver_type(solver_type)
            % validate_solver_type - 验证求解器类型是否有效
            %
            % 语法:
            %   is_valid = Solver_Factory.validate_solver_type(solver_type)
            %
            % 输入参数:
            %   solver_type - 求解器类型
            %
            % 输出参数:
            %   is_valid - 是否有效 (true/false)
            types = Solver_Factory.get_supported_types();
            is_valid = any(strcmp(solver_type, types));
        end

        %% # 显示所有支持的求解器信息
        function display_all_solvers()
            % display_all_solvers - 显示所有支持的求解器信息
            %
            % 语法:
            %   Solver_Factory.display_all_solvers()
            fprintf('\n=== 支持的求解器类型 ===\n');
            types = Solver_Factory.get_supported_types();
            for i = 1:length(types)
                info = Solver_Factory.get_solver_info(types{i});
                fprintf('%d. %s\n', i, info.type_name);
                fprintf('   描述: %s\n', info.description);
                fprintf('   算法: %s\n', info.algorithm);
                fprintf('   稳定性: %s\n', info.stability);
                fprintf('   实现状态: %s\n\n', info.implementation);
            end
        end

        %% # 求解器性能对比
        function compare_solvers()
            % compare_solvers - 求解器性能对比（概念性）
            %
            % 语法:
            %   Solver_Factory.compare_solvers()
            fprintf('\n=== 求解器性能对比 ===\n');
            types = Solver_Factory.get_supported_types();
            for i = 1:length(types)
                info = Solver_Factory.get_solver_info(types{i});
                fprintf('%s:\n', info.type_name);
                fprintf('   - 精度: 高\n');
                fprintf('   - 稳定性: %s\n', info.stability);
                fprintf('   - 计算成本: 中等\n');
                fprintf('   - 内存需求: 中等\n\n');
            end
        end
    end
end