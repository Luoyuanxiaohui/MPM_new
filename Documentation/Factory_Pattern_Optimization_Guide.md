
# 工厂模式优化指南

## 概述

本指南详细介绍了MPM项目中工厂模式的设计原理、实现方法和优化策略。工厂模式是项目的核心架构，提供了统一的组件创建和管理机制。

## 工厂模式架构

### 设计原理

工厂模式在MPM项目中的应用基于以下设计原则：

1. **统一接口**: 所有工厂类提供相同的创建方法
2. **类型安全**: 运行时类型验证和错误处理
3. **可扩展性**: 易于添加新的组件类型
4. **松耦合**: 组件创建与使用分离

### 工厂基类

```matlab
classdef FactoryBase < handle
    % FactoryBase - 工厂模式基类
    %
    % 所有工厂类必须继承此类并实现抽象方法
    %
    % 参考文献:
    % - Gamma, E., et al. (1994). Design Patterns: Elements of Reusable Object-Oriented Software
    % - Freeman, E., et al. (2004). Head First Design Patterns
    
    methods (Static, Abstract)
        obj = create(type, varargin)
        % create - 创建指定类型的对象
        %
        % 输入参数:
        %   type - 类型标识符
        %   varargin - 创建参数
        %
        % 输出参数:
        %   obj - 创建的对象
        
        is_valid = is_type_supported(type)
        % is_type_supported - 验证类型是否支持
        %
        % 输入参数:
        %   type - 类型标识符
        %
        % 输出参数:
        %   is_valid - 布尔值，表示类型是否支持
        
        types = get_supported_types()
        % get_supported_types - 获取支持的类型列表
        %
        % 输出参数:
        %   types - 支持的类型列表
        
        info = get_type_info(type)
        % get_type_info - 获取类型详细信息
        %
        % 输入参数:
        %   type - 类型标识符
        %
        % 输出参数:
        %   info - 类型信息结构体
    end
    
    methods (Static)
        function validate_type(factory_name, type, supported_types)
            % validate_type - 验证类型是否支持
            %
            % 输入参数:
            %   factory_name - 工厂名称
            %   type - 类型标识符
            %   supported_types - 支持的类型列表
            
            if ~ismember(type, supported_types)
                FactoryError.throw_unsupported_type(factory_name, type, supported_types);
            end
        end
    end
end
```

## 现有工厂实现

### 1. 求解器工厂

```matlab
classdef Solver_Factory < FactoryBase
    % Solver_Factory - 求解器工厂类
    %
    % 负责创建不同类型的MPM求解器
    %
    % 参考文献:
    % - Sulsky, D., et al. (1994). A particle method for history-dependent materials
    % - Bardenhagen, S. G., & Kober, E. M. (2004). The generalized interpolation material point method
    
    properties (Constant)
        EXPLICIT = 'explicit';      % 显式求解器
        IMPLICIT = 'implicit';      % 隐式求解器
        SEMI_IMPLICIT = 'semi_implicit'; % 半隐式求解器
    end
    
    methods (Static)
        function obj = create(type, config)
            % create - 创建求解器对象
            %
            % 输入参数:
            %   type - 求解器类型
            %   config - 配置参数
            %
            % 输出参数:
            %   obj - 求解器对象
            
            % 验证类型
            Solver_Factory.validate_type('Solver_Factory', type, Solver_Factory.get_supported_types());
            
            switch type
                case Solver_Factory.EXPLICIT
                    obj = MPM_Explicit_Solver_2D(config);
                case Solver_Factory.IMPLICIT
                    % 隐式求解器实现
                    obj = MPM_Implicit_Solver_2D(config);
                case Solver_Factory.SEMI_IMPLICIT
                    % 半隐式求解器实现
                    obj = MPM_SemiImplicit_Solver_2D(config);
                otherwise
                    FactoryError.throw_unsupported_type('Solver_Factory', type);
            end
        end
        
        function is_valid = is_type_supported(type)
            is_valid = ismember(type, Solver_Factory.get_supported_types());
        end
        
        function types = get_supported_types()
            types = {Solver_Factory.EXPLICIT, Solver_Factory.IMPLICIT, Solver_Factory.SEMI_IMPLICIT};
        end
        
        function info = get_type_info(type)
            switch type
                case Solver_Factory.EXPLICIT
                    info = struct(...
                        'name', '显式求解器', ...
                        'description', '基于中心差分法的显式时间积分', ...
                        'stability', '条件稳定', ...
                        'applications', {'动态问题', '冲击问题'} ...
                    );
                case Solver_Factory.IMPLICIT
                    info = struct(...
                        'name', '隐式求解器', ...
                        'description', '基于Newmark法的隐式时间积分', ...
                        'stability', '无条件稳定', ...
                        'applications', {'准静态问题', '接触问题'} ...
                    );
                case Solver_Factory.SEMI_IMPLICIT
                    info = struct(...
                        'name', '半隐式求解器', ...
                        'description', '结合显式和隐式方法的混合求解器', ...
                        'stability', '条件稳定', ...
                        'applications', {'多物理场问题', '大变形问题'} ...
                    );
                otherwise
                    info = struct();
            end
        end
    end
end
```

