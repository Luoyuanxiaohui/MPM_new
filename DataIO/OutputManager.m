% 输出协调器类
% 协调不同输出管理器的数据保存和导出
% 负责HDF5、VTK等输出格式的统一管理
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================

classdef OutputManager
    %% # 输出协调器类 - 协调不同输出管理器的数据保存和导出
    
    methods (Static)
        %% # 保存HDF5数据（输出协调方法）
        function save_hdf5_data(step, enable_hdf5_output, hdf5_save_interval, output_dir, simulation_obj, Grid, Particle)
            % save_hdf5_data - 保存HDF5数据（输出协调方法）
            %
            % 输入参数:
            %   step - 当前步数
            %   enable_hdf5_output - 是否启用HDF5输出
            %   hdf5_save_interval - HDF5保存间隔
            %   output_dir - 输出目录
            %   simulation_obj - MPM_Simulation对象
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %
            % 说明:
            %   从MPM_Simulation委托的HDF5数据保存方法
            %   使用HDF5OutputManager处理数据保存

            % HDF5数据保存（如果启用）- 减少I/O频率
            if enable_hdf5_output && rem(step, hdf5_save_interval) == 0
                % 创建HDF5输出管理器来保存数据
                hdf5_config = struct();
                hdf5_config.output_dir = output_dir;
                hdf5_config.save_interval = hdf5_save_interval;
                hdf5_manager = HDF5OutputManager(hdf5_config);
                hdf5_manager.save_data(step, Grid, Particle);
            end
        end


        %% # 创建输出配置（工厂方法）
        function output_config = create_output_config(case_type, varargin)
            % create_output_config - 创建输出配置（工厂方法）
            %
            % 输入参数:
            %   case_type - 案例类型
            %   varargin - 可选参数
            %
            % 输出参数:
            %   output_config - 输出配置结构体
            %
            % 说明:
            %   根据案例类型创建标准化的输出配置
            %   支持自定义输出参数

            % 解析可选参数
            p = inputParser;
            addParameter(p, 'enable_hdf5', true, @islogical);
            addParameter(p, 'enable_vtk', false, @islogical);
            addParameter(p, 'vtk_format', 'xml', @ischar);
            addParameter(p, 'hdf5_interval', 1000, @isnumeric);
            addParameter(p, 'vtk_interval', 1000, @isnumeric);
            addParameter(p, 'timestamp', false, @islogical);
            parse(p, varargin{:});

            % 创建基础配置
            output_config = struct();
            output_config.case_type = case_type;
            output_config.output_dir = DirectoryManager.get_case_output_dir(case_type, ...
                'timestamp', p.Results.timestamp);
            output_config.enable_hdf5_output = p.Results.enable_hdf5;
            output_config.enable_vtk_output = p.Results.enable_vtk;
            output_config.vtk_output_format = p.Results.vtk_format;
            output_config.hdf5_save_interval = p.Results.hdf5_interval;
            output_config.vtk_save_interval = p.Results.vtk_interval;
        end

        %% # 批量输出管理
        function batch_output_management(simulation_obj, Grid, Particle, output_config)
            % batch_output_management - 批量输出管理
            %
            % 输入参数:
            %   simulation_obj - MPM_Simulation对象
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %   output_config - 输出配置结构体
            %
            % 说明:
            %   统一的批量输出管理方法
            %   协调HDF5和VTK输出

            step = simulation_obj.current_step;
            
            % HDF5输出
            if output_config.enable_hdf5_output
                OutputManager.save_hdf5_data(step, ...
                    output_config.enable_hdf5_output, ...
                    output_config.hdf5_save_interval, ...
                    output_config.output_dir, ...
                    simulation_obj, Grid, Particle);
            end
            
            % VTK输出
            if output_config.enable_vtk_output
                % 创建VTK输出管理器来导出数据
                vtk_config = struct();
                vtk_config.output_dir = output_config.output_dir;
                vtk_config.save_interval = output_config.vtk_save_interval;
                vtk_config.vtk_output_format = output_config.vtk_output_format;
                vtk_config.simulation_obj = simulation_obj;
                vtk_manager = VTKOutputManager(vtk_config);
                vtk_manager.save_data(step, Grid, Particle);
            end
        end
    end
end