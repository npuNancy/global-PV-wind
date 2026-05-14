global min_thres max_thres cf_threshold;


inputDir = '/data6/lisibo/wind_optimization/energy/data_ours/riskmap/ssp245/riskmap_PV';
sourceDir = '/data6/lisibo/wind_optimization/energy/ANS_ssp245_PV/tmp';
dest_Dir = '/data6/lisibo/wind_optimization/energy/ANS_ssp245_PV/';
% 获取输入目录中的所有.mat文件
matFiles = dir(fullfile(inputDir, '*.mat'));


% 遍历每个.mat文件

for file_id = 1:length(matFiles)
    % 获取文件名（不带扩展名）
    [~, name, ~] = fileparts(matFiles(file_id).name);
    % 排除已经完成的
    completed = dir(fullfile(dest_Dir, name));
    if ~isempty(completed)
        continue;
    end
    
    % 显示当前处理的文件
    fprintf('正在处理文件: %s\n', matFiles(file_id).name);
    
    for percentage = 50:5:100
        % percentage = 0;
        min_thres = -1000;
        max_thres = 1000;
        success = 0;
        % 加载.mat文件
        load(fullfile(inputDir, matFiles(file_id).name));
        valid_values = riskmap(~isnan(riskmap));
        disp(['valid_values size: ', num2str(size(valid_values))]);
        riskmap_thres = prctile(valid_values(:), percentage);

        fprintf('%d分位数: %f\n', percentage, riskmap_thres);

        outputDir = fullfile(dest_Dir, name);
        
        % 如果目录不存在，则创建
        if ~exist(outputDir, 'dir')
            mkdir(outputDir);
        end

        run('s1_powerunits.m');
        run('s2_transmission.m');
        run('s3_powercosts.m');
        run('s4_powercosts_fig1b.m');

        capa_gap = 100000000;
        disp(['Before while loop: min_thres = ', num2str(min_thres), ', max_thres = ', num2str(max_thres)]);
        disp(['Condition check: capa_gap > 1000 = ', num2str(capa_gap > 1000)]);
        disp(['Condition check: max_thres - min_thres > 0.001 = ', num2str(max_thres - min_thres > 0.001)]);

        while (capa_gap > 1000) && (max_thres - min_thres > 0.001)
            Relax_factor = (min_thres + max_thres) / 2;

            run('s5_PV_unitid_lcoe.m');
            run('s6_opt_energy_grids_PV.m');
            load('/data6/lisibo/wind_optimization/energy/ANS_ssp245_PV/tmp/optpowerunit_PV.mat');
            total_installed_capa = sum(optpowerunit_PV(:,30));
            target_capa = 5994944 * 1010 / 1757;   % the same as the baseline scenarios
            if total_installed_capa > target_capa
                max_thres = Relax_factor;
            else
                min_thres = Relax_factor;
            end
            capa_gap = abs(total_installed_capa - target_capa);
            disp(['Total installed capacity: ', num2str(total_installed_capa), ', GAP: ', num2str(capa_gap), ', Relax factor: ', num2str(Relax_factor)]);
        end
        if capa_gap <= 1000
            success = 1;
            disp(['Success! The total installed capacity is close to the target. Current percentage is:', num2str(percentage)]);
            break;
        end
    end
    copyfile(sourceDir, outputDir);

    % 显示完成信息
    fprintf('已完成处理文件: %s\n', matFiles(file_id).name);
end