### 2. 形函数工厂

```matlab
classdef ShapeFunction_Factory < FactoryBase
    % ShapeFunction_Factory - 形函数工厂类
    %
    % 负责创建不同类型的形函数
    %
    % 参考文献:
    % - Bardenhagen, S. G., & Kober, E. M. (2004). The generalized interpolation material point method
    % - Steffen, M., et al. (2008). A convected particle domain interpolation technique
    % - Xie, Z. Q., et al. (2023). B-spline material point method for large deformation problems
    
    properties (Constant)
        STANDARD = 'standard';              % 标准形函数
        GIMP = 'gimp';                      % GIMP形函数
        BSPLINE_LINEAR = 'bspline_linear';  % B样条线性形函数
        BSPLINE_QUADRATIC = 'bspline_quadratic'; % B样条二次形函数
    end
    
    methods (Static)
        function obj = create(type, varargin)
            % create - 创建形函数对象
            %
            % 输入参数:
            %   type - 形函数类型
            %   varargin - 创建参数
            %
            % 输出参数:
            %   obj - 形函数对象
            
            ShapeFunction_Factory.validate_type('ShapeFunction_Factory', type, ShapeFunction_Factory.get_supported_types());
            
            switch type
                case ShapeFunction_Factory.STANDARD
                    obj = Standard_ShapeFunction();
                case ShapeFunction_Factory.GIMP
                    obj = GIMP_ShapeFunction();
                case ShapeFunction_Factory.BSPLINE_LINEAR
                    obj = BsplineLinear_ShapeFunction();
                case ShapeFunction_Factory.BSPLINE_QUADRATIC
                    obj = BsplineQuadratic_ShapeFunction();
                otherwise
                    FactoryError.throw_unsupported_type('ShapeFunction_Factory', type);
            end
        end
        
        function is_valid = is_type_supported(type)
            is_valid = ismember(type, ShapeFunction_Factory.get_supported_types());
        end
        
        function types = get_supported_types()
            types = {...
                ShapeFunction_Factory.STANDARD, ...
                ShapeFunction_Factory.GIMP, ...
                ShapeFunction_Factory.BSPLINE_LINEAR, ...
                ShapeFunction_Factory.BSPLINE_QUADRATIC ...
            };
        end
        
        function info = get_type_info(type)
            switch type
                case ShapeFunction_Factory.STANDARD
                    info = struct(...
                        'name', '标准形函数', ...
                        'description', '传统的MPM形函数，C0连续', ...
                        'continuity', 'C0', ...
                        'applications', {'标准MPM计算'} ...
                    );
                case ShapeFunction_Factory.GIMP
                    info = struct(...
                        'name', 'GIMP形函数', ...
                        'description', '广义插值材料点法形函数，减少网格穿越', ...
                        'continuity', 'C0', ...
                        'applications', {'大变形问题', '网格穿越敏感问题'} ...
                    );
                case ShapeFunction_Factory.BSPLINE_LINEAR
                    info = struct(...
                        'name', 'B样条线性形函数', ...
                        'description', '基于B样条的线性形函数，C1连续', ...
                        'continuity', 'C1', ...
                        'applications', {'需要高阶连续性的问题'} ...
                    );
                case ShapeFunction_Factory.BSPLINE_QUADRATIC
                    info = struct(...
                        'name', 'B样条二次形函数', ...
                        'description', '基于B样条的二次形函数，C2连续', ...
                        'continuity', 'C2', ...
                        'applications', {'高精度计算', '光滑应力场'} ...
                    );
                otherwise
                    info = struct();
            end
        end
    end
end
```

