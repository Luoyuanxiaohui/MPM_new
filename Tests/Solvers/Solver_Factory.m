% 求解器工厂类
% 实现MPM方法中求解器的工厂模式管理
% 采用工厂模式设计，便于添加新的求解器类型
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月12日
% ================================================================

classdef Solver_Factory < FactoryBase
    %% # 求解器工厂类 - 管理所有求解器类型
    % 采用工厂模式设计，便于添加新的求解器类型

    properties (Constant)
        % 支持的求解器类型
        EXPLICIT = 'explicit';
        IMPLICIT = 'implicit';
    end

    methods (Static)
        %% # 创建求解器方法 (统一接口)
        function solver_func = create(solver_type, config)
            % create - 根据求解器类型创建对应的求解器函数句柄
            %
            % 语法:
            %   solver_func = Solver_Factory.create(solver_type)
            %   solver_func = Solver_Factory.create(solver_type, config)
            %
            % 输入参数:
            %   solver_type - 求解器类型 ('explicit', 'implicit')
            %   config - 配置结构体 (可选)
            %
            % 输出参数:
            %   solver_func - 求解器函数句柄
            %
            % 说明:
            %   根据求解器类型创建对应的求解器函数句柄

            % 验证类型是否支持
            if ~Solver_Factory.is_type_supported(solver_type)
                FactoryError.unsupported_type(solver_type);
            end

            switch solver_type
                case Solver_Factory.EXPLICIT
                    solver_func = @MPM_Explicit_Solver_2D;
                case Solver_Factory.IMPLICIT
                    error('隐式求解器尚未实现，请使用显式求解器');
                otherwise
                    FactoryError.unsupported_type(solver_type);
            end
        end

        %% # 获取支持的求解器类型列表 (统一接口)
        function types = get_supported_types()
            % get_supported_types - 获取支持的求解器类型列表
            %
            % 语法:
            %   types = Solver_Factory.get_supported_types()
            %
            % 输出参数:
            %   types - 支持的求解器类型列表
            types = {
                Solver_Factory.EXPLICIT
                };
        end

        %% # 获取求解器信息 (统一接口)
        function info = get_type_info(solver_type)
            % get_type_info - 获取指定求解器的详细信息
            %
            % 语法:
            %   info = Solver_Factory.get_type_info(solver_type)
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
                    info.description = '显式求解器';
                    info.algorithm = 'MUSL';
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
                    FactoryError.unsupported_type(solver_type);
            end
        end

        %% # 验证求解器类型 (统一接口)
        function is_valid = is_type_supported(solver_type)
            % is_type_supported - 验证求解器类型是否支持
            %
            % 语法:
            %   is_valid = Solver_Factory.is_type_supported(solver_type)
            %
            % 输入参数:
            %   solver_type - 求解器类型
            %
            % 输出参数:
            %   is_valid - 是否支持 (true/false)
            types = Solver_Factory.get_supported_types();
            is_valid = any(strcmp(solver_type, types));
        end

        %% # 显示所有支持的求解器信息 (统一接口)
        function display_all_types()
            % display_all_types - 显示所有支持的求解器信息
            %
            % 语法:
            %   Solver_Factory.display_all_types()
            FactoryBase.display_all_types('求解器工厂', Solver_Factory.get_supported_types());
        end
        
    end
end