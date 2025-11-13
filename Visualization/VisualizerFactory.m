% 可视化工厂类
% 负责创建不同类型的可视化管理器
% 实现可视化模块的工厂模式
% 继承自 FactoryBase 基类
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月
% ================================================================
classdef VisualizerFactory < FactoryBase
    %% # 可视化工厂类 - 负责创建可视化管理器
    
    methods (Static)
        %% # 创建可视化管理器 (统一接口)
        function visualizer = create(visualizer_type, varargin)
            % create - 创建可视化管理器 (统一接口)
            %
            % 语法:
            %   visualizer = VisualizerFactory.create(visualizer_type)
            %   visualizer = VisualizerFactory.create(visualizer_type, config)
            %
            % 输入参数:
            %   visualizer_type - 可视化类型，支持:
            %       'realtime' - 实时动画管理器 (用于模拟过程中的实时显示)
            %       'static'   - 静态可视化管理器 (用于初始/最终状态显示)
            %       'analysis' - 分析可视化管理器 (用于数据分析可视化)
            %       'animation'- 动画生成管理器 (用于生成GIF动画)
            %   config - 配置结构体 (可选)
            %
            % 输出参数:
            %   visualizer - 可视化管理器对象
            
            if nargin < 2
                config = struct();
            else
                config = varargin{1};
            end
            
            switch lower(visualizer_type)
                case 'realtime'
                    visualizer = RealtimeAnimationManager();
                case 'static'
                    visualizer = StaticVisualizer();
                case 'analysis'
                    visualizer = AnalysisVisualizer();
                case 'animation'
                    visualizer = AnimationGenerator();
                otherwise
                    FactoryError.throw_unsupported_type_error(visualizer_type, 'VisualizerFactory');
            end
            
            % 如果配置不为空，初始化可视化管理器
            if ~isempty(config)
                % 根据可视化类型调用不同的初始化方法
                switch lower(visualizer_type)
                    case 'realtime'
                        if isfield(config, 'Grid') && isfield(config, 'Particle') && isfield(config, 'particle_region')
                            if isfield(config, 'h_fig') && isfield(config, 'h_ax') && ~isempty(config.h_fig) && ~isempty(config.h_ax)
                                visualizer = visualizer.initialize_animation(config.Grid, config.Particle, config.particle_region, config.h_fig, config.h_ax);
                            else
                                visualizer = visualizer.initialize_animation(config.Grid, config.Particle, config.particle_region);
                            end
                        end
                    case 'static'
                        % StaticVisualizer 不需要特殊初始化
                    case 'analysis'
                        % AnalysisVisualizer 不需要特殊初始化
                    case 'animation'
                        % AnimationGenerator 不需要特殊初始化
                end
            end
        end
        
        %% # 获取支持的可视化类型 (统一接口)
        function types = get_supported_types()
            % get_supported_types - 获取支持的可视化类型 (统一接口)
            %
            % 语法:
            %   types = VisualizerFactory.get_supported_types()
            %
            % 输出参数:
            %   types - 支持的可视化类型列表
            
            types = {'realtime', 'static', 'analysis', 'animation'};
        end
        
        %% # 检查可视化类型是否支持 (统一接口)
        function is_supported = is_type_supported(visualizer_type)
            % is_type_supported - 检查可视化类型是否支持 (统一接口)
            %
            % 语法:
            %   is_supported = VisualizerFactory.is_type_supported(visualizer_type)
            %
            % 输入参数:
            %   visualizer_type - 可视化类型
            %
            % 输出参数:
            %   is_supported - 是否支持
            
            supported_types = VisualizerFactory.get_supported_types();
            is_supported = ismember(lower(visualizer_type), supported_types);
        end
        
        %% # 获取类型信息 (统一接口)
        function type_info = get_type_info(visualizer_type)
            % get_type_info - 获取可视化类型的详细信息
            %
            % 语法:
            %   type_info = VisualizerFactory.get_type_info(visualizer_type)
            %
            % 输入参数:
            %   visualizer_type - 可视化类型
            %
            % 输出参数:
            %   type_info - 类型信息结构体
            %
            % 字段:
            %   description - 类型描述
            %   class_name  - 对应的类名
            %   status      - 实现状态
            
            if ~VisualizerFactory.is_type_supported(visualizer_type)
                FactoryError.throw_unsupported_type_error(visualizer_type, 'VisualizerFactory');
            end
            
            switch lower(visualizer_type)
                case 'realtime'
                    type_info = struct(...
                        'description', '实时动画管理器 (用于模拟过程中的实时显示)', ...
                        'class_name', 'RealtimeAnimationManager', ...
                        'status', '已实现');
                case 'static'
                    type_info = struct(...
                        'description', '静态可视化管理器 (用于初始/最终状态显示)', ...
                        'class_name', 'StaticVisualizer', ...
                        'status', '已实现');
                case 'analysis'
                    type_info = struct(...
                        'description', '分析可视化管理器 (用于数据分析可视化)', ...
                        'class_name', 'AnalysisVisualizer', ...
                        'status', '已实现');
                case 'animation'
                    type_info = struct(...
                        'description', '动画生成管理器 (用于生成GIF动画)', ...
                        'class_name', 'AnimationGenerator', ...
                        'status', '已实现');
            end
        end
        
    end
end