### 3. 映射工厂

```matlab
classdef Mapping_Factory < FactoryBase
    % Mapping_Factory - 映射工厂类
    %
    % 负责创建不同类型的质点-网格映射方法
    %
    % 参考文献:
    % - Jiang, C., et al. (2015). The affine particle-in-cell method
    % - Fu, L., et al. (2017). A hybrid material point method for simulating granular materials
    
    properties (Constant)
        STANDARD = 'standard';  % 标准映射
        APIC = 'apic';          % 仿射粒子网格方法
        FLIP = 'flip';          % FLIP方法
        PIC = 'pic';            % PIC方法
    end
    
    methods (Static)
        function obj = create(type, varargin)
            % create - 创建映射对象
            %
            % 输入参数:
            %   type - 映射类型
            %   varargin - 创建参数
            %
            % 输出参数:
            %   obj - 映射对象
            
            Mapping_Factory.validate_type('Mapping_Factory', type, Mapping_Factory.get_supported_types());
            
            switch type
                case Mapping_Factory.STANDARD
                    obj = Standard_Mapping();
                case Mapping_Factory.APIC
                    obj = APIC_Mapping();
                case Mapping_Factory.FLIP
                    obj = FLIP_Mapping();
                case Mapping_Factory.PIC
                    obj = PIC_Mapping();
                otherwise
                    FactoryError.throw_unsupported_type('Mapping_Factory', type);
            end
        end
        
        function is_valid = is_type_supported(type)
            is_valid = ismember(type, Mapping_Factory.get_supported_types());
        end
        
        function types = get_supported_types()
            types = {...
                Mapping_Factory.STANDARD, ...
                Mapping_Factory.APIC, ...
                Mapping_Factory.FLIP, ...
                Mapping_Factory.PIC ...
            };
        end
        
        function info = get_type_info(type)
            switch type
                case Mapping_Factory.STANDARD
                    info = struct(...
                        'name', '标准映射', ...
                        'description', '传统的MPM映射方法', ...
                        'conservation', '动量守恒', ...
                        'applications', {'标准MPM计算'} ...
                    );
                case Mapping_Factory.APIC
                    info = struct(...
                        'name', 'APIC映射', ...
                        'description', '仿射粒子网格方法，保持角动量守恒', ...
                        'conservation', '动量和角动量守恒', ...
                        'applications', {'旋转问题', '角动量敏感问题'} ...
                    );
                case Mapping_Factory.FLIP
                    info = struct(...
                        'name', 'FLIP映射', ...
                        'description', '流体隐式粒子方法，减少数值耗散', ...
                        'conservation', '动量守恒', ...
                        'applications', {'流体模拟', '低耗散要求'} ...
                    );
                case Mapping_Factory.PIC
                    info = struct(...
                        'name', 'PIC映射', ...
                        'description', '粒子网格方法，数值稳定', ...
                        'conservation', '动量守恒', ...
                        'applications', {'稳定性要求高的问题'} ...
                    );
                otherwise
                    info = struct();
            end
        end
    end
end
```

### 4. 材料模型工厂

