classdef ShapeFunction_2D
    %% # 二维形函数工厂类 - 管理所有形函数类型
    % 采用工厂模式设计，便于添加新的形函数类型
    
    properties (Constant)
        % 支持的形函数类型
        BSPLINE_QUADRATIC = 'bspline_quadratic';
        BSPLINE_LINEAR = 'bspline_linear';
        % 可以在这里添加更多形函数类型
    end
    
    methods (Static)
        %% # 形函数计算方法 - 工厂方法
        function [weight_table, weight_gradient_table, base_all, Xp_all] = compute_shape_functions(Grid, Particle, shape_type)
            % 计算形函数权重表和梯度表
            % 输入:
            %   Grid - 网格对象
            %   Particle - 质点对象
            %   shape_type - 形函数类型 (默认: 'bspline_quadratic')
            % 输出:
            %   weight_table - 权重表 [particles_num, support_nodes]
            %   weight_gradient_table - 权重梯度表 [particles_num, support_nodes, 2]
            %   base_all - 基坐标
            %   Xp_all - 归一化坐标
            
            if nargin < 3
                shape_type = ShapeFunction_2D.BSPLINE_QUADRATIC;
            end
            
            tic;

            particles_num = Particle.particles_num;

            % 计算所有质点的基坐标
            Xp_all = (Particle.particles_coord - [Grid.grid_limits(1), Grid.grid_limits(3)]) ./ Grid.grid_size;
            base_all = floor(Xp_all - 0.5);
            fx_all = Xp_all - base_all;

            % 根据形函数类型选择具体的形函数类
            switch shape_type
                case ShapeFunction_2D.BSPLINE_QUADRATIC
                    [weight_table, weight_gradient_table] = ShapeFunction_BsplineQuadratic.compute(...
                        particles_num, fx_all, Grid.grid_size);
                case ShapeFunction_2D.BSPLINE_LINEAR
                    [weight_table, weight_gradient_table] = ShapeFunction_BsplineLinear.compute(...
                        particles_num, fx_all, Grid.grid_size);
                otherwise
                    error('不支持的形函数类型: %s', shape_type);
            end

            % 形函数计算完成，不输出冗余信息
        end
        
        %% # 获取支持的形函数类型列表
        function types = get_supported_types()
            types = {
                ShapeFunction_2D.BSPLINE_QUADRATIC, ...
                ShapeFunction_2D.BSPLINE_LINEAR
            };
        end
        
        %% # 获取形函数详细信息
        function info = get_shape_function_info(shape_type)
            % 获取指定形函数的详细信息
            switch shape_type
                case ShapeFunction_2D.BSPLINE_QUADRATIC
                    info = ShapeFunction_BsplineQuadratic.get_info();
                case ShapeFunction_2D.BSPLINE_LINEAR
                    info = ShapeFunction_BsplineLinear.get_info();
                otherwise
                    error('不支持的形函数类型: %s', shape_type);
            end
        end
        
        %% # 显示所有支持的形函数信息
        function display_all_shape_functions()
            fprintf('\n=== 支持的形函数类型 ===\n');
            types = ShapeFunction_2D.get_supported_types();
            for i = 1:length(types)
                info = ShapeFunction_2D.get_shape_function_info(types{i});
                fprintf('%d. %s\n', i, info.type_name);
                fprintf('   描述: %s\n', info.description);
                fprintf('   支持节点数: %d\n', info.support_nodes);
                fprintf('   阶数: %s\n', info.order);
                fprintf('   连续性: %s\n\n', info.continuity);
            end
        end
        
        %% # 验证形函数类型
        function is_valid = validate_shape_type(shape_type)
            % 验证形函数类型是否有效
            types = ShapeFunction_2D.get_supported_types();
            is_valid = any(strcmp(shape_type, types));
        end
        
        %% # 获取形函数支持节点数
        function support_nodes = get_support_nodes(shape_type)
            % 获取指定形函数类型的支持节点数
            info = ShapeFunction_2D.get_shape_function_info(shape_type);
            support_nodes = info.support_nodes;
        end
    end
end