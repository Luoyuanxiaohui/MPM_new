classdef Standard_ShapeFunction < ShapeFunction_Base
    %% # 标准线性形函数类 (4节点支持)
    
    properties (Constant)
        TYPE_NAME = 'standard';
        SUPPORT_NODES = 4;
    end
    
    methods
        %% # 计算标准线性形函数
        function [weight_table, weight_gradient_table] = compute(obj, particles_num, fx_all, grid_size)
            weight_table = zeros(particles_num, 4);
            weight_gradient_table = zeros(particles_num, 4, 2);
            
            for p = 1:particles_num
                fx = fx_all(p, :);
                
                % 标准线性形函数 (双线性插值)
                % N1 = (1 - ξ)(1 - η)
                % N2 = ξ(1 - η)
                % N3 = ξη
                % N4 = (1 - ξ)η
                w1 = (1 - fx(1)) * (1 - fx(2));
                w2 = fx(1) * (1 - fx(2));
                w3 = fx(1) * fx(2);
                w4 = (1 - fx(1)) * fx(2);
                
                % 形函数梯度
                % ∂N1/∂x = -(1 - η)/Δx, ∂N1/∂y = -(1 - ξ)/Δy
                % ∂N2/∂x = (1 - η)/Δx, ∂N2/∂y = -ξ/Δy
                % ∂N3/∂x = η/Δx, ∂N3/∂y = ξ/Δy
                % ∂N4/∂x = -η/Δx, ∂N4/∂y = (1 - ξ)/Δy
                grad_w1_x = -(1 - fx(2)) / grid_size(1);
                grad_w1_y = -(1 - fx(1)) / grid_size(2);
                
                grad_w2_x = (1 - fx(2)) / grid_size(1);
                grad_w2_y = -fx(1) / grid_size(2);
                
                grad_w3_x = fx(2) / grid_size(1);
                grad_w3_y = fx(1) / grid_size(2);
                
                grad_w4_x = -fx(2) / grid_size(1);
                grad_w4_y = (1 - fx(1)) / grid_size(2);
                
                % 填充权重表和梯度表
                weight_table(p, :) = [w1, w2, w3, w4];
                weight_gradient_table(p, 1, :) = [grad_w1_x, grad_w1_y];
                weight_gradient_table(p, 2, :) = [grad_w2_x, grad_w2_y];
                weight_gradient_table(p, 3, :) = [grad_w3_x, grad_w3_y];
                weight_gradient_table(p, 4, :) = [grad_w4_x, grad_w4_y];
            end
        end
        
        %% # 获取形函数信息
        function info = get_info(obj)
            info = struct();
            info.type_name = Standard_ShapeFunction.TYPE_NAME;
            info.support_nodes = Standard_ShapeFunction.SUPPORT_NODES;
            info.description = '标准线性形函数 (4节点支持)';
            info.order = 'linear';
            info.continuity = 'C0';
        end
    end
end