```matlab
classdef Constitutive_Model_Factory < FactoryBase
    % Constitutive_Model_Factory - 材料模型工厂类
    %
    % 负责创建不同类型的本构模型
    %
    % 参考文献:
    % - Simo, J. C., & Hughes, T. J. R. (1998). Computational Inelasticity
    % - Borja, R. I. (2013). Plasticity: Modeling & Computation
    
    properties (Constant)
        ELASTIC = 'elastic';            % 弹性模型
        MOHR_COULOMB = 'mohrcoulomb';   % Mohr-Coulomb模型
        DRUCKER_PRAGER = 'druckerprager'; % Drucker-Prager模型
        CAM_CLAY = 'camclay';           % Cam-Clay模型
    end
    
    methods (Static)
        function obj = create(type, parameters)
            % create - 创建材料模型对象
            %
            % 输入参数:
            %   type - 材料模型类型
            %   parameters - 材料参数
            %
            % 输出参数:
            %   obj - 材料模型对象
            
            Constitutive_Model_Factory.validate_type('Constitutive_Model_Factory', type, Constitutive_Model_Factory.get_supported_types());
            
            switch type
                case Constitutive_Model_Factory.ELASTIC
                    obj = Elastic_Model(parameters);
                case Constitutive_Model_Factory.MOHR_COULOMB
                    obj = MohrCoulomb_Model(parameters);
                case Constitutive_Model_Factory.DRUCKER_PRAGER
                    obj = DruckerPrager_Model(parameters);
                case Constitutive_Model_Factory.CAM_CLAY
                    obj = CamClay_Model(parameters);
                otherwise
                    FactoryError.throw_unsupported_type('Constitutive_Model_Factory', type);
            end
        end
        
        function is_valid = is_type_supported(type)
            is_valid = ismember(type, Constitutive_Model_Factory.get_supported_types());
        end
        
        function types = get_supported_types()
            types = {...
                Constitutive_Model_Factory.ELASTIC, ...
                Constitutive_Model_Factory.MOHR_COULOMB, ...
                Constitutive_Model_Factory.DRUCKER_PRAGER, ...
                Constitutive_Model_Factory.CAM_CLAY ...
            };
        end
        
        function info = get_type_info(type)
            switch type
                case Constitutive_Model_Factory.ELASTIC
                    info = struct(...
                        'name', '弹性模型', ...
                        'description', '线弹性本构关系', ...
                        'parameters', {'杨氏模量', '泊松比'}, ...
                        'applications', {'小变形问题', '线性材料'} ...
                    );
                case Constitutive_Model_Factory.MOHR_COULOMB
                    info = struct(...
                        'name', 'Mohr-Coulomb模型', ...
                        'description', '基于Mohr-Coulomb屈服准则的弹塑性模型', ...
                        'parameters', {'内摩擦角', '粘聚力', '剪胀角'}, ...
                        'applications', {'岩土材料', '颗粒材料'} ...
                    );
                case Constitutive_Model_Factory.DRUCKER_PRAGER
                    info = struct(...
                        'name', 'Drucker-Prager模型', ...
                        'description', '基于Drucker-Prager屈服准则的弹塑性模型', ...
                        'parameters', {'摩擦系数', '粘聚力'}, ...
                        'applications', {'混凝土材料', '岩石材料'} ...
                    );
                case Constitutive_Model_Factory.CAM_CLAY
                    info = struct(...
                        'name', 'Cam-Clay模型', ...
                        'description', '临界状态土力学模型', ...
                        'parameters', {'临界状态线斜率', '正常固结线斜率'}, ...
                        'applications', {'粘土材料', '正常固结土'} ...
                    );
                otherwise
                    info = struct();
            end
        end
    end
end
```

### 5. 输出管理器工厂

```matlab
classdef OutputManagerFactory < FactoryBase
    % OutputManagerFactory - 输出管理器工厂类
    %
    % 负责创建不同类型的输出管理器
    %
    % 参考文献:
    % - The HDF Group. (2025). Hierarchical Data Format, version 5
    % - Schroeder, W., et al. (2006). The Visualization Toolkit
    
    properties (Constant)
        HDF5 = 'hdf5';      % HDF5格式输出
        VTK = 'vtk';        % VTK格式输出
        JSON = 'json';      % JSON格式输出
        MAT = 'mat';        % MAT格式输出
    end
    
    methods (Static)
        function obj = create(type, output_dir, config)
            % create - 创建输出管理器对象
            %
            % 输入参数:
            %   type - 输出类型
            %   output_dir - 输出目录
            %   config - 配置参数
            %
            % 输出参数:
            %   obj - 输出管理器对象
            
            OutputManagerFactory.validate_type