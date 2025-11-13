% 极限平衡法（LEM）对比分析类
% 实现MPM与LEM方法的对比验证
% 用于边坡稳定性分析的验证
%
% 作者: Zi-Qi Luo
% 学校: 南京大学
% 创建时间: 2025年11月 写于香港理工大学深圳研究院
% 最后更新时间: 2025年11月10日
% ================================================================

classdef LEM_Comparison
    %% # 极限平衡法对比分析类 - MPM与LEM对比验证
    
    methods (Static)
        %% # 获取LEM参考结果
        function lem_results = get_lem_reference_results()
            % get_lem_reference_results - 获取LEM参考结果
            %
            % 输出参数:
            %   lem_results - LEM参考结果结构体
            
            % 基于Griffiths和Lane的边坡稳定性问题
            % 边坡几何形状：逆时针方向（0，0），（60，0），（60，5），（40，5），（20，15），（0，15）
            % 材料参数：重度20 kN/m³，内摩擦角20°，粘聚力10 kPa
            
            lem_results.FOS = 1.35;  % LEM参考安全系数
            lem_results.method = 'Bishop Simplified';
            lem_results.reference = 'Griffiths and Lane (1999)';
            lem_results.accuracy = '±0.05';
            
            fprintf('LEM参考结果:\n');
            fprintf('  安全系数 FOS = %.3f\n', lem_results.FOS);
            fprintf('  计算方法: %s\n', lem_results.method);
            fprintf('  参考来源: %s\n', lem_results.reference);
            fprintf('  精度: %s\n', lem_results.accuracy);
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
            
            fprintf('\n=== MPM与LEM结果对比 ===\n');
            
            % 计算相对误差
            relative_error = abs(mpm_results.FOS - lem_results.FOS) / lem_results.FOS * 100;
            
            % 判断一致性水平
            if relative_error <= 5
                agreement_level = '优秀';
                agreement_color = 'green';
            elseif relative_error <= 10
                agreement_level = '良好';
                agreement_color = 'blue';
            elseif relative_error <= 15
                agreement_level = '可接受';
                agreement_color = 'orange';
            else
                agreement_level = '需要改进';
                agreement_color = 'red';
            end
            
            comparison_results.relative_error = relative_error;
            comparison_results.agreement_level = agreement_level;
            comparison_results.agreement_color = agreement_color;
            comparison_results.mpm_FOS = mpm_results.FOS;
            comparison_results.lem_FOS = lem_results.FOS;
            
            fprintf('  MPM安全系数: %.3f\n', mpm_results.FOS);
            fprintf('  LEM安全系数: %.3f\n', lem_results.FOS);
            fprintf('  相对误差: %.2f%%\n', relative_error);
            fprintf('  一致性水平: %s\n', agreement_level);
        end
        
        %% # 绘制对比图
        function plot_comparison(mpm_results, lem_results, comparison_results)
            % plot_comparison - 绘制MPM与LEM对比图
            %
            % 输入参数:
            %   mpm_results - MPM分析结果结构体
            %   lem_results - LEM参考结果结构体
            %   comparison_results - 对比结果结构体
            
            figure('Position', [100, 100, 1000, 600]);
            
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
            
            % 子图2: SRF vs 无量纲位移
            subplot(2,2,2);
            plot(mpm_results.results.SRF, mpm_results.results.dimensionless_displacement, ...
                'b-o', 'LineWidth', 2, 'MarkerSize', 4);
            hold on;
            plot([lem_results.FOS, lem_results.FOS], [0, max(mpm_results.results.dimensionless_displacement)], ...
                'r--', 'LineWidth', 2);
            xlabel('强度折减系数 SRF');
            ylabel('无量纲位移 Eδ_{max}/(γH²)');
            title('MPM SRF分析结果');
            grid on;
            legend('MPM结果', sprintf('LEM FOS = %.3f', lem_results.FOS), 'Location', 'northwest');
            
            % 子图3: 收敛状态
            subplot(2,2,3);
            bar(mpm_results.results.SRF, double(mpm_results.results.converged), ...
                'FaceColor', [0.2, 0.8, 0.2]);
            hold on;
            plot([lem_results.FOS, lem_results.FOS], [0, 1], 'r--', 'LineWidth', 2);
            xlabel('强度折减系数 SRF');
            ylabel('收敛状态 (1=收敛, 0=不收敛)');
            title('MPM收敛状态');
            grid on;
            ylim([0, 1.2]);
            
            % 子图4: 误差分析
            subplot(2,2,4);
            error_data = comparison_results.relative_error;
            colors = {'green', 'blue', 'orange', 'red'};
            error_levels = [5, 10, 15, 100];
            
            % 根据误差水平设置颜色
            if error_data <= 5
                bar_color = colors{1};
            elseif error_data <= 10
                bar_color = colors{2};
            elseif error_data <= 15
                bar_color = colors{3};
            else
                bar_color = colors{4};
            end
            
            bar(1, error_data, 'FaceColor', bar_color);
            ylabel('相对误差 (%)');
            title('相对误差分析');
            grid on;
            ylim([0, max(20, error_data + 5)]);
            
            % 添加误差水平参考线
            hold on;
            for i = 1:length(error_levels)
                plot([0.5, 1.5], [error_levels(i), error_levels(i)], 'k--', 'LineWidth', 1);
                text(1.6, error_levels(i), sprintf('%.0f%%', error_levels(i)), ...
                    'VerticalAlignment', 'middle');
            end
            
            % 添加数值标签
            text(1, error_data + 1, sprintf('%.2f%%', error_data), ...
                'HorizontalAlignment', 'center', 'FontWeight', 'bold');
            
            sgtitle(sprintf('MPM与LEM对比分析 - 相对误差: %.2f%% (%s)', ...
                comparison_results.relative_error, comparison_results.agreement_level));
        end
        
        %% # 生成验证报告
        function generate_validation_report(mpm_results, lem_results, comparison_results, output_dir)
            % generate_validation_report - 生成验证报告
            %
            % 输入参数:
            %   mpm_results - MPM分析结果结构体
            %   lem_results - LEM参考结果结构体
            %   comparison_results - 对比结果结构体
            %   output_dir - 输出目录
            
            report_file = fullfile(output_dir, 'validation_report.txt');
            
            fid = fopen(report_file, 'w');
            if fid == -1
                error('无法创建验证报告文件: %s', report_file);
            end
            
            fprintf(fid, '=== MPM边坡稳定性分析验证报告 ===\n\n');
            fprintf(fid, '生成时间: %s\n\n', datestr(now));
            
            fprintf(fid, '1. 分析参数\n');
            fprintf(fid, '   边坡几何: 6个控制点 (0,0)-(60,0)-(60,5)-(40,5)-(20,15)-(0,15)\n');
            fprintf(fid, '   边坡高度: 10 m\n');
            fprintf(fid, '   材料参数:\n');
            fprintf(fid, '     重度: 20 kN/m³\n');
            fprintf(fid, '     杨氏模量: 100,000 kPa\n');
            fprintf(fid, '     泊松比: 0.3\n');
            fprintf(fid, '     内摩擦角: 20°\n');
            fprintf(fid, '     粘聚力: 10 kPa\n\n');
            
            fprintf(fid, '2. 分析结果\n');
            fprintf(fid, '   MPM安全系数: %.3f\n', mpm_results.FOS);
            fprintf(fid, '   LEM安全系数: %.3f\n', lem_results.FOS);
            fprintf(fid, '   相对误差: %.2f%%\n\n', comparison_results.relative_error);
            
            fprintf(fid, '3. 验证结论\n');
            fprintf(fid, '   一致性水平: %s\n', comparison_results.agreement_level);
            
            if comparison_results.relative_error <= 5
                fprintf(fid, '   ✅ 验证通过: MPM与LEM结果高度一致\n');
            elseif comparison_results.relative_error <= 10
                fprintf(fid, '   ⚠️ 验证基本通过: MPM与LEM结果基本一致\n');
            else
                fprintf(fid, '   ❌ 验证未通过: MPM与LEM结果差异较大\n');
            end
            
            fprintf(fid, '\n4. 建议\n');
            if comparison_results.relative_error <= 5
                fprintf(fid, '   - MPM模型验证成功，可用于边坡稳定性分析\n');
                fprintf(fid, '   - 建议进一步测试不同边坡几何和材料参数\n');
            elseif comparison_results.relative_error <= 10
                fprintf(fid, '   - MPM模型基本可靠，建议优化参数设置\n');
                fprintf(fid, '   - 检查网格尺寸和质点密度设置\n');
            else
                fprintf(fid, '   - 需要改进MPM模型参数或算法\n');
                fprintf(fid, '   - 建议检查本构模型实现和边界条件设置\n');
            end
            
            fprintf(fid, '\n5. 参考信息\n');
            fprintf(fid, '   LEM方法: %s\n', lem_results.method);
            fprintf(fid, '   参考来源: %s\n', lem_results.reference);
            fprintf(fid, '   LEM精度: %s\n', lem_results.accuracy);
            
            fclose(fid);
            
            fprintf('验证报告已生成: %s\n', report_file);
        end
    end
end