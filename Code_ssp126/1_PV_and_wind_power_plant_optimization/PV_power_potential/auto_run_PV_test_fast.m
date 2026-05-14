fprintf('>>> 正在运行: auto_run_PV_test_compare.m\n');
% auto_run_PV_test_compare.m — 测试原始 E6 与 fast E6 的输出一致性和速度
%
% 用法：
%   1) 将本文件、E6_opt_energy_grids_PV_3_country.m、
%      E6_opt_energy_grids_PV_3_country_fast.m 放在同一目录。
%   2) cd 到本文件所在目录。
%   3) 运行：
%      matlab -batch auto_run_PV_test_compare &> run_PV_test_compare.log
%
% 说明：
%   - 默认只在 while 的第 1 次迭代中同时调用原始 E6 和 fast E6，
%     比较输出与耗时，然后停止。
%   - 这样可以避免完整二分过程中反复运行原始 E6，节省时间。
%   - 原始 E6 内部包含 clear；本脚本通过 local_run_original_e6_once()
%     将原始 E6 包在局部函数里运行，避免 clear 清掉主脚本的测试变量。

global Relax_factor;

%% ===================== 可配置参数 =====================
run_E1_E5 = false;

BS_TARGET = 11510013;  % 11510.01253 GW in MW
BS_ANS = '/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126';

% 测试设置
TEST_COMPARE_N_ITER = 1;        % 在 while 前 N 次迭代中同时运行原始 E6 和 fast E6
TEST_STOP_AFTER_COMPARE = true; % true: 完成一次对比后停止；false: 后续二分只跑 fast E6
TEST_CAPACITY_TOL_MW = 1e-6;    % 输出一致性绝对误差容忍度，单位 MW
TEST_RUN_FINAL_SAVE = false;    % true: 完整二分结束后用 fast E6 save_output=true 生成最终文件

% 二分初始区间
BS_MIN = -1000;
BS_MAX = 1000;
BS_GAP = 1e8;
BS_ITER = 0;

total_installed_capa = NaN;

test_log = struct( ...
    'iter', {}, ...
    'Relax_factor', {}, ...
    'total_fast', {}, ...
    'total_original', {}, ...
    'abs_diff', {}, ...
    'rel_diff', {}, ...
    'time_fast_sec', {}, ...
    'time_original_sec', {}, ...
    'speedup_original_over_fast', {}, ...
    'is_same', {} ...
);

%% ===================== 基础检查 =====================
if exist('E6_opt_energy_grids_PV_3_country_fast', 'file') ~= 2
    error('找不到 E6_opt_energy_grids_PV_3_country_fast.m。请把它放到当前目录，或 addpath 到其所在目录。');
end

if exist('E6_opt_energy_grids_PV_3_country.m', 'file') ~= 2
    error('找不到 E6_opt_energy_grids_PV_3_country.m。请把它放到当前目录，或 addpath 到其所在目录。');
end

if ~exist(fullfile(BS_ANS, 'tmp'), 'dir')
    mkdir(fullfile(BS_ANS, 'tmp'));
end

%% ===================== 可选：运行 E1-E5 =====================
if run_E1_E5
    fprintf('=== Running E1-E5 (prerequisite steps) ===\n');

    fprintf('E1_powerunit_PV_county2\n');
    run('E1_powerunit_PV_county2.m');

    fprintf('E2_powerunit_pv_all_county\n');
    run('E2_powerunit_pv_all_county.m');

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

%% ===================== 二分 + E6 对比测试 =====================
fprintf('=== Starting PV binary-search test: original E6 vs fast E6 ===\n');
fprintf('Target capacity: %.0f MW (%.2f GW)\n', BS_TARGET, BS_TARGET/1000);
fprintf('Compare original E6 for first %d iteration(s). Stop after compare = %d\n', ...
    TEST_COMPARE_N_ITER, TEST_STOP_AFTER_COMPARE);

