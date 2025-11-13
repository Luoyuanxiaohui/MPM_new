% VTK输出管理器类
% 专门处理VTK格式的可视化数据输出
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================

classdef VTKOutputManager < OutputManagerBase
    %% # VTK输出管理器类 - 专门处理VTK可视化输出

    properties
        vtk_output_format    % VTK输出格式: 'xml' 或 'legacy'
        simulation_obj       % 模拟对象引用（用于时间信息）
        time_steps           % 内存中的时间步记录 [file_index, time, filename]
    end

    methods
        %% # 构造函数
        function obj = VTKOutputManager(config)
            % VTKOutputManager - 构造函数
            %
            % 语法:
            %   obj = VTKOutputManager(config)
            %
            % 输入参数:
            %   config - 配置结构体

            % 调用父类构造函数
            obj = obj@OutputManagerBase(config);

            % 设置VTK输出格式
            if isfield(config, 'vtk_output_format')
                obj.vtk_output_format = config.vtk_output_format;
            else
                obj.vtk_output_format = 'xml'; % 默认使用XML格式
            end

            % 设置模拟对象引用
            if isfield(config, 'simulation_obj')
                obj.simulation_obj = config.simulation_obj;
            end

            % 初始化时间步记录
            obj.time_steps = [];

            % 简化输出信息
            if isfield(config, 'verbose') && config.verbose
                fprintf('创建 VTK 输出管理器: 案例类型=%s, 格式=%s, 保存间隔=%d\n', ...
                    obj.case_type, obj.vtk_output_format, obj.save_interval);
            end
        end

        %% # 保存数据
        function save_data(obj, step, Grid, Particle)
            % save_data - 保存VTK数据
            %
            % 输入参数:
            %   step - 当前步数
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %
            % 说明:
            %   使用固定时间步长计算时间：时间 = (文件序号 - 1) * 保存间隔 * 时间步长

            % 检查是否应该保存
            if ~obj.should_save_data(step)
                return;
            end

            try
                % 计算VTK文件序号（从1开始顺序编号）
                vtk_file_index = floor((step - 1) / obj.save_interval) + 1;

                if strcmpi(obj.vtk_output_format, 'xml')
                    % XML格式输出 (.vtu)
                    vtk_filename = sprintf('mpm_%d.vtu', vtk_file_index);
                    vtk_filepath = obj.get_output_file(vtk_filename, 'output_type', 'vtk');

                    % 使用XML格式VTK输出函数
                    % 使用固定时间步长计算时间：时间 = (文件序号 - 1) * 保存间隔 * 时间步长
                    current_time = (vtk_file_index - 1) * obj.save_interval * obj.get_solver_dtime();
                    obj.write_particle_xml_vtu(Particle, current_time, step, vtk_filepath);

                    % 记录时间步信息到内存
                    obj.record_time_step(vtk_file_index, current_time, vtk_filename);

                    % 实时更新.pvd文件（使用内存中的时间步记录）
                    pvd_filename = obj.get_output_file('mpm_simulation.pvd', 'output_type', 'vtk');
                    obj.create_pvd_file_from_memory(pvd_filename);

                else
                    % 传统格式输出 (.vtk)
                    vtk_filename = sprintf('mpm_%d.vtk', vtk_file_index);
                    vtk_filepath = obj.get_output_file(vtk_filename, 'output_type', 'vtk');

                    % 使用固定时间步长计算时间：时间 = (文件序号 - 1) * 保存间隔 * 时间步长
                    current_time = (vtk_file_index - 1) * obj.save_interval * obj.get_solver_dtime();

                    % 准备VTK数据
                    vtk_data = struct();
                    vtk_data.mpC = Particle.particles_coord;
                    vtk_data.sig = Particle.particle_stress;
                    vtk_data.uvw = Particle.particle_velocity;

                    % 计算压力（平均应力）- 使用实际求解的应力
                    sig = Particle.particle_stress;
                    if size(sig, 2) >= 3
                        vtk_data.p = -(sig(:,1) + sig(:,2) + sig(:,3)) / 3;
                    else
                        vtk_data.p = -(sig(:,1) + sig(:,2)) / 2;
                    end

                    % 使用实际求解的密度
                    if ~isempty(Particle.particle_density)
                        vtk_data.rho = Particle.particle_density;
                    else
                        % 如果密度为空，使用材料参数中的密度
                        if ~isempty(Particle.material_parameters)
                            if isa(Particle.material_parameters, 'Material_Parameters')
                                vtk_data.rho = Particle.material_parameters.rho * ones(size(Particle.particles_coord, 1), 1);
                            else
                                % 材料对象数组
                                rho_array = zeros(size(Particle.particles_coord, 1), 1);
                                for i = 1:size(Particle.particles_coord, 1)
                                    rho_array(i) = Particle.material_parameters(i).rho;
                                end
                                vtk_data.rho = rho_array;
                            end
                        end
                    end

                    % 计算等效塑性应变、剪应力和垂直应力
                    plastic_strain = Particle.particle_plastic_strain;
                    if ~isempty(plastic_strain)
                        % 计算等效塑性应变 (von Mises等效塑性应变)
                        plastic_strain_xx = plastic_strain(:, 1);
                        plastic_strain_yy = plastic_strain(:, 2);
                        plastic_strain_xy = plastic_strain(:, 3);
                        plastic_strain_z = plastic_strain(:, 4);

                        vtk_data.equivalent_plastic_strain = sqrt(2/3 * (plastic_strain_xx.^2 + plastic_strain_yy.^2 + ...
                            plastic_strain_xy.^2 + plastic_strain_z.^2));

                        % 剪应力 (σ_xy分量)
                        if size(sig, 2) >= 4
                            vtk_data.shear_stress = sig(:,4);
                        else
                            vtk_data.shear_stress = zeros(size(Particle.particles_coord, 1), 1);
                        end

                        % 垂直应力 (σ_yy分量)
                        vtk_data.vertical_stress = sig(:,2);
                    else
                        vtk_data.equivalent_plastic_strain = zeros(size(Particle.particles_coord, 1), 1);
                        vtk_data.shear_stress = zeros(size(Particle.particles_coord, 1), 1);
                        vtk_data.vertical_stress = zeros(size(Particle.particles_coord, 1), 1);
                    end

                    % 存储实际时间信息
                    vtk_data.time = current_time;
                    vtk_data.step = step;

                    % 使用现有的VTK输出函数
                    obj.write_scattered_points_vtk(vtk_data, vtk_filepath);
                end

                % 减少输出频率，避免I/O阻塞
                if rem(step, obj.save_interval * 10) == 0
                    current_time = (vtk_file_index - 1) * obj.save_interval * obj.get_solver_dtime();
                    fprintf('VTK数据已导出: 文件序号 %d, 实际时间 %.4f s, 格式: %s\n', ...
                        vtk_file_index, current_time, obj.vtk_output_format);
                end

            catch ME
                warning('VTK导出失败 (时间步 %d): %s', step, ME.message);
            end
        end


        %% # 导出背景网格VTK
        function export_background_grid(obj, Grid)
            % export_background_grid - 导出背景网格VTK
            %
            % 输入参数:
            %   Grid - Grid_2D对象

            try
                grid_vtk_file = obj.get_output_file('background_grid.vtk', 'output_type', 'vtk');
                obj.write_structured_grid_vtk(Grid, grid_vtk_file);
                fprintf('背景网格VTK已导出: %s\n', grid_vtk_file);
            catch ME
                warning('背景网格VTK导出失败: %s', ME.message);
            end
        end

        %% # 导出网格边界框VTK
        function export_grid_boundary(obj, Grid)
            % export_grid_boundary - 导出网格边界框VTK
            %
            % 输入参数:
            %   Grid - Grid_2D对象

            try
                boundary_vtk_file = obj.get_output_file('grid_boundary_box.vtk', 'output_type', 'vtk');
                obj.write_grid_boundary_box_vtk(Grid, boundary_vtk_file);
                fprintf('网格边界框VTK已导出: %s\n', boundary_vtk_file);
            catch ME
                warning('网格边界框VTK导出失败: %s', ME.message);
            end
        end

        %% # 设置VTK输出格式
        function set_vtk_format(obj, format)
            % set_vtk_format - 设置VTK输出格式
            %
            % 输入参数:
            %   format - 输出格式 ('xml' 或 'legacy')

            valid_formats = {'xml', 'legacy'};
            if ~any(strcmpi(format, valid_formats))
                error('不支持的VTK格式: %s。支持的格式: xml, legacy', format);
            end
            obj.vtk_output_format = lower(format);
        end

        %% # 设置模拟对象
        function set_simulation_obj(obj, simulation_obj)
            % set_simulation_obj - 设置模拟对象引用
            %
            % 输入参数:
            %   simulation_obj - MPM_Simulation对象

            obj.simulation_obj = simulation_obj;
        end

        %% # 获取求解器时间步长
        function dtime = get_solver_dtime(obj)
            % get_solver_dtime - 获取求解器时间步长
            %
            % 输出参数:
            %   dtime - 时间步长

            % 从模拟对象获取固定时间步长，如果模拟对象为空则使用默认值
            if ~isempty(obj.simulation_obj)
                dtime = obj.simulation_obj.dtime;
            else
                % 使用默认时间步长（与MPM_Simulation默认值一致）
                dtime = 1e-4;
            end
        end

        %% # 记录时间步信息
        function record_time_step(obj, file_index, time, filename)
            % record_time_step - 记录时间步信息到内存
            %
            % 输入参数:
            %   file_index - 文件序号
            %   time - 时间
            %   filename - 文件名
            
            % 创建新的时间步记录
            new_record = struct('file_index', file_index, 'time', time, 'filename', filename);
            
            % 添加到时间步记录数组
            if isempty(obj.time_steps)
                obj.time_steps = new_record;
            else
                obj.time_steps(end+1) = new_record;
            end
        end

        %% # 基于内存时间步记录创建PVD文件
        function create_pvd_file_from_memory(obj, pvd_filename)
            % create_pvd_file_from_memory - 基于内存时间步记录创建PVD文件
            %
            % 输入参数:
            %   pvd_filename - 输出的.pvd文件名
            %
            % 说明:
            %   使用内存中的时间步记录创建PVD文件，避免目录扫描

            if isempty(obj.time_steps)
                % 如果没有时间步记录，使用传统方法创建（向后兼容）
                obj.create_pvd_file(obj.output_dir, pvd_filename);
                return;
            end

            % 打开.pvd文件
            fid = fopen(pvd_filename, 'w');
            if fid == -1
                error('无法创建.pvd文件: %s', pvd_filename);
            end

            try
                % 写入.pvd文件头部 - 使用ParaView完全兼容的格式
                fprintf(fid, '<?xml version="1.0"?>\n');
                fprintf(fid, '<VTKFile type="Collection" version="0.1" byte_order="LittleEndian" compressor="vtkZLibDataCompressor">\n');
                fprintf(fid, '  <Collection>\n');

                % 为每个时间步记录添加条目
                for i = 1:length(obj.time_steps)
                    record = obj.time_steps(i);

                    % 写入数据条目，使用ParaView完全兼容的格式
                    fprintf(fid, '    <DataSet timestep="%.6f" group="" part="0" file="%s"/>\n', ...
                        record.time, record.filename);
                end

                % 写入.pvd文件尾部
                fprintf(fid, '  </Collection>\n');
                fprintf(fid, '</VTKFile>\n');

                % 只在第一次创建PVD文件时输出
                if ~exist(pvd_filename, 'file')
                    fprintf('ParaView数据集合文件已创建（基于内存记录）: %s\n', pvd_filename);
                end

            catch ME
                fclose(fid);
                rethrow(ME);
            end

            fclose(fid);
        end


        %% # 写入散点VTK文件（传统ASCII格式）
        function write_scattered_points_vtk(obj, data, filename)
            % write_scattered_points_vtk - 写入散点VTK文件（传统ASCII格式）
            %
            % 语法:
            %   obj.write_scattered_points_vtk(data, filename)
            %
            % 输入参数:
            %   data - 包含质点数据的结构体
            %   filename - 输出文件名（应该以.vtk结尾）
            %
            % 说明:
            %   生成传统ASCII格式的VTK文件
            %   使用VTK 3.0格式，UNSTRUCTURED_GRID类型
            %   包含时间信息，但不支持.pvd文件时间序列管理

            % 确保输出目录存在
            [output_dir, ~, ~] = fileparts(filename);
            if ~isempty(output_dir) && ~exist(output_dir, 'dir')
                mkdir(output_dir);
            end

            % 打开文件
            fid = fopen(filename, 'w');
            if fid == -1
                error('无法创建文件: %s', filename);
            end

            try
                % 写入VTK头部
                fprintf(fid, '# vtk DataFile Version 3.0\n');
                fprintf(fid, 'MPM Simulation Data\n');
                fprintf(fid, 'ASCII\n');
                fprintf(fid, 'DATASET UNSTRUCTURED_GRID\n\n');

                % 写入质点坐标
                num_points = size(data.mpC, 1);
                fprintf(fid, 'POINTS %d float\n', num_points);

                % 写入3D坐标 (z=0)
                for i = 1:num_points
                    fprintf(fid, '%.6f %.6f 0.0\n', data.mpC(i,1), data.mpC(i,2));
                end
                fprintf(fid, '\n');

                % 写入单元信息
                fprintf(fid, 'CELLS %d %d\n', num_points, num_points * 2);
                for i = 1:num_points
                    fprintf(fid, '1 %d\n', i-1);
                end
                fprintf(fid, '\n');

                % 写入单元类型
                fprintf(fid, 'CELL_TYPES %d\n', num_points);
                for i = 1:num_points
                    fprintf(fid, '1\n'); % VTK_VERTEX = 1
                end
                fprintf(fid, '\n');

                % 写入时间信息（如果存在）- 使用ParaView能正确识别的格式
                if isfield(data, 'time') && isfield(data, 'step')
                    % 使用ParaView推荐的时间信息格式 - 在POINT_DATA之前
                    % 参考代码风格：简洁的时间信息
                    fprintf(fid, 'FIELD FieldData 2\n');
                    fprintf(fid, 'TIME 1 1 double\n');
                    fprintf(fid, '%.6f\n', data.time);
                    fprintf(fid, 'CYCLE 1 1 int\n');
                    fprintf(fid, '%d\n', data.step);
                    fprintf(fid, '\n');
                end

                % 写入点数据
                fprintf(fid, 'POINT_DATA %d\n', num_points);

                % 写入应力数据
                if isfield(data, 'sig') && ~isempty(data.sig)
                    if obj.output_quantities.stress_xx
                        fprintf(fid, 'SCALARS stress_xx float 1\n');
                        fprintf(fid, 'LOOKUP_TABLE default\n');
                        for i = 1:num_points
                            fprintf(fid, '%.6f\n', data.sig(i,1));
                        end
                        fprintf(fid, '\n');
                    end

                    if obj.output_quantities.stress_yy
                        fprintf(fid, 'SCALARS stress_yy float 1\n');
                        fprintf(fid, 'LOOKUP_TABLE default\n');
                        for i = 1:num_points
                            fprintf(fid, '%.6f\n', data.sig(i,2));
                        end
                        fprintf(fid, '\n');
                    end

                    if obj.output_quantities.stress_xy && size(data.sig, 2) >= 3
                        fprintf(fid, 'SCALARS stress_xy float 1\n');
                        fprintf(fid, 'LOOKUP_TABLE default\n');
                        for i = 1:num_points
                            fprintf(fid, '%.6f\n', data.sig(i,3));
                        end
                        fprintf(fid, '\n');
                    end
                end

                % 写入速度数据
                if isfield(data, 'uvw') && ~isempty(data.uvw) && obj.output_quantities.velocity
                    fprintf(fid, 'VECTORS velocity float\n');
                    for i = 1:num_points
                        fprintf(fid, '%.6f %.6f 0.0\n', data.uvw(i,1), data.uvw(i,2));
                    end
                    fprintf(fid, '\n');
                end

                % 写入压力数据
                if isfield(data, 'p') && ~isempty(data.p) && obj.output_quantities.pressure
                    fprintf(fid, 'SCALARS pressure float 1\n');
                    fprintf(fid, 'LOOKUP_TABLE default\n');
                    for i = 1:num_points
                        fprintf(fid, '%.6f\n', data.p(i));
                    end
                    fprintf(fid, '\n');
                end

                % 写入密度数据
                if isfield(data, 'rho') && ~isempty(data.rho) && obj.output_quantities.density
                    fprintf(fid, 'SCALARS density float 1\n');
                    fprintf(fid, 'LOOKUP_TABLE default\n');
                    for i = 1:num_points
                        fprintf(fid, '%.6f\n', data.rho(i));
                    end
                    fprintf(fid, '\n');
                end

                % 写入等效塑性应变数据
                if isfield(data, 'equivalent_plastic_strain') && ~isempty(data.equivalent_plastic_strain) && obj.output_quantities.equivalent_plastic_strain
                    fprintf(fid, 'SCALARS equivalent_plastic_strain float 1\n');
                    fprintf(fid, 'LOOKUP_TABLE default\n');
                    for i = 1:num_points
                        fprintf(fid, '%.6f\n', data.equivalent_plastic_strain(i));
                    end
                    fprintf(fid, '\n');
                end

                % 写入剪应力数据
                if isfield(data, 'shear_stress') && ~isempty(data.shear_stress) && obj.output_quantities.shear_stress
                    fprintf(fid, 'SCALARS shear_stress float 1\n');
                    fprintf(fid, 'LOOKUP_TABLE default\n');
                    for i = 1:num_points
                        fprintf(fid, '%.6f\n', data.shear_stress(i));
                    end
                    fprintf(fid, '\n');
                end

                % 写入垂直应力数据
                if isfield(data, 'vertical_stress') && ~isempty(data.vertical_stress) && obj.output_quantities.vertical_stress
                    fprintf(fid, 'SCALARS vertical_stress float 1\n');
                    fprintf(fid, 'LOOKUP_TABLE default\n');
                    for i = 1:num_points
                        fprintf(fid, '%.6f\n', data.vertical_stress(i));
                    end
                    fprintf(fid, '\n');
                end


            catch ME
                fclose(fid);
                rethrow(ME);
            end

            fclose(fid);
        end

        %% # 写入结构化网格VTK文件（传统ASCII格式）
        function write_structured_grid_vtk(obj, Grid, filename)
            % write_structured_grid_vtk - 写入结构化网格VTK文件（传统ASCII格式）
            %
            % 语法:
            %   obj.write_structured_grid_vtk(Grid, filename)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   filename - 输出文件名（应该以.vtk结尾）
            %
            % 说明:
            %   生成传统ASCII格式的结构化网格VTK文件
            %   使用VTK 3.0格式，STRUCTURED_GRID类型
            %   主要用于背景网格和边界显示

            % 确保输出目录存在
            [output_dir, ~, ~] = fileparts(filename);
            if ~isempty(output_dir) && ~exist(output_dir, 'dir')
                mkdir(output_dir);
            end

            % 打开文件
            fid = fopen(filename, 'w');
            if fid == -1
                error('无法创建文件: %s', filename);
            end

            try
                % 写入VTK头部
                fprintf(fid, '# vtk DataFile Version 3.0\n');
                fprintf(fid, 'MPM Background Grid\n');
                fprintf(fid, 'ASCII\n');
                fprintf(fid, 'DATASET STRUCTURED_GRID\n');

                % 写入网格尺寸
                nx = Grid.gridnum_x + 1;
                ny = Grid.gridnum_y + 1;
                fprintf(fid, 'DIMENSIONS %d %d 1\n', nx, ny);
                fprintf(fid, 'POINTS %d float\n', nx * ny);

                % 写入网格节点坐标
                for j = 1:ny
                    for i = 1:nx
                        node_idx = (i-1) * ny + j;
                        fprintf(fid, '%.6f %.6f 0.0\n', Grid.grid_nodes(node_idx, 1), Grid.grid_nodes(node_idx, 2));
                    end
                end


            catch ME
                fclose(fid);
                rethrow(ME);
            end

            fclose(fid);
        end

        %% # 生成网格边界框数据（参考代码风格）
        function [Surf_P, Surf_F] = generate_grid_boundary_box(obj, Grid)
            % generate_grid_boundary_box - 生成网格边界框数据（参考代码风格）
            %
            % 语法:
            %   [Surf_P, Surf_F] = obj.generate_grid_boundary_box(Grid)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %
            % 输出参数:
            %   Surf_P - 边界点坐标 [n×2]
            %   Surf_F - 边界线段连接性 [m×2]
            %
            % 说明:
            %   按照参考代码风格生成网格的完整边界框
            %   显示网格的几何边界，而不是边界节点轮廓

            % 获取网格坐标范围
            xmin = Grid.grid_limits(1);
            xmax = Grid.grid_limits(2);
            ymin = Grid.grid_limits(3);
            ymax = Grid.grid_limits(4);
            dx = Grid.grid_size(1);
            dy = Grid.grid_size(2);

            % 生成网格坐标
            x = xmin:dx:xmax;
            y = ymin:dy:ymax;

            % 创建网格
            [X, Y] = meshgrid(x, y);

            % 横向边界线段（左边界和右边界）
            PL = [X(:,1), Y(:,1)];  % 左边界
            PR = [X(:,end), Y(:,end)];  % 右边界
            num1 = size(PL, 1);

            % 创建横向线段连接性
            P1 = zeros(2*num1, 2);
            P1(1:2:end, :) = PL;
            P1(2:2:end, :) = PR;
            T1 = [(1:2:2*num1)', (2:2:2*num1)'];

            % 竖向边界线段（下边界和上边界）
            PB = [X(1,:)', Y(1,:)'];  % 下边界
            PU = [X(end,:)', Y(end,:)'];  % 上边界
            num2 = size(PB, 1);

            % 创建竖向线段连接性
            P2 = zeros(2*num2, 2);
            P2(1:2:end, :) = PB;
            P2(2:2:end, :) = PU;
            T2 = [(1:2:2*num2)', (2:2:2*num2)'];

            % 合并所有点和线段
            Surf_P = [P1; P2];
            Surf_F = [T1; T2 + size(P1, 1)];
        end

        %% # 写入网格边界框VTK文件（传统ASCII格式）
        function write_grid_boundary_box_vtk(obj, Grid, filename)
            % write_grid_boundary_box_vtk - 写入网格边界框VTK文件（传统ASCII格式）
            %
            % 语法:
            %   obj.write_grid_boundary_box_vtk(Grid, filename)
            %
            % 输入参数:
            %   Grid - Grid_2D对象
            %   filename - 输出文件名（应该以.vtk结尾）
            %
            % 说明:
            %   生成传统ASCII格式的网格边界框VTK文件
            %   使用VTK 3.0格式，UNSTRUCTURED_GRID类型，VTK_LINE单元
            %   主要用于显示网格的几何边界

            % 确保输出目录存在
            [output_dir, ~, ~] = fileparts(filename);
            if ~isempty(output_dir) && ~exist(output_dir, 'dir')
                mkdir(output_dir);
            end

            % 生成网格边界框数据
            [Surf_P, Surf_F] = obj.generate_grid_boundary_box(Grid);

            if isempty(Surf_P) || isempty(Surf_F)
                warning('没有找到网格边界框数据，跳过边界VTK文件生成');
                return;
            end

            n = size(Surf_P, 1);   % 总点数
            m = size(Surf_F, 1);   % 线段数量

            % 打开文件
            fid = fopen(filename, 'w');
            if fid == -1
                error('无法创建文件: %s', filename);
            end

            try
                % 写入VTK头部
                fprintf(fid, '# vtk DataFile Version 3.0\n');
                fprintf(fid, 'MPM Grid Boundary Box (Reference Style)\n');
                fprintf(fid, 'ASCII\n');
                fprintf(fid, 'DATASET UNSTRUCTURED_GRID\n');

                % 写入边界点坐标
                fprintf(fid, 'POINTS %d float\n', n);
                for i = 1:n
                    fprintf(fid, '%.6f %.6f 0.0\n', Surf_P(i,1), Surf_P(i,2));
                end

                % 写入线段连接性
                fprintf(fid, 'CELLS %d %d\n', m, m*3);
                for i = 1:m
                    % 转换为0基索引
                    idx0 = Surf_F(i, 1) - 1;
                    idx1 = Surf_F(i, 2) - 1;
                    fprintf(fid, '2 %d %d\n', idx0, idx1);
                end

                % 写入单元类型 (VTK_LINE = 3)
                fprintf(fid, 'CELL_TYPES %d\n', m);
                for i = 1:m
                    fprintf(fid, '3\n');
                end


            catch ME
                fclose(fid);
                rethrow(ME);
            end

            fclose(fid);
        end

        %% # XML格式的质点VTK输出函数（推荐用于时间序列）
        function write_particle_xml_vtu(obj, Particle, current_time, current_step, filename)
            % write_particle_xml_vtu - XML格式的质点VTK输出函数（推荐用于时间序列）
            %
            % 语法:
            %   obj.write_particle_xml_vtu(Particle, current_time, current_step, filename)
            %
            % 输入参数:
            %   Particle - Particle_2D对象
            %   current_time - 当前时间
            %   current_step - 当前步数
            %   filename - 输出文件名（必须以.vtu结尾）
            %
            % 说明:
            %   生成XML格式的VTK文件，与.pvd文件完全兼容
            %   使用UnstructuredGrid格式，支持ParaView时间序列显示
            %   包含完整的TimeValue和Cycle字段，支持时间动画
            %   推荐用于需要时间序列可视化的场景

            % 确保输出目录存在
            [output_dir, ~, ~] = fileparts(filename);
            if ~isempty(output_dir) && ~exist(output_dir, 'dir')
                mkdir(output_dir);
            end

            % 打开文件
            fid = fopen(filename, 'w');
            if fid == -1
                error('无法创建文件: %s', filename);
            end

            try
                % 获取质点数据
                num_points = Particle.particles_num;
                points_coord = Particle.particles_coord;
                velocity = Particle.particle_velocity;
                stress = Particle.particle_stress;
                plastic_strain = Particle.particle_plastic_strain;

                % 写入XML头部
                fprintf(fid, '<?xml version="1.0"?>\n');
                fprintf(fid, '<VTKFile type="UnstructuredGrid" version="0.1" byte_order="LittleEndian">\n');
                fprintf(fid, '  <UnstructuredGrid>\n');

                % 写入Piece信息
                fprintf(fid, '    <Piece NumberOfPoints="%d" NumberOfCells="%d">\n', num_points, num_points);

                % 写入点数据
                fprintf(fid, '      <PointData>\n');

                % 写入速度数据（向量）
                if ~isempty(velocity) && obj.output_quantities.velocity
                    fprintf(fid, '        <DataArray type="Float32" Name="velocity" NumberOfComponents="3" format="ascii">\n');
                    for i = 1:num_points
                        fprintf(fid, '          %.6f %.6f 0.0\n', velocity(i,1), velocity(i,2));
                    end
                    fprintf(fid, '        </DataArray>\n');
                end

                % 写入应力分量数据（标量）
                if ~isempty(stress)
                    % 应力xx分量
                    if obj.output_quantities.stress_xx
                        fprintf(fid, '        <DataArray type="Float32" Name="stress_xx" format="ascii">\n');
                        for i = 1:num_points
                            fprintf(fid, '          %.6f\n', stress(i,1));
                        end
                        fprintf(fid, '        </DataArray>\n');
                    end

                    % 应力yy分量
                    if obj.output_quantities.stress_yy
                        fprintf(fid, '        <DataArray type="Float32" Name="stress_yy" format="ascii">\n');
                        for i = 1:num_points
                            fprintf(fid, '          %.6f\n', stress(i,2));
                        end
                        fprintf(fid, '        </DataArray>\n');
                    end

                    % 应力xy分量
                    if size(stress, 2) >= 3 && obj.output_quantities.stress_xy
                        fprintf(fid, '        <DataArray type="Float32" Name="stress_xy" format="ascii">\n');
                        for i = 1:num_points
                            fprintf(fid, '          %.6f\n', stress(i,3));
                        end
                        fprintf(fid, '        </DataArray>\n');
                    end

                    % 计算并写入压力（平均应力）
                    if obj.output_quantities.pressure
                        if size(stress, 2) >= 3
                            pressure = -(stress(:,1) + stress(:,2) + stress(:,3)) / 3;
                        else
                            pressure = -(stress(:,1) + stress(:,2)) / 2;
                        end
                        fprintf(fid, '        <DataArray type="Float32" Name="pressure" format="ascii">\n');
                        for i = 1:num_points
                            fprintf(fid, '          %.6f\n', pressure(i));
                        end
                        fprintf(fid, '        </DataArray>\n');
                    end
                end

                % 写入密度数据 - 使用实际求解的密度
                if obj.output_quantities.density
                    fprintf(fid, '        <DataArray type="Float32" Name="density" format="ascii">\n');
                    if ~isempty(Particle.particle_density)
                        % 使用实际求解的密度
                        for i = 1:num_points
                            fprintf(fid, '          %.6f\n', Particle.particle_density(i));
                        end
                    else
                        % 如果密度为空，使用材料参数中的密度
                        if ~isempty(Particle.material_parameters)
                            if isa(Particle.material_parameters, 'Material_Parameters')
                                for i = 1:num_points
                                    fprintf(fid, '          %.6f\n', Particle.material_parameters.rho);
                                end
                            else
                                % 材料对象数组
                                for i = 1:num_points
                                    fprintf(fid, '          %.6f\n', Particle.material_parameters(i).rho);
                                end
                            end
                        else
                            % 如果材料参数也为空，使用默认值
                            for i = 1:num_points
                                fprintf(fid, '          1000.0\n');
                            end
                        end
                    end
                    fprintf(fid, '        </DataArray>\n');
                end

                % 写入等效塑性应变数据
                if ~isempty(plastic_strain)
                    % 计算等效塑性应变 (von Mises等效塑性应变)
                    plastic_strain_xx = plastic_strain(:, 1);
                    plastic_strain_yy = plastic_strain(:, 2);
                    plastic_strain_xy = plastic_strain(:, 3);
                    plastic_strain_z = plastic_strain(:, 4);

                    equivalent_plastic_strain = sqrt(2/3 * (plastic_strain_xx.^2 + plastic_strain_yy.^2 + ...
                        plastic_strain_xy.^2 + plastic_strain_z.^2));

                    if obj.output_quantities.equivalent_plastic_strain
                        fprintf(fid, '        <DataArray type="Float32" Name="equivalent_plastic_strain" format="ascii">\n');
                        for i = 1:num_points
                            fprintf(fid, '          %.6f\n', equivalent_plastic_strain(i));
                        end
                        fprintf(fid, '        </DataArray>\n');
                    end

                    % 写入剪应力数据 (τ_xy)
                    if obj.output_quantities.shear_stress
                        fprintf(fid, '        <DataArray type="Float32" Name="shear_stress" format="ascii">\n');
                        for i = 1:num_points
                            fprintf(fid, '          %.6f\n', stress(i,4)); % σ_xy分量
                        end
                        fprintf(fid, '        </DataArray>\n');
                    end

                    % 写入垂直应力数据 (σ_yy)
                    if obj.output_quantities.vertical_stress
                        fprintf(fid, '        <DataArray type="Float32" Name="vertical_stress" format="ascii">\n');
                        for i = 1:num_points
                            fprintf(fid, '          %.6f\n', stress(i,2)); % σ_yy分量
                        end
                        fprintf(fid, '        </DataArray>\n');
                    end
                end

                fprintf(fid, '      </PointData>\n');

                % 写入单元数据（空，因为质点没有单元数据）
                fprintf(fid, '      <CellData>\n');
                fprintf(fid, '      </CellData>\n');

                % 写入点坐标
                fprintf(fid, '      <Points>\n');
                fprintf(fid, '        <DataArray type="Float32" NumberOfComponents="3" format="ascii">\n');
                for i = 1:num_points
                    fprintf(fid, '          %.6f %.6f 0.0\n', points_coord(i,1), points_coord(i,2));
                end
                fprintf(fid, '        </DataArray>\n');
                fprintf(fid, '      </Points>\n');

                % 写入单元信息（每个质点作为一个顶点单元）
                fprintf(fid, '      <Cells>\n');

                % 连接性数组
                fprintf(fid, '        <DataArray type="Int32" Name="connectivity" format="ascii">\n');
                for i = 1:num_points
                    fprintf(fid, '          %d\n', i-1); % 0基索引
                end
                fprintf(fid, '        </DataArray>\n');

                % 偏移量数组
                fprintf(fid, '        <DataArray type="Int32" Name="offsets" format="ascii">\n');
                for i = 1:num_points
                    fprintf(fid, '          %d\n', i); % 每个单元的偏移量
                end
                fprintf(fid, '        </DataArray>\n');

                % 单元类型数组 (VTK_VERTEX = 1)
                fprintf(fid, '        <DataArray type="UInt8" Name="types" format="ascii">\n');
                for i = 1:num_points
                    fprintf(fid, '          1\n'); % VTK_VERTEX
                end
                fprintf(fid, '        </DataArray>\n');

                fprintf(fid, '      </Cells>\n');

                % 写入时间信息（使用FieldData）
                fprintf(fid, '      <FieldData>\n');
                fprintf(fid, '        <DataArray type="Float64" Name="TimeValue" NumberOfTuples="1" format="ascii">\n');
                fprintf(fid, '          %.6f\n', current_time);
                fprintf(fid, '        </DataArray>\n');
                fprintf(fid, '        <DataArray type="Int32" Name="Cycle" NumberOfTuples="1" format="ascii">\n');
                fprintf(fid, '          %d\n', current_step);
                fprintf(fid, '        </DataArray>\n');
                fprintf(fid, '      </FieldData>\n');

                % 结束Piece和UnstructuredGrid
                fprintf(fid, '    </Piece>\n');
                fprintf(fid, '  </UnstructuredGrid>\n');
                fprintf(fid, '</VTKFile>\n');


            catch ME
                fclose(fid);
                rethrow(ME);
            end

            fclose(fid);
        end

        %% # 创建ParaView数据集合文件(.pvd) - 向后兼容方法
        function create_pvd_file(obj, vtk_dir, pvd_filename)
            % create_pvd_file - 创建ParaView数据集合文件(.pvd) - 向后兼容方法
            %
            % 语法:
            %   obj.create_pvd_file(vtk_dir, pvd_filename)
            %
            % 输入参数:
            %   vtk_dir - VTK文件所在目录
            %   pvd_filename - 输出的.pvd文件名
            %
            % 说明:
            %   传统方法：通过扫描目录创建PVD文件
            %   现在主要作为向后兼容方法，新代码应该使用基于内存记录的方法

            % 获取所有mpm_*.vtu文件
            vtu_files = dir(fullfile(vtk_dir, 'mpm_*.vtu'));
            if isempty(vtu_files)
                warning('在目录 %s 中没有找到mpm_*.vtu文件', vtk_dir);
                return;
            end

            % 打开.pvd文件
            fid = fopen(pvd_filename, 'w');
            if fid == -1
                error('无法创建.pvd文件: %s', pvd_filename);
            end

            try
                % 写入.pvd文件头部 - 使用ParaView完全兼容的格式
                fprintf(fid, '<?xml version="1.0"?>\n');
                fprintf(fid, '<VTKFile type="Collection" version="0.1" byte_order="LittleEndian" compressor="vtkZLibDataCompressor">\n');
                fprintf(fid, '  <Collection>\n');

                % 为每个VTU文件添加条目
                for i = 1:length(vtu_files)
                    vtu_file = vtu_files(i).name;

                    % 从文件名提取序号
                    file_num_str = regexp(vtu_file, 'mpm_(\d+)\.vtu', 'tokens', 'once');
                    if isempty(file_num_str)
                        continue;
                    end

                    file_num = str2double(file_num_str{1});

                    % 使用固定时间步长计算时间：时间 = (文件序号 - 1) * 保存间隔 * 时间步长
                    actual_time = (file_num - 1) * obj.save_interval * obj.get_solver_dtime();

                    % 写入数据条目，使用ParaView完全兼容的格式
                    % 根据标准格式，DataSet元素包含timestep、group、part和file属性
                    fprintf(fid, '    <DataSet timestep="%.6f" group="" part="0" file="%s"/>\n', ...
                        actual_time, vtu_file);
                end

                % 写入.pvd文件尾部
                fprintf(fid, '  </Collection>\n');
                fprintf(fid, '</VTKFile>\n');

                % 只在第一次创建PVD文件时输出
                if ~exist(pvd_filename, 'file')
                    fprintf('ParaView数据集合文件已创建（传统方法）: %s\n', pvd_filename);
                end

            catch ME
                fclose(fid);
                rethrow(ME);
            end

            fclose(fid);
        end

        %% # 写入折线VTK文件（传统ASCII格式）
        function write_polyline_vtk(obj, points, filename)
            % write_polyline_vtk - 写入折线VTK文件（传统ASCII格式）
            %
            % 语法:
            %   obj.write_polyline_vtk(points, filename)
            %
            % 输入参数:
            %   points - 折线点坐标 [n×2]
            %   filename - 输出文件名（应该以.vtk结尾）
            %
            % 说明:
            %   生成传统ASCII格式的折线VTK文件
            %   使用VTK 3.0格式，UNSTRUCTURED_GRID类型，VTK_LINE单元
            %   主要用于显示几何边界和参考线

            % 确保输出目录存在
            [output_dir, ~, ~] = fileparts(filename);
            if ~isempty(output_dir) && ~exist(output_dir, 'dir')
                mkdir(output_dir);
            end

            n = size(points, 1);   % 总点数
            m = n;                 % 线段数量（闭合折线应该有n条线段）

            % 打开文件
            fid = fopen(filename, 'w');
            if fid == -1
                error('无法创建文件: %s', filename);
            end

            try
                % 写入VTK头部
                fprintf(fid, '# vtk DataFile Version 3.0\n');
                fprintf(fid, 'MPM Polyline Data\n');
                fprintf(fid, 'ASCII\n');
                fprintf(fid, 'DATASET UNSTRUCTURED_GRID\n');

                % 写入点坐标
                fprintf(fid, 'POINTS %d float\n', n);
                for i = 1:n
                    fprintf(fid, '%.6f %.6f 0.0\n', points(i,1), points(i,2));
                end

                % 写入线段连接性（闭合折线）
                fprintf(fid, 'CELLS %d %d\n', m, m*3);
                for i = 1:m
                    % 转换为0基索引
                    idx0 = i - 1;
                    idx1 = mod(i, n); % 闭合到第一个点
                    fprintf(fid, '2 %d %d\n', idx0, idx1);
                end

                % 写入单元类型 (VTK_LINE = 3)
                fprintf(fid, 'CELL_TYPES %d\n', m);
                for i = 1:m
                    fprintf(fid, '3\n');
                end


            catch ME
                fclose(fid);
                rethrow(ME);
            end

            fclose(fid);
        end
    end
end