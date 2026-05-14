global min_thres max_thres cf_threshold;


inputDir = '/data6/lisibo/wind_optimization/energy/data_ours/riskmap/riskmap_new_LR';
sourceDir = '/data6/lisibo/wind_optimization/energy/ANS_ssp245_PV/tmp';
dest_Dir = '/data6/lisibo/wind_optimization/energy/ANS_ssp245_PV/base';
% 获取输入目录中的所有.mat文件

min_thres = -1000;
max_thres = 1000;
success = 0;
% 加载.mat文件

% 如果目录不存在，则创建
if ~exist(dest_Dir, 'dir')
    mkdir(dest_Dir);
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
copyfile(sourceDir, dest_Dir);