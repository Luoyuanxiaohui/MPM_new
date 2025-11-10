
% Mohr-Coulomb本构模型类
% 基于参考代码MohrCoulomb_Mex_2D.m的完整实现
% 使用简化的Mohr-Coulomb屈服函数和完整的区域划分算法
%
% 参考代码的简化Mohr-Coulomb屈服函数:
%   f = k*σ₁ - σ₃ - comp = 0
% 其中:
%   k = (1+sinφ)/(1-sinφ)  [摩擦参数]
%   comp = 2c√k            [单轴抗压强度]
%   m = (1+sinψ)/(1-sinψ)  [剪胀参数]
%
% 应力返回映射算法 (完整的区域划分):
%   区域1: 主应力空间返回映射
%   区域2: 线1返回映射 (σ₁ = σ₂)
%   区域3: 线2返回映射 (σ₂ = σ₃)  
%   区域4: 顶点返回映射
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月10日
% ================================================================
classdef MohrCoulomb_Model < Constitutive_Model_Base
    %% # Mohr-Coulomb本构模型 - Mohr-Coulomb材料应力计算
    properties (SetAccess = protected)
        model_name = 'MohrCoulomb';
        model_type = 2;
    end

    methods
        %% # 计算应力（返回应力、塑性应变增量、弹性应变增量）
        function [stress, plastic_strain_increment, elastic_strain_increment] = compute_stress(obj, strain, deformation_gradient, material_params)
            % Mohr-Coulomb本构模型 - 计算柯西应力
            % 完全按照参考代码实现4分量应力应变格式
            % 输入:
            %   strain: 应变张量 [ε_xx, ε_yy, ε_xy, ε_z] (4分量)
            %   deformation_gradient: 变形梯度 [F11, F12, F21, F22]
            %   material_params: 材料参数 [E, nu, phi, dia, coh]
            %   注意: 参考代码有6个参数 [mat_ID, E, nu, phi, dia, coh]，但我们使用5个参数
            % 输出:
            %   stress: 柯西应力 [σ_xx, σ_yy, σ_z, σ_xy] (4分量)
            %   plastic_strain_increment: 塑性应变增量 [Δε_p_xx, Δε_p_yy, Δε_p_xy, Δε_p_z] (4分量)
            %   elastic_strain_increment: 弹性应变增量 [Δε_e_xx, Δε_e_yy, Δε_e_xy, Δε_e_z] (4分量)

            % 验证参数
            obj.validate_parameters(material_params);

            % 提取材料参数
            % 参考代码: [mat_ID, E, nu, phi, dia, coh] - 6个参数
            % 我们的实现: [E, nu, phi, dia, coh] - 5个参数
            E = material_params(1);
            nu = material_params(2);
            phi = material_params(3);  % 内摩擦角 (度)
            dia = material_params(4);  % 剪胀角 (度)
            coh = material_params(5);  % 粘聚力

            % 计算弹性常数（平面应变）
            [lambda, mu] = obj.compute_elastic_constants(E, nu);

            % 计算弹性应力预测
            epsilon_xx = strain(1);
            epsilon_yy = strain(2);
            epsilon_xy = strain(3);
            epsilon_z = strain(4);  % 平面应变假设：ε_z = 0

            % 弹性应力预测 (4分量)
            sigma_xx_pred = lambda * (epsilon_xx + epsilon_yy + epsilon_z) + 2 * mu * epsilon_xx;
            sigma_yy_pred = lambda * (epsilon_xx + epsilon_yy + epsilon_z) + 2 * mu * epsilon_yy;
            sigma_z_pred = lambda * (epsilon_xx + epsilon_yy + epsilon_z) + 2 * mu * epsilon_z;
            sigma_xy_pred = 2 * mu * epsilon_xy;

            stress_pred = [sigma_xx_pred, sigma_yy_pred, sigma_z_pred, sigma_xy_pred];

            % 调用应力返回映射 (MohrCoulombStressReturn内部会检查屈服条件)
            % 注意：这里我们使用零应变增量，因为stress_pred已经是基于总应变的弹性预测应力
            [stress, plastic_strain_increment, elastic_strain_increment] = obj.stress_return_mapping(stress_pred, material_params, [0, 0, 0, 0]);
        end

        %% # 应力返回映射（返回应力、塑性应变增量、弹性应变增量）
        function [stress_corrected, plastic_strain_increment, elastic_strain_increment] = stress_return_mapping(obj, stress_pred, material_params, strain_increment)
            % 应力返回映射 - 基于参考代码的完整区域划分算法
            % 使用简化的Mohr-Coulomb屈服函数: f = k*σ₁ - σ₃ - comp
            %
            % 算法步骤 (与参考代码一致):
            %   1. 计算塑性参数: k, comp, m
            %   2. 计算弹性预测应力
            %   3. 检查屈服条件
            %   4. 根据区域划分进行应力返回映射
            %
            % 输入:
            %   stress_pred: 弹性预测应力 [σ_xx, σ_yy, σ_z, σ_xy] (4分量)
            %   material_params: 材料参数 [E, nu, phi, dia, coh]
            %   strain_increment: 总应变增量 [Δε_xx, Δε_yy, Δε_xy, Δε_z] (4分量)
            %   注意: 参考代码有6个参数 [mat_ID, E, nu, phi, dia, coh]，但我们使用5个参数
            % 输出:
            %   stress_corrected: 修正后的应力 [σ_xx, σ_yy, σ_z, σ_xy] (4分量)
            %   plastic_strain_increment: 塑性应变增量 [Δε_p_xx, Δε_p_yy, Δε_p_xy, Δε_p_z] (4分量)
            %   elastic_strain_increment: 弹性应变增量 [Δε_e_xx, Δε_e_yy, Δε_e_xy, Δε_e_z] (4分量)

            % 提取材料参数
            % 参考代码: [mat_ID, E, nu, phi, dia, coh] - 6个参数
            % 我们的实现: [E, nu, phi, dia, coh] - 5个参数
            E = material_params(1);
            nu = material_params(2);
            phi = material_params(3);
            dia = material_params(4);
            coh = material_params(5);

            % 计算塑性参数 (与参考代码一致)
            plast_par = zeros(1,3);
            plast_par(1) = (1.0 + sind(phi)) / (1.0 - sind(phi));  % 摩擦参数 k
            plast_par(2) = 2.0 * coh * sqrt(plast_par(1));          % 单轴抗压强度 comp
            plast_par(3) = (1.0 + sind(dia)) / (1.0 - sind(dia));  % 剪胀参数 m

            % 计算弹性矩阵
            [D, Dinv] = obj.DlinElas(E, nu);

            % 应力已经是4分量格式: [σ_xx, σ_yy, σ_z, σ_xy]
            stress_ref = stress_pred;
            
            % 计算弹性预测应力 (使用总应变增量)
            % 弹性预测应力: σ_predict = σ_ref + D * Δε
            if nargin < 4 || isempty(strain_increment)
                % 如果没有提供应变增量，使用零值（向后兼容）
                strain_increment = [0, 0, 0, 0];
            end
            d_stress = strain_increment * D;
            sig_predict = stress_ref + d_stress;

            % 进行应力返回映射 (MohrCoulombStressReturn内部会检查屈服条件)
            sig_correct = obj.MohrCoulombStressReturn(sig_predict, plast_par, D);

            % 应力已经是4分量格式，直接返回
            stress_corrected = sig_correct;

            % 计算塑性应变增量和弹性应变增量（参考代码逻辑）
            % 塑性应变增量: d_plastic = (sig_predict - sig_correct) * Dinv
            plastic_strain_increment = (sig_predict - sig_correct) * Dinv;
            
            % 计算弹性应变增量
            % 弹性应变增量 = 总应变增量 - 塑性应变增量
            elastic_strain_increment = strain_increment - plastic_strain_increment;
        end

        %% # Mohr-Coulomb应力返回映射 (参考代码实现)
        function [sig_correct] = MohrCoulombStressReturn(obj, sig_predict, plast_par, D)
            % Mohr-Coulomb应力返回映射 - 参考代码实现
            % 使用完整的区域划分算法

            [sig_principle] = obj.PrinStressAna(sig_predict); % 主应力分析

            k = plast_par(1);
            comp = plast_par(2);
            f = k * sig_principle(1) - sig_principle(3) - comp; % 屈服函数

            if (f > 0.0)
                cases = 0;
                if (sig_predict(3) == sig_principle(1))
                    cases = 1;
                elseif (sig_predict(3) == sig_principle(2))
                    cases = 2;
                elseif (sig_predict(3) == sig_principle(3))
                    cases = 3;
                end
                SigP_up = obj.PrinRetMoCo(sig_principle, f, plast_par, D);
                psi = obj.PrinDirect(sig_predict);
                A = obj.TransMatrix(psi, cases);
                sig_correct = SigP_up * A;
            else
                sig_correct = sig_predict;
            end
        end

        %% # 主应力空间返回映射 (参考代码实现)
        function [SigP_up] = PrinRetMoCo(obj, sig_principle, f, PlasPar, Dfull)
            % 主应力空间返回映射 - 参考代码实现
            % 完整的区域划分算法

            eps = 1e-16;
            k = PlasPar(1);   % 摩擦参数
            m = PlasPar(3);   % 剪胀参数
            comp = PlasPar(2); % 单轴抗压强度
            apex = comp / (k - 1 + eps); % 顶点应力坐标

            D = Dfull(1:3, 1:3); % 与法向应力相关的部分

            den = k * (D(1,1) * m - D(1,3)) - D(3,1) * m + D(3,3); % 分母 a'*D*b
            Rp = zeros(1, 3);
            Rp(1) = (D(1,1) * m - D(1,3)) / den;
            Rp(2) = (D(2,1) * m - D(2,3)) / den;
            Rp(3) = (D(3,1) * m - D(3,3)) / den;

            SigPapex = sig_principle - apex; % 从预测应力到顶点的向量

            % 区域I和II的边界平面
            NI_II = zeros(1, 3);
            NI_II(1) = Rp(2) * k - Rp(3);
            NI_II(2) = Rp(3) - Rp(1) * k;
            NI_II(3) = Rp(1) - Rp(2);

            pI_II = NI_II(1) * SigPapex(1) + NI_II(2) * SigPapex(2) + NI_II(3) * SigPapex(3);

            % 区域I和III的边界平面
            NI_III = zeros(1, 3);
            NI_III(1) = Rp(2) * k - Rp(3) * k;
            NI_III(2) = Rp(3) - Rp(1) * k;
            NI_III(3) = Rp(1) * k - Rp(2);

            pI_III = NI_III(1) * SigPapex(1) + NI_III(2) * SigPapex(2) + NI_III(3) * SigPapex(3);

            % 区域II的辅助参数
            den = k * (D(2,2) * m - D(2,3)) - D(3,2) * m + D(3,3);
            Rp2 = zeros(1, 3);
            Rp2(1) = (D(1,2) * m - D(1,3)) / den;
            Rp2(2) = (D(2,2) * m - D(2,3)) / den;
            Rp2(3) = (D(3,2) * m - D(3,3)) / den;

            N2 = zeros(1, 3);
            N2(1) = Rp(2) * Rp2(3) - Rp(3) * Rp2(2);
            N2(2) = Rp(3) * Rp2(1) - Rp(1) * Rp2(3);
            N2(3) = Rp(1) * Rp2(2) - Rp(2) * Rp2(1);

            den_t = N2(1) + N2(2) + k * N2(3);
            t1 = (N2(1) * SigPapex(1) + N2(2) * SigPapex(2) + N2(3) * SigPapex(3)) / den_t;

            % 区域III的辅助参数
            den = k * (D(1,1) * m - D(1,2)) - D(2,1) * m + D(2,2);
            Rp3 = zeros(1, 3);
            Rp3(1) = (D(1,1) * m - D(1,2)) / den;
            Rp3(2) = (D(2,1) * m - D(2,2)) / den;
            Rp3(3) = (D(3,1) * m - D(3,2)) / den;

            N3 = zeros(1, 3);
            N3(1) = Rp(2) * Rp3(3) - Rp(3) * Rp3(2);
            N3(2) = Rp(3) * Rp3(1) - Rp(1) * Rp3(3);
            N3(3) = Rp(1) * Rp3(2) - Rp(2) * Rp3(1);

            den_t = N3(1) + k * N3(2) + k * N3(3);
            t2 = (N3(1) * (sig_principle(1) - apex) + N3(2) * (sig_principle(2) - apex) + N3(3) * (sig_principle(3) - apex)) / den_t;

            % 区域划分和应力返回
            SigP_up = zeros(1, 4);
            if (t1 > 0.0 && t2 > 0.0)
                % 区域4: 顶点返回
                SigP_up(1:3) = apex;
            elseif (pI_II < 0.0)
                % 区域2: 线1返回 (σ₁ = σ₂)
                SigP_up(1) = t1 + apex;
                SigP_up(2) = t1 + apex;
                SigP_up(3) = t1 * k + apex;
            elseif (pI_III <= 0.0)
                % 区域1: 主应力空间返回映射
                SigP_up(1) = sig_principle(1) - f * Rp(1);
                SigP_up(2) = sig_principle(2) - f * Rp(2);
                SigP_up(3) = sig_principle(3) - f * Rp(3);
            else
                % 区域3: 线2返回 (σ₂ = σ₃)
                SigP_up(1) = t2 + apex;
                SigP_up(2) = t2 * k + apex;
                SigP_up(3) = t2 * k + apex;
            end
        end

        %% # 主应力分析 (参考代码实现)
        function SigP = PrinStressAna(obj, Sigma)
            % 主应力分析 - 参考代码实现

            SigP = zeros(1, 3);
            sig_av = 0.5 * (Sigma(1) + Sigma(2));
            sig_hj = sqrt((0.5 * (Sigma(1) - Sigma(2)))^2 + Sigma(4)^2);
            SigP(1) = sig_av + sig_hj;
            SigP(2) = sig_av - sig_hj;
            SigP(3) = Sigma(3);

            if (Sigma(3) > SigP(1))
                SigP(3) = SigP(2);
                SigP(2) = SigP(1);
                SigP(1) = Sigma(3);
            elseif (Sigma(3) > SigP(2))
                SigP(3) = SigP(2);
                SigP(2) = Sigma(3);
            end
        end

        %% # 主应力方向 (参考代码实现)
        function psi = PrinDirect(obj, Sigma)
            % 主应力方向 - 参考代码实现

            if (Sigma(1) > Sigma(2) && Sigma(4) >= 0.0)
                psi = 0.5 * atan(2 * Sigma(4) / (Sigma(1) - Sigma(2)));
            elseif (Sigma(1) < Sigma(2) && Sigma(4) >= 0.0)
                psi = 0.5 * (pi - atan(2 * Sigma(4) / (Sigma(2) - Sigma(1))));
            elseif (Sigma(1) < Sigma(2) && Sigma(4) < 0.0)
                psi = 0.5 * (atan(-2 * Sigma(4) / (Sigma(2) - Sigma(1))) + pi);
            elseif (Sigma(1) > Sigma(2) && Sigma(4) < 0.0)
                psi = 0.5 * (2 * pi - atan(-2 * Sigma(4) / (Sigma(1) - Sigma(2))));
            elseif (Sigma(1) == Sigma(2) && Sigma(4) > 0.0)
                psi = 0.25 * pi;
            elseif (Sigma(1) == Sigma(2) && Sigma(4) < 0.0)
                psi = 0.75 * pi;
            elseif (Sigma(1) == Sigma(2) && Sigma(4) == 0.0)
                psi = 0.0;
            else
                psi = 0.0;
            end
        end

        %% # 转换矩阵 (参考代码实现)
        function A = TransMatrix(obj, psi, cases)
            % 转换矩阵 - 参考代码实现

            sin_psi = sin(psi(1,1));
            cos_psi = cos(psi(1,1));
            sin_psi2 = sin_psi^2;
            cos_psi2 = cos_psi^2;
            sin_2psi = sin(2.0 * psi(1,1));

            Asmall = zeros(3, 3);
            Asmall(1,1) = cos_psi2; Asmall(1,2) = sin_psi2;
            Asmall(2,1) = sin_psi2; Asmall(2,2) = cos_psi2;
            Asmall(3,1) = -sin_2psi; Asmall(3,2) = sin_2psi;

            Asmall(1,3) =  0.5 * sin_2psi;
            Asmall(2,3) = -0.5 * sin_2psi;
            Asmall(3,3) = cos_psi2 - sin_psi2;

            ExtP = zeros(4, 3);
            if (cases == 2)
                ExtP(1,1) = 1; ExtP(3,2) = 1; ExtP(4,3) = 1;
            elseif (cases == 1)
                ExtP(2,1) = 1; ExtP(3,2) = 1; ExtP(4,3) = 1;
            elseif (cases == 3)
                ExtP(1,1) = 1; ExtP(2,2) = 1; ExtP(4,3) = 1;
            end

            Ext = zeros(3, 4);
            Ext(1,1) = 1; Ext(2,2) = 1; Ext(3,4) = 1;
            Aint = Asmall * Ext;
            A = ExtP * Aint;
            A(cases, 3) = 1.0;
        end

        %% # 弹性矩阵计算 (参考代码实现)
        function [D, Dinv] = DlinElas(obj, E, nu)
            % 弹性矩阵计算 - 参考代码实现

            D = zeros(4, 4);
            Dinv = zeros(4, 4);
            D(1,1) = 1.0 - nu; D(1,2) = nu; D(1,3) = nu;
            D(2,1) = nu; D(2,2) = 1.0 - nu; D(2,3) = nu;
            D(3,1) = nu; D(3,2) = nu; D(3,3) = 1.0 - nu;
            D(4,4) = (1 - 2.0 * nu) / 2;
            D = E / ((1 + nu) * (1 - 2.0 * nu)) * D;

            Dinv(1,1) = 1.0; Dinv(1,2) = -nu; Dinv(1,3) = -nu;
            Dinv(2,1) = -nu; Dinv(2,2) = 1.0; Dinv(2,3) = -nu;
            Dinv(3,1) = -nu; Dinv(3,2) = -nu; Dinv(3,3) = 1.0;
            Dinv(4,4) = 2.0 * (1 + nu);
            Dinv = Dinv / E;
        end

        %% # 获取参数描述
        function param_descriptions = get_parameter_descriptions(obj)
            param_descriptions = {'E', 'nu', 'phi', 'dia', 'coh'};
        end

        %% # 计算弹性常数
        function [lambda, mu] = compute_elastic_constants(obj, E, nu)
            % 计算弹性常数（平面应变）
            lambda = E * nu / ((1 + nu) * (1 - 2 * nu));
            mu = E / (2 * (1 + nu));
        end

        %% # 计算应力增量
        function stress_increment = compute_stress_increment(obj, strain_increment, current_stress, material_params)
            % 计算应力增量 - 用于MPM求解器
            % 输入:
            %   strain_increment: 应变增量 [Δε_xx, Δε_yy, Δε_xy, Δε_z] (4分量)
            %   current_stress: 当前应力 [σ_xx, σ_yy, σ_z, σ_xy] (4分量)
            %   material_params: 材料参数 [E, nu, phi, dia, coh]
            %   注意: 参考代码有6个参数 [mat_ID, E, nu, phi, dia, coh]，但我们使用5个参数
            % 输出:
            %   stress_increment: 应力增量 [Δσ_xx, Δσ_yy, Δσ_z, Δσ_xy] (4分量)

            % 验证参数
            obj.validate_parameters(material_params);

            % 提取材料参数
            % 参考代码: [mat_ID, E, nu, phi, dia, coh] - 6个参数
            % 我们的实现: [E, nu, phi, dia, coh] - 5个参数
            E = material_params(1);
            nu = material_params(2);
            phi = material_params(3);
            dia = material_params(4);
            coh = material_params(5);

            % 计算弹性常数（平面应变）
            [lambda, mu] = obj.compute_elastic_constants(E, nu);

            % 计算弹性应力增量 (4分量格式)
            delta_epsilon_xx = strain_increment(1);
            delta_epsilon_yy = strain_increment(2);
            delta_epsilon_xy = strain_increment(3);
            delta_epsilon_z = strain_increment(4);  % 平面应变假设：Δε_z = 0

            % 弹性应力增量
            delta_sigma_xx = lambda * (delta_epsilon_xx + delta_epsilon_yy + delta_epsilon_z) + 2 * mu * delta_epsilon_xx;
            delta_sigma_yy = lambda * (delta_epsilon_xx + delta_epsilon_yy + delta_epsilon_z) + 2 * mu * delta_epsilon_yy;
            delta_sigma_z = lambda * (delta_epsilon_xx + delta_epsilon_yy + delta_epsilon_z) + 2 * mu * delta_epsilon_z;
            delta_sigma_xy = 2 * mu * delta_epsilon_xy;

            stress_increment = [delta_sigma_xx, delta_sigma_yy, delta_sigma_z, delta_sigma_xy];
        end
    end
end
