fprintf('>>> 正在运行: auto_run_off.m\n');
% auto_run_off.m — Offshore Wind 场站选址 + 松弛系数二分搜索
% 用法: cd 到本文件所在目录, 然后运行:
%   matlab -batch auto_run_off &> run_off.log
global Relax_factor;

% 是否运行 E1-E4 前置步骤
% true  = 运行 E1-E4
% false = 跳过 E1-E4，直接使用已有中间结果
% 注意: E1 中有 clear global，会销毁所有全局变量，
%       因此 BS_* 的声明和赋值必须放在 E1-E4 之后
run_E1_E4 = false;

if run_E1_E4
    % 步骤 1-4 只运行一次
    fprintf('=== Running E1-E4 (prerequisite steps) ===\n');

    fprintf('E1_S_avai_offshorewind_point_final_1231read_xz_county\n');
    run('E1_S_avai_offshorewind_point_final_1231read_xz_county.m');

    fprintf('E2_cost_offshorewind1226\n');
    run('E2_cost_offshorewind1226.m');

    fprintf('E3_ID_dist_offshore120_1226\n');
    run('E3_ID_dist_offshore120_1226.m');

    fprintf('E4_costunits_offshorewind1226_2\n');
    run('E4_costunits_offshorewind1226_2.m');

    fprintf('=== E1-E4 completed ===\n');
else
    fprintf('=== Skipping E1-E4 because run_E1_E4 = false ===\n');
end

global BS_TARGET BS_MIN BS_MAX BS_GAP BS_ITER BS_ANS Relax_factor;

BS_TARGET = 404050;  % 404.05 GW in MW
BS_ANS = '/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp245';

% 创建临时目录
if ~exist(fullfile(BS_ANS, 'tmp'), 'dir')
    mkdir(fullfile(BS_ANS, 'tmp'));
end


% 二分搜索
BS_MIN = -1000;
BS_MAX = 1000;
BS_GAP = 1e8;
BS_ITER = 0;

fprintf('=== Starting binary search for Offshore Wind ===\n');
fprintf('Target capacity: %.0f MW (%.2f GW)\n', BS_TARGET, BS_TARGET/1000);

while (BS_GAP > 1000) && (BS_MAX - BS_MIN > 0.001)
    BS_ITER = BS_ITER + 1;
    Relax_factor = (BS_MIN + BS_MAX) / 2;
    fprintf('Iter %d: Relax_factor = %.6f\n', BS_ITER, Relax_factor);

    run('E5_opt_energy_grids_offshorewind_1227_100GW_5.m');

    % E5 中的 clear 会清除当前工作区的全局变量引用，需要重新声明
    global BS_TARGET BS_MIN BS_MAX BS_GAP BS_ITER BS_ANS Relax_factor;

    % E5 运行后 powers 在 workspace 中
    % powers(:,3) 是各场站的装机容量，单位 kW
    total_installed_capa = sum(powers(:,3)) / 1000;  % kW -> MW

    if total_installed_capa > BS_TARGET
        BS_MAX = Relax_factor;
    else
        BS_MIN = Relax_factor;
    end
    BS_GAP = abs(total_installed_capa - BS_TARGET);
    fprintf('  Total: %.0f MW, GAP: %.0f MW\n', total_installed_capa, BS_GAP);
end

fprintf('=== Binary search converged after %d iterations ===\n', BS_ITER);
fprintf('Final Relax_factor: %.6f\n', Relax_factor);
fprintf('Final total capacity: %.0f MW (%.2f GW)\n', total_installed_capa, total_installed_capa/1000);

% 收敛后，将 tmp/ 内容复制到 ANS_ssp245/
fprintf('=== Copying results from tmp/ to ANS_ssp245/ ===\n');
file_list = dir(fullfile(BS_ANS, 'tmp'));
for ii = 1:length(file_list)
    if ~file_list(ii).isdir
        copyfile(fullfile(BS_ANS, 'tmp', file_list(ii).name), fullfile(BS_ANS, file_list(ii).name));
    end
end
fprintf('=== Done! ===\n');
fprintf('<<< 运行完成: auto_run_off.m\n');