while (BS_GAP > 1000) && (BS_MAX - BS_MIN > 0.001)
    BS_ITER = BS_ITER + 1;
    Relax_factor = (BS_MIN + BS_MAX) / 2;
    fprintf('\n============================================================\n');
    fprintf('Iter %d: Relax_factor = %.6f\n', BS_ITER, Relax_factor);

    % ---------- 1) 改进版 fast E6：只快速评估，不保存完整输出 ----------
    fprintf('[FAST] Running E6_opt_energy_grids_PV_3_country_fast(Relax_factor, false, BS_ANS) ...\n');
    t_fast = tic;
    total_fast = E6_opt_energy_grids_PV_3_country_fast(Relax_factor, false, BS_ANS);
    time_fast_sec = toc(t_fast);
    fprintf('[FAST] total_installed_capa = %.6f MW, elapsed = %.3f s\n', ...
        total_fast, time_fast_sec);

    % 默认二分使用 fast E6 的输出。
    total_installed_capa = total_fast;

    % ---------- 2) 原始 E6：只在前 TEST_COMPARE_N_ITER 次迭代中调用 ----------
    if BS_ITER <= TEST_COMPARE_N_ITER
        fprintf('[ORIG] Running original E6_opt_energy_grids_PV_3_country.m ...\n');
        t_original = tic;
        total_original = local_run_original_e6_once(Relax_factor);
        time_original_sec = toc(t_original);
        fprintf('[ORIG] sum(optpowerunit_PV(:,30)) = %.6f MW, elapsed = %.3f s\n', ...
            total_original, time_original_sec);

        % ---------- 3) 对比输出一致性和速度 ----------
        abs_diff = abs(total_original - total_fast);
        rel_diff = abs_diff / max(abs(total_original), eps);
        is_same = abs_diff <= TEST_CAPACITY_TOL_MW;
        speedup_original_over_fast = time_original_sec / max(time_fast_sec, eps);

        fprintf('\n--- E6 comparison result ---\n');
        fprintf('Original total  : %.6f MW\n', total_original);
        fprintf('Fast total      : %.6f MW\n', total_fast);
        fprintf('Abs diff        : %.12g MW\n', abs_diff);
        fprintf('Rel diff        : %.12g\n', rel_diff);
        fprintf('Same output     : %d  (tol = %.3g MW)\n', is_same, TEST_CAPACITY_TOL_MW);
        fprintf('Original time   : %.3f s\n', time_original_sec);
        fprintf('Fast time       : %.3f s\n', time_fast_sec);
        fprintf('Speedup         : %.3f x  (original / fast)\n', speedup_original_over_fast);
        fprintf('-----------------------------\n');

        test_log(end+1).iter = BS_ITER; %#ok<SAGROW>
        test_log(end).Relax_factor = Relax_factor;
        test_log(end).total_fast = total_fast;
        test_log(end).total_original = total_original;
        test_log(end).abs_diff = abs_diff;
        test_log(end).rel_diff = rel_diff;
        test_log(end).time_fast_sec = time_fast_sec;
        test_log(end).time_original_sec = time_original_sec;
        test_log(end).speedup_original_over_fast = speedup_original_over_fast;
        test_log(end).is_same = is_same;

        save(fullfile(BS_ANS, 'tmp', 'E6_fast_vs_original_test_log.mat'), 'test_log', '-v7.3');

        if ~is_same
            warning('原始 E6 和 fast E6 的总装机不一致：abs_diff = %.12g MW。请先检查 fast E6 再用于正式二分。', abs_diff);
        end
    end

    % ---------- 4) 用 fast E6 的结果更新二分区间 ----------
    if total_installed_capa > BS_TARGET
        BS_MAX = Relax_factor;
    else
        BS_MIN = Relax_factor;
    end
    BS_GAP = abs(total_installed_capa - BS_TARGET);
    fprintf('Binary-search update by FAST result: Total = %.0f MW, GAP = %.0f MW, BS_MIN = %.6f, BS_MAX = %.6f\n', ...
        total_installed_capa, BS_GAP, BS_MIN, BS_MAX);

    % 默认这个 test 脚本只测试一次对比，然后停止。
    if (BS_ITER >= TEST_COMPARE_N_ITER) && TEST_STOP_AFTER_COMPARE
        fprintf('\n=== TEST_STOP_AFTER_COMPARE = true: stopping after comparison test. ===\n');
        break;
    end
end

fprintf('\n=== Test loop finished after %d iteration(s) ===\n', BS_ITER);
fprintf('Current Relax_factor: %.6f\n', Relax_factor);
fprintf('Current total capacity by FAST result: %.0f MW (%.2f GW)\n', ...
    total_installed_capa, total_installed_capa/1000);

%% ===================== 可选：完整二分后保存最终结果 =====================
if ~TEST_STOP_AFTER_COMPARE && TEST_RUN_FINAL_SAVE
    fprintf('\n=== Running final fast E6 save with converged Relax_factor ===\n');
    [total_installed_capa, optpowerunit_PV] = E6_opt_energy_grids_PV_3_country_fast(Relax_factor, true, BS_ANS); %#ok<NASGU>
    fprintf('Final total capacity: %.0f MW (%.2f GW)\n', total_installed_capa, total_installed_capa/1000);

    fprintf('=== Copying results from tmp/ to ANS_ssp126/ ===\n');
    file_list = dir(fullfile(BS_ANS, 'tmp'));
    for ii = 1:length(file_list)
        if ~file_list(ii).isdir
            copyfile(fullfile(BS_ANS, 'tmp', file_list(ii).name), fullfile(BS_ANS, file_list(ii).name));
        end
    end
    fprintf('=== Final save and copy done. ===\n');
else
    fprintf('=== This is a comparison test. No final result copy is performed. ===\n');
end

fprintf('<<< 运行完成: auto_run_PV_test_compare.m\n');

%% ===================== local helper functions =====================
function total_original = local_run_original_e6_once(relax_factor)
% 在局部函数中运行原始 E6，避免原始脚本里的 clear 清掉主脚本变量。
% 原始 E6 会根据 global Relax_factor 计算，并在其脚本工作区生成 optpowerunit_PV。

    global Relax_factor;
    Relax_factor = relax_factor;

    run('E6_opt_energy_grids_PV_3_country.m');

    if ~exist('optpowerunit_PV', 'var')
        error('原始 E6 运行结束后没有生成 optpowerunit_PV，无法计算 sum(optpowerunit_PV(:,30))。');
    end

    total_original = sum(optpowerunit_PV(:,30));
end
