% LEM对比分析类
% 实现MPM与LEM（极限平衡法）结果的对比分析
% 基于Bishop和Morgenstern的LEM结果
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月10日
% ================================================================

classdef LEM_Comparison
    %% # LEM对比分析类 - MPM与LEM结果对比
    
    methods (Static)
        %% # 获取LEM参考结果
        function lem_results = get_lem_reference_results()
            % get_lem_reference_results - 获取LEM参考结果
            %
            % 输出参数:
            %   lem_results - LEM结果结构体
            
            % 基于Bishop和Morgenstern (1960) 的LEM结果
            % 对于给定的边坡参数，LEM计算的安全系数为1.38
            
            lem_results.FOS = 1.38;  % Bishop和Morgenstern的LEM结果
            lem_results.method = 'Bishop and Morgenstern (1960)';
            lem_results.notes = '基于简化Bishop法的LEM计算结果';
        end
        
        %% # 对比MPM与LEM结果
        function comparison_results = compare_mpm_lem(mpm_results, lem_results)
            % compare_mpm_lem - 对比MPM与LEM结果
            %
            % 输入参数:
            %   mpm_results - MPM分析结果结构体
            %   lem_results - LEM参考结果结构体
            %
            % 输出参数:
            %   comparison_results - 对比结果结构体
            
            fprintf('=== MPM与LEM结果对比 ===\n');
            
            % 提取MPM安全系数
            mpm_FOS = mpm_results.FOS;
            lem_FOS = lem_results.FOS;
            
            % 计算相对误差
            relative_error = abs(mpm_FOS - lem_FOS) / lem_FOS * 100;
            
            % 构建对比结果
            comparison_results.mpm_FOS = mpm_FOS;
            comparison_results.lem_FOS = lem_FOS;
            comparison_results.relative_error = relative_error;
            comparison_results.agreement_level = LEM_Comparison.get_agreement_level(relative_error);
            
            % 显示对比结果
            fprintf('MPM安全系数: %.3f\n', mpm_FOS);
            fprintf('LEM安全系数: %.3f\n', lem_FOS);
            fprintf('相对误差: %.2f%%\n', relative_error);
            fprintf('一致性等级: %s\n', comparison_results.agreement_level);
            
            % 判断验证结果
            if relative_error <= 5.0
                fprintf('✅ 验证通过: MPM与LEM结果高度一致\n');
            elseif relative_error <= 10.0
                fprintf('⚠️ 验证警告: MPM与LEM结果基本一致\n');
            else
                fprintf('❌ 验证失败: MPM与LEM结果差异较大\n');
            end
        end
        
        %% # 获取一致性等级
        function agreement_level = get_agreement_level(relative_error)
            % get_agreement_level - 根据相对误差获取一致性等级
            %
            % 输入参数:
            %   relative_error - 相对误差百分比
            %
            % 输出参数:
            %   agreement_level - 一致性等级描述
            
            if relative_error <= 2.0
                agreement_level = '优秀';
            elseif relative_error <= 5.0
                agreement_level = '良好';
            elseif relative_error <= 10.0
                agreement_level = '一般';
            else
                agreement_level = '较差';
            end
        end
        
        %% # 绘制对比图
        function plot_comparison(mpm_results, lem_results, comparison_results)
            % plot_comparison - 绘制MPM与LEM对比图
            %
            % 输入参数:
            %   mpm_results - MPM分析结果
            %   lem_results - LEM参考结果
            %   comparison_results - 对比结果
            
            figure('Position', [100, 100, 1000, 800]);
            
            % 子图1: 安全系数对比
            subplot(2,2,1);
            methods = {'MPM', 'LEM'};
            fos_values = [mpm_results.FOS, lem_results.FOS];
            bar(fos_values, 'FaceColor', [0.2, 0.6, 0.8]);
            set(gca, 'XTickLabel', methods);
            ylabel('安全系数 FOS');
            title('安全系数对比');
            grid on;
            
            % 添加数值标签
            for i = 1:length(fos_values)
                text(i, fos_values(i) + 0.02, sprintf('%.3f', fos_values(i)), ...
                    'HorizontalAlignment', 'center', 'FontWeight', 'bold');
            end
            
            % 子图2: SRF vs 无量纲位移 (与LEM参考值对比)
            subplot(2,2,2);
            plot(mpm_results.results.SRF, mpm_results.results.dimensionless_displacement, ...
                'b-o', 'LineWidth', 2, 'MarkerSize', 4, 'DisplayName', 'MPM结果');
            hold on;
            
            % 标记LEM安全系数位置
            plot([lem_results.FOS, lem_results.FOS], [0, max(mpm_results.results.dimensionless_displacement)], ...
                'r--', 'LineWidth', 2, 'DisplayName', sprintf('LEM FOS=%.2f', lem_results.FOS));
            
            % 标记MPM安全系数位置
            mpm_fos_idx = find(mpm_results.results.SRF >= mpm_results.FOS, 1);
            if ~isempty(mpm_fos_idx)
                plot(mpm_results.FOS, mpm_results.results.dimensionless_displacement(mpm_fos_idx), ...
                    'gs', 'MarkerSize', 8, 'LineWidth', 2, 'DisplayName', sprintf('MPM FOS=%.2f', mpm_results.FOS));
            end
            
            xlabel('强度折减系数 SRF');
            ylabel('无量纲位移 Eδ_{max}/(γH²)');
            title('SRF vs 无量纲位移');
            legend('Location', 'northwest');
            grid on;
            
            % 子图3: 收敛状态分析
            subplot(2,2,3);
            convergent_SRF = mpm_results.results.SRF(mpm_results.results.converged);
            non_convergent_SRF = mpm_results.results.SRF(~mpm_results.results.converged);
            
            if ~isempty(convergent_SRF)
                scatter(convergent_SRF, zeros(size(convergent_SRF)), 50, 'g', 'filled', ...
                    'DisplayName', '收敛');
                hold on;
            end
            
            if ~isempty(non_convergent_SRF)
                scatter(non_convergent_SRF, zeros(size(non_convergent_SRF)), 50, 'r', 'filled', ...
                    'DisplayName', '不收敛');
            end
            
            % 标记安全系数
            plot([lem_results.FOS, lem_results.FOS], [-0.5, 0.5], 'r--', 'LineWidth', 2, ...
                'DisplayName', sprintf('LEM FOS=%.2f', lem_results.FOS));
            plot([mpm_results.FOS, mpm_results.FOS], [-0.5, 0.5], 'b--', 'LineWidth', 2, ...
                'DisplayName', sprintf('MPM FOS=%.2f', mpm_results.FOS));
            
            ylim([-1, 1]);
            xlabel('强度折减系数 SRF');
            ylabel('收敛状态');
            title('收敛状态分析');
            legend('Location', 'best');
            grid on;
            
            % 子图4: 误差分析
            subplot(2,2,4);
            error_data = comparison_results.relative_error;
            bar(1, error_data, 'FaceColor', [0.8, 0.2, 0.2]);
            ylabel('相对误差 (%)');
            title('相对误差分析');
            set(gca, 'XTickLabel', {'MPM vs LEM'});
            grid on;
            
            % 添加误差阈值线
            hold on;
            plot([0.5, 1.5], [5, 5], 'g--', 'LineWidth', 2, 'DisplayName', '5%阈值');
            plot([0.5, 1.5], [10, 10], 'y--', 'LineWidth', 2, 'DisplayName', '10%阈值');
            
            % 添加数值标签
            text(1, error_data + 1, sprintf('%.2f%%', error_data), ...
                'HorizontalAlignment', 'center', 'FontWeight', 'bold');
            
            legend('Location', 'northeast');
            
            sgtitle(sprintf('边坡稳定性分析验证 - MPM vs LEM (相对误差: %.2f%%)', error_data));
        end
        
        %% # 生成验证报告
        function generate_validation_report(mpm_results, lem_results, comparison_results, output_dir)
            % generate_validation_report - 生成验证报告
            %
            % 输入参数:
            %   mpm_results - MPM分析结果
            %   lem_results - LEM参考结果
            %   comparison_results - 对比结果
            %   output_dir - 输出目录
            
            report_filename = fullfile(output_dir, 'validation_report.txt');
            fid = fopen(report_filename, 'w');
            
            if fid == -1
                error('无法创建验证报告文件: %s', report_filename);
            end
            
            % 写入报告头部
            fprintf(fid, '=== 边坡稳定性分析验证报告 ===\n');
            fprintf(fid, '生成时间: %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
            fprintf(fid, '验证方法: MPM vs LEM (极限平衡法)\n\n');
            
            % 边坡参数
            fprintf(fid, '1. 边坡参数:\n');
            fprintf(fid, '   几何形状: 逆时针多边形 (6个控制点)\n');
            fprintf(fid, '   边坡高度: 10 m\n');
            fprintf(fid, '   坡度: 26.57°\n\n');
            
            % 材料参数
            fprintf(fid, '2. 材料参数:\n');
            fprintf(fid, '   重度 γ: 20 kN/m³\n');
            fprintf(fid, '   杨氏模量 E: 100,000 kPa\n');
            fprintf(fid, '   泊松比 ν: 0.3\n');
            fprintf(fid, '   内摩擦角 φ: 20°\n');
            fprintf(fid, '   粘聚力 c: 10 kPa\n');
            fprintf(fid, '   剪胀角 ψ: 0°\n\n');
            
            % 分析方法
            fprintf(fid, '3. 分析方法:\n');
            fprintf(fid, '   MPM方法: 强度折减法 (SRF)\n');
            fprintf(fid, '   LEM方法: %s\n', lem_results.method);
            fprintf(fid, '   网格大小: 1.0 m × 1.0 m\n');
            fprintf(fid, '   每单元质点数: 36\n\n');
            
            % 结果对比
            fprintf(fid, '4. 结果对比:\n');
            fprintf(fid, '   MPM安全系数: %.3f\n', mpm_results.FOS);
            fprintf(fid, '   LEM安全系数: %.3f\n', lem_results.FOS);
            fprintf(fid, '   相对误差: %.2f%%\n', comparison_results.relative_error);
            fprintf(fid, '   一致性等级: %s\n\n', comparison_results.agreement_level);
            
            % 验证结论
            fprintf(fid, '5. 验证结论:\n');
            if comparison_results.relative_error <= 5.0
                fprintf(fid, '   ✅ 验证通过: MPM与LEM结果高度一致\n');
                fprintf(fid, '   说明MPM方法在边坡稳定性分析中具有可靠的准确性\n');
            elseif comparison_results.relative_error <= 10.0
                fprintf(fid, '   ⚠️ 验证警告: MPM与LEM结果基本一致\n');
                fprintf(fid, '   MPM方法在工程应用中可以接受\n');
            else
                fprintf(fid, '   ❌ 验证失败: MPM与LEM结果差异较大\n');
                fprintf(fid, '   需要进一步检查MPM模型设置和参数\n');
            end
            
            % 关闭文件
            fclose(fid);
            fprintf('验证报告已生成: %s\n', report_filename);
        end
    end
end