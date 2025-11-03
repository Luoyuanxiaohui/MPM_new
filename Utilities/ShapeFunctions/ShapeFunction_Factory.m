% 形状函数工厂类 - 管理所有形状函数类型
% 采用工厂模式设计，便于添加新的形状函数类型
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月3日
% ================================================================

classdef ShapeFunction_Factory
    %% # 形状函数工厂类 - 管理所有形状函数类型
    % 采用工厂模式设计，便于添加新的形状函数类型

    properties (Constant)
        % 支持的形状函数类型
        STANDARD = 'standard';              % 4节点线性形函数
        BSPLINE_LINEAR = 'bspline_linear';  % 4节点B样条形函数
        BSPLINE_QUADRATIC = 'bspline_quadratic'; % 9节点二次B样条形函数
        GIMP = 'gimp';                      % 9节点GIMP形函数
    end

    methods (Static)
        %% # 创建形状函数方法
        function shape_func = create(shape_type)
            % create - 根据形状函数类型创建对应的形状函数对象实例
            %
            % 语法:
            %   shape_func = ShapeFunction_Factory.create(shape_type)
            %
            % 输入参数:
            %   shape_type - 形状函数类型 ('standard', 'bspline_linear', 'bspline_quadratic', 'gimp')
            %
            % 输出参数:
            %   shape_func - 形状函数对象实例
            %
            % 说明:
            %   根据形状函数类型创建对应的形状函数对象实例

            switch shape_type
                case ShapeFunction_Factory.STANDARD
                    shape_func = Standard_ShapeFunction();
                case ShapeFunction_Factory.BSPLINE_LINEAR
                    shape_func = BsplineLinear_ShapeFunction();
                case ShapeFunction_Factory.BSPLINE_QUADRATIC
                    shape_func = BsplineQuadratic_ShapeFunction();
                case ShapeFunction_Factory.GIMP
                    shape_func = GIMP_ShapeFunction();
                otherwise
                    error('不支持的形状函数类型: %s', shape_type);
            end
        end

        %% # 获取支持的形状函数类型列表
        function types = get_supported_types()
            % get_supported_types - 获取支持的形状函数类型列表
            %
            % 语法:
            %   types = ShapeFunction_Factory.get_supported_types()
            %
            % 输出参数:
            %   types - 支持的形状函数类型列表
            types = {
                ShapeFunction_Factory.STANDARD, ...
                ShapeFunction_Factory.BSPLINE_LINEAR, ...
                ShapeFunction_Factory.BSPLINE_QUADRATIC, ...
                ShapeFunction_Factory.GIMP
                };
        end

        %% # 获取形状函数信息
        function info = get_shape_info(shape_type)
            % get_shape_info - 获取指定形状函数的详细信息
            %
            % 语法:
            %   info = ShapeFunction_Factory.get_shape_info(shape_type)
            %
            % 输入参数:
            %   shape_type - 形状函数类型
            %
            % 输出参数:
            %   info - 形状函数信息结构体
            switch shape_type
                case ShapeFunction_Factory.STANDARD
                    info = struct();
                    info.type_name = ShapeFunction_Factory.STANDARD;
                    info.description = '标准线性形函数 (4节点支持)';
                    info.support_nodes = 4;
                    info.order = 'linear';
                    info.continuity = 'C0';
                    info.implementation = '已实现';
                case ShapeFunction_Factory.BSPLINE_LINEAR
                    info = struct();
                    info.type_name = ShapeFunction_Factory.BSPLINE_LINEAR;
                    info.description = '线性B样条形函数 (4节点支持)';
                    info.support_nodes = 4;
                    info.order = 'linear';
                    info.continuity = 'C0';
                    info.implementation = '已实现';
                case ShapeFunction_Factory.BSPLINE_QUADRATIC
                    info = struct();
                    info.type_name = ShapeFunction_Factory.BSPLINE_QUADRATIC;
                    info.description = '二次B样条形函数 (9节点支持)';
                    info.support_nodes = 9;
                    info.order = 'quadratic';
                    info.continuity = 'C1';
                    info.implementation = '已实现';
                case ShapeFunction_Factory.GIMP
                    info = struct();
                    info.type_name = ShapeFunction_Factory.GIMP;
                    info.description = 'GIMP形函数 (9节点支持)';
                    info.support_nodes = 9;
                    info.order = 'piecewise_linear';
                    info.continuity = 'C1';
                    info.implementation = '已实现';
                otherwise
                    error('不支持的形状函数类型: %s', shape_type);
            end
        end

        %% # 验证形状函数类型
        function is_valid = validate_shape_type(shape_type)
            % validate_shape_type - 验证形状函数类型是否有效
            %
            % 语法:
            %   is_valid = ShapeFunction_Factory.validate_shape_type(shape_type)
            %
            % 输入参数:
            %   shape_type - 形状函数类型
            %
            % 输出参数:
            %   is_valid - 是否有效 (true/false)
            types = ShapeFunction_Factory.get_supported_types();
            is_valid = any(strcmp(shape_type, types));
        end

        %% # 显示所有支持的形状函数信息
        function display_all_shapes()
            % display_all_shapes - 显示所有支持的形状函数信息
            %
            % 语法:
            %   ShapeFunction_Factory.display_all_shapes()
            fprintf('\n=== 支持的形状函数类型 ===\n');
            types = ShapeFunction_Factory.get_supported_types();
            for i = 1:length(types)
                info = ShapeFunction_Factory.get_shape_info(types{i});
                fprintf('%d. %s\n', i, info.type_name);
                fprintf('   描述: %s\n', info.description);
                fprintf('   支持节点数: %d\n', info.support_nodes);
                fprintf('   阶数: %s\n', info.order);
                fprintf('   连续性: %s\n', info.continuity);
                fprintf('   实现状态: %s\n\n', info.implementation);
            end
        end
    end
end