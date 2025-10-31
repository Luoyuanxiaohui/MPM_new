classdef Constitutive_Model_Base < handle
    %% # 本构模型基类 - 定义本构模型的统一接口
    properties (Abstract, SetAccess = protected)
        model_name;     % 模型名称
        model_type;     % 模型类型
    end
    
    methods (Abstract)
        % 计算应力 - 所有本构模型必须实现此方法
        stress = compute_stress(obj, strain, deformation_gradient, material_params);
        
        % 获取模型参数描述
        param_descriptions = get_parameter_descriptions(obj);
    end
    
    methods
        %% # 验证材料参数
        function validate_parameters(obj, material_params)
            % 验证材料参数是否完整
            required_params = obj.get_parameter_descriptions();
            if length(material_params) < length(required_params)
                error('材料参数不足。需要参数: %s', strjoin(required_params, ', '));
            end
        end
        
        %% # 获取模型信息
        function info = get_model_info(obj)
            info = struct(...
                'name', obj.model_name, ...
                'type', obj.model_type ...
            );
        end
    end
end