fprintf('>>> 正在运行: auto_run_on.m\n');
% auto_run_on.m — Onshore Wind 场站选址 + 松弛系数二分搜索 (SSP-126) — 使用加速版 E6
% 用法: cd 到本文件所在目录, 然后运行:
%   matlab -batch auto_run_on &> auto_run_on.log

% 是否运行 E1-E5 前置步骤
% true  = 运行 E1-E5
% false = 跳过 E1-E5，直接使用已有中间结果
% 注意: E1 中有 clear global，会销毁所有全局变量，
%       因此 BS_* 的声明和赋值必须放在 E1-E5 之后
run_E1_E5 = false;

if run_E1_E5
    % 步骤 1-5 只运行一次
    fprintf('=== Running E1-E5 (prerequisite steps) ===\n');

    fprintf('E1_powerunit_onshorewind_county\n');
    run('E1_powerunit_onshorewind_county.m');

    fprintf('E2_powerunit_ons_all_county\n');
    run('E2_powerunit_ons_all_county.m');

    fprintf('E3_transmission\n');
    run('E3_transmission.m');

    fprintf('E4_num_plant\n');
    run('E4_num_plant.m');

    fprintf('E5_powercost\n');
    run('E5_powercost.m');

    fprintf('=== E1-E5 completed ===\n');
else
    fprintf('=== Skipping E1-E5 because run_E1_E5 = false ===\n');
end

BS_TARGET = 5955442;  % 5955.442131918877 GW in MW
BS_ANS = '/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/ANS_ssp126';

% 创建临时目录
if ~exist(fullfile(BS_ANS, 'tmp'), 'dir')
    mkdir(fullfile(BS_ANS, 'tmp'));
end

% 二分搜索
BS_MIN = -1000;
BS_MAX = 1000;
BS_GAP = 1e8;
BS_ITER = 0;
BS_BEST_GAP = inf;
BS_BEST_RELAX = NaN;
BS_BEST_TOTAL = NaN;

fprintf('=== Starting binary search for Onshore Wind (SSP-126) ===\n');
fprintf('Target capacity: %.0f MW (%.2f GW)\n', BS_TARGET, BS_TARGET/1000);

while (BS_GAP > 1000) && (BS_MAX - BS_MIN > 0.001)
    BS_ITER = BS_ITER + 1;
    Relax_factor = (BS_MIN + BS_MAX) / 2;
    fprintf('Iter %d: Relax_factor = %.6f\n', BS_ITER, Relax_factor);

    % 快速评估：只返回总装机，不保存文件，不构造 unitid_lcoe
    total_installed_capa = E6_opt_energy_grids_Onshorewind_fast(Relax_factor, false, BS_ANS);

    if total_installed_capa > BS_TARGET
        BS_MAX = Relax_factor;
    else
        BS_MIN = Relax_factor;
    end
    BS_GAP = abs(total_installed_capa - BS_TARGET);
    if BS_GAP < BS_BEST_GAP
        BS_BEST_GAP = BS_GAP;
        BS_BEST_RELAX = Relax_factor;
        BS_BEST_TOTAL = total_installed_capa;
    end
    fprintf('  Total: %.0f MW, GAP: %.0f MW, Best GAP: %.0f MW\n', total_installed_capa, BS_GAP, BS_BEST_GAP);
end

fprintf('=== Binary search converged after %d iterations ===\n', BS_ITER);
Relax_factor = BS_BEST_RELAX;
total_installed_capa = BS_BEST_TOTAL;
fprintf('Best Relax_factor: %.6f\n', Relax_factor);
fprintf('Best total capacity: %.0f MW, Best GAP: %.0f MW\n', total_installed_capa, BS_BEST_GAP);

% 最终保存前清空 tmp/，避免旧文件混入
tmp_dir = fullfile(BS_ANS, 'tmp');
if exist(tmp_dir, 'dir')
    delete(fullfile(tmp_dir, '*'));
else
    mkdir(tmp_dir);
end

% 最终保存：用收敛后的 Relax_factor 完整生成 tmp/ 结果
fprintf('=== Running final E6 save with converged Relax_factor ===\n');
[total_installed_capa, optpowerunit_onshorewind] = E6_opt_energy_grids_Onshorewind_fast(Relax_factor, true, BS_ANS);
fprintf('Final total capacity: %.0f MW (%.2f GW)\n', total_installed_capa, total_installed_capa/1000);

% 收敛后，将 tmp/ 内容复制到 ANS_ssp126/
fprintf('=== Copying results from tmp/ to ANS_ssp126/ ===\n');
file_list = dir(fullfile(BS_ANS, 'tmp'));
for ii = 1:length(file_list)
    if ~file_list(ii).isdir
        copyfile(fullfile(BS_ANS, 'tmp', file_list(ii).name), fullfile(BS_ANS, file_list(ii).name));
    end
end
fprintf('=== Done! ===\n');
fprintf('<<< 运行完成: auto_run_on.m\n');
