% 输出管理器抽象基类
% 定义所有输出管理器的统一接口
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================

classdef OutputManagerBase < handle
    %% # 输出管理器抽象基类 - 定义统一接口
    
    properties
        output_dir           % 输出目录
        save_interval        % 保存间隔
        directory_manager    % 目录管理器引用
        case_type            % 案例类型
        output_quantities    % 输出物理量配置
    end
    
    methods
        %% # 构造函数
        function obj = OutputManagerBase(config)
            % OutputManagerBase - 构造函数
            %
            % 语法:
            %   obj = OutputManagerBase(config)
            %
            % 输入参数:
            %   config - 配置结构体，包含输出配置
            
            if nargin > 0
                obj.output_dir = config.output_dir;
                obj.save_interval = config.save_interval;
                obj.case_type = config.case_type;
                
                % 设置输出物理量配置
                if isfield(config, 'output_quantities')
                    obj.output_quantities = config.output_quantities;
                else
                    % 默认输出所有物理量
                    obj.output_quantities = struct();
                    obj.output_quantities.velocity = true;
                    obj.output_quantities.stress_xx = true;
                    obj.output_quantities.stress_yy = true;
                    obj.output_quantities.stress_xy = true;
                    obj.output_quantities.pressure = true;
                    obj.output_quantities.density = true;
                    obj.output_quantities.equivalent_plastic_strain = true;
                    obj.output_quantities.shear_stress = true;
                    obj.output_quantities.vertical_stress = true;
                end
                
                % 初始化目录管理器
                obj.directory_manager = DirectoryManager();
            end
        end
        
        %% # 检查是否应该保存
        function should_save = should_save_data(obj, step)
            % should_save_data - 检查是否应该保存数据
            %
            % 输入参数:
            %   step - 当前步数
            %
            % 输出参数:
            %   should_save - 是否应该保存
            
            should_save = (rem(step, obj.save_interval) == 0);
        end
        
        %% # 获取输出文件路径
        function file_path = get_output_file(obj, filename, varargin)
            % get_output_file - 获取输出文件路径
            %
            % 输入参数:
            %   filename - 文件名
            %   varargin - 可选参数
            %
            % 输出参数:
            %   file_path - 完整文件路径
            
            file_path = obj.directory_manager.get_output_file(obj.case_type, filename, varargin{:});
        end
    end
    
end