% JSON输出管理器类
% 专门处理JSON格式的数据输出
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% ================================================================

classdef JSONOutputManager < OutputManagerBase
    %% # JSON输出管理器类 - 专门处理JSON数据输出
    
    methods
        %% # 构造函数
        function obj = JSONOutputManager(config)
            % JSONOutputManager - 构造函数
            %
            % 语法:
            %   obj = JSONOutputManager(config)
            %
            % 输入参数:
            %   config - 配置结构体
            
            % 调用父类构造函数
            obj = obj@OutputManagerBase(config);
            
            % 简化输出信息
            if isfield(config, 'verbose') && config.verbose
                fprintf('创建 JSON 输出管理器: 案例类型=%s, 保存间隔=%d\n', ...
                    obj.case_type, obj.save_interval);
            end
        end
        
        %% # 保存数据
        function save_data(obj, step, Grid, Particle)
            % save_data - 保存JSON数据
            %
            % 输入参数:
            %   step - 当前步数
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            
            % 检查是否应该保存
            if ~obj.should_save_data(step)
                return;
            end
            
            try
                % 准备JSON数据
                json_data = obj.prepare_json_data(step, Grid, Particle);
                
                % 生成JSON文件名
                json_filename = sprintf('Result_%d.json', step);
                json_filepath = obj.get_output_file(json_filename, 'output_type', 'json');
                
                % 写入JSON文件
                obj.write_json_file(json_data, json_filepath);
                
                % 减少输出频率
                if rem(step, obj.save_interval * 10) == 0
                    fprintf('JSON数据已保存: 时间步 %d, 文件: %s\n', step, json_filepath);
                end
                
            catch ME
                warning('JSON保存失败 (时间步 %d): %s', step, ME.message);
            end
        end
        
        
        %% # 准备JSON数据
        function json_data = prepare_json_data(obj, step, Grid, Particle)
            % prepare_json_data - 准备JSON格式的数据
            %
            % 输入参数:
            %   step - 当前步数
            %   Grid - Grid_2D对象
            %   Particle - Particle_2D对象
            %
            % 输出参数:
            %   json_data - JSON数据结构体
            
            json_data = struct();
            
            % 基本信息
            json_data.step = step;
            json_data.time = step * obj.data_manager.get_solver_dtime(obj.output_dir);
            json_data.particles_num = Particle.particles_num;
            
            % 质点坐标
            json_data.particles_coord = Particle.particles_coord;
            
            % 根据配置保存物理量
            if obj.output_quantities.velocity
                json_data.particle_velocity = Particle.particle_velocity;
            end
            
            if obj.output_quantities.stress_xx || obj.output_quantities.stress_yy || obj.output_quantities.stress_xy
                json_data.particle_stress = Particle.particle_stress;
            end
            
            json_data.particle_strain = Particle.particle_strain;
            
            % 等效塑性应变
            if obj.output_quantities.equivalent_plastic_strain
                % 计算等效塑性应变 (von Mises等效塑性应变)
                plastic_strain = Particle.particle_plastic_strain;
                if ~isempty(plastic_strain)
                    plastic_strain_xx = plastic_strain(:, 1);
                    plastic_strain_yy = plastic_strain(:, 2);
                    plastic_strain_xy = plastic_strain(:, 3);
                    plastic_strain_z = plastic_strain(:, 4);
                    
                    json_data.equivalent_plastic_strain = sqrt(2/3 * (plastic_strain_xx.^2 + plastic_strain_yy.^2 + ...
                                                                     plastic_strain_xy.^2 + plastic_strain_z.^2));
                end
            end
            
            % 剪应力 (σ_xy)
            if obj.output_quantities.shear_stress
                if size(Particle.particle_stress, 2) >= 4
                    json_data.shear_stress = Particle.particle_stress(:, 4);
                else
                    json_data.shear_stress = zeros(Particle.particles_num, 1);
                end
            end
            
            % 垂直应力 (σ_yy)
            if obj.output_quantities.vertical_stress
                json_data.vertical_stress = Particle.particle_stress(:, 2);
            end
            
            % 网格信息
            json_data.grid_limits = Grid.grid_limits;
            json_data.grid_size = Grid.grid_size;
            json_data.gridnum_x = Grid.gridnum_x;
            json_data.gridnum_y = Grid.gridnum_y;
            
            % 时间信息
            json_data.dtime = obj.data_manager.get_solver_dtime(obj.output_dir);
        end
        
        %% # 写入JSON文件
        function write_json_file(obj, json_data, filename)
            % write_json_file - 写入JSON文件
            %
            % 输入参数:
            %   json_data - JSON数据结构体
            %   filename - 输出文件名
            
            % 确保输出目录存在
            [output_dir, ~, ~] = fileparts(filename);
            if ~isempty(output_dir) && ~exist(output_dir, 'dir')
                mkdir(output_dir);
            end
            
            % 打开文件
            fid = fopen(filename, 'w');
            if fid == -1
                error('无法创建JSON文件: %s', filename);
            end
            
            try
                % 将结构体转换为JSON字符串
                json_str = obj.struct2json(json_data);
                
                % 写入文件
                fprintf(fid, '%s', json_str);
                
            catch ME
                fclose(fid);
                rethrow(ME);
            end
            
            fclose(fid);
        end
        
        %% # 结构体转JSON字符串
        function json_str = struct2json(obj, data)
            % struct2json - 将结构体转换为JSON字符串
            %
            % 输入参数:
            %   data - 结构体数据
            %
            % 输出参数:
            %   json_str - JSON字符串
            
            % 使用MATLAB的jsonencode函数（需要R2016b或更高版本）
            if exist('jsonencode', 'file')
                json_str = jsonencode(data, 'PrettyPrint', true);
            else
                % 回退到简单的手动转换（基本功能）
                json_str = obj.simple_struct2json(data);
            end
        end
        
        %% # 简单的结构体转JSON（兼容旧版本MATLAB）
        function json_str = simple_struct2json(obj, data)
            % simple_struct2json - 简单的结构体转JSON（兼容旧版本）
            %
            % 输入参数:
            %   data - 结构体数据
            %
            % 输出参数:
            %   json_str - JSON字符串
            
            fields = fieldnames(data);
            json_parts = cell(1, length(fields));
            
            for i = 1:length(fields)
                field_name = fields{i};
                field_value = data.(field_name);
                
                % 处理不同类型的值
                if isnumeric(field_value)
                    if isscalar(field_value)
                        value_str = num2str(field_value);
                    else
                        % 数组转换为字符串
                        value_str = mat2str(field_value);
                    end
                elseif ischar(field_value)
                    value_str = ['"', field_value, '"'];
                else
                    value_str = '"unsupported_type"';
                end
                
                json_parts{i} = ['"', field_name, '": ', value_str];
            end
            
            json_str = ['{', strjoin(json_parts, ', '), '}'];
        end
        
        %% # 加载JSON数据
        function data = load_json_data(obj, step)
            % load_json_data - 加载JSON数据
            %
            % 输入参数:
            %   step - 时间步数
            %
            % 输出参数:
            %   data - 加载的数据
            
            json_filename = sprintf('Result_%d.json', step);
            json_filepath = obj.get_output_file(json_filename, 'output_type', 'json');
            
            if ~exist(json_filepath, 'file')
                error('JSON文件不存在: %s', json_filepath);
            end
            
            % 读取JSON文件
            json_str = fileread(json_filepath);
            
            % 解析JSON字符串
            if exist('jsondecode', 'file')
                data = jsondecode(json_str);
            else
                % 简单的解析（基本功能）
                data = obj.simple_jsondecode(json_str);
            end
        end
        
        %% # 简单的JSON解析（兼容旧版本MATLAB）
        function data = simple_jsondecode(obj, json_str)
            % simple_jsondecode - 简单的JSON解析（兼容旧版本）
            %
            % 输入参数:
            %   json_str - JSON字符串
            %
            % 输出参数:
            %   data - 解析后的结构体
            
            % 这是一个简化的实现，仅处理基本结构
            % 在实际应用中建议使用完整的JSON解析库
            
            data = struct();
            
            % 移除外层花括号
            json_str = strtrim(json_str);
            if json_str(1) == '{' && json_str(end) == '}'
                json_str = json_str(2:end-1);
            end
            
            % 分割键值对
            pairs = strsplit(json_str, ',');
            
            for i = 1:length(pairs)
                pair = strtrim(pairs{i});
                colon_pos = strfind(pair, ':');
                
                if ~isempty(colon_pos)
                    key = strtrim(pair(1:colon_pos(1)-1));
                    value = strtrim(pair(colon_pos(1)+1:end));
                    
                    % 移除引号
                    if key(1) == '"' && key(end) == '"'
                        key = key(2:end-1);
                    end
                    
                    % 解析值
                    if value(1) == '"' && value(end) == '"'
                        % 字符串值
                        data.(key) = value(2:end-1);
                    else
                        % 数值（简化处理）
                        try
                            data.(key) = str2double(value);
                        catch
                            data.(key) = value;
                        end
                    end
                end
            end
        end
    end
end