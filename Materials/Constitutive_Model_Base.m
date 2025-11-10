% 本构模型基类
% 实现本构模型基类和统一接口定义
% 基于MPM方法的材料本构模型抽象基类
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年10月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月4日
% ================================================================
classdef Constitutive_Model_Base < handle
    %% # 本构模型基类 - 定义本构模型的统一接口
    properties (Abstract, SetAccess = protected)
        model_name;     % 模型名称
        model_type;     % 模型类型
    end

    methods (Abstract)
        % 计算应力 - 所有本构模型必须实现此方法
        % 输出: stress, plastic_strain_increment, elastic_strain_increment
        [stress, plastic_strain_increment, elastic_strain_increment] = compute_stress(obj, strain, deformation_gradient, material_params);

        % 获取模型参数描述
        param_descriptions = get_parameter_descriptions(obj);
    end

    methods
        %% # 验证材料参数
        function validate_parameters(obj, material_params)
            % validate_parameters - 验证材料参数是否完整
            %
            % 语法:
            %   obj.validate_parameters(material_params)
            %
            % 输入参数:
            %   material_params - 材料参数数组
            %
            % 说明:
            %   验证材料参数是否满足本构模型的要求
            required_params = obj.get_parameter_descriptions();
            if length(material_params) < length(required_params)
                error('材料参数不足。需要参数: %s', strjoin(required_params, ', '));
            end
        end

        %% # 获取模型信息
        function info = get_model_info(obj)
            % get_model_info - 获取模型信息
            %
            % 语法:
            %   info = obj.get_model_info()
            %
            % 输出参数:
            %   info - 模型信息结构体
            info = struct(...
                'name', obj.model_name, ...
                'type', obj.model_type ...
                );
        end
    end
end