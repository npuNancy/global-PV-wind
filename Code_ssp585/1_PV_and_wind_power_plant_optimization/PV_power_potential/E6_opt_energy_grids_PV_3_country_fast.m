function [total_installed_capa, optpowerunit_PV, powers, CPPP111] = E6_opt_energy_grids_PV_3_country_fast(Relax_factor, save_output, ans_dir)
% E6_opt_energy_grids_PV_3_country_fast.m
% -------------------------------------------------------------------------
% Fast / final-save version of E6_opt_energy_grids_PV_3_country.m.
%
% Usage in binary search:
%   total_installed_capa = E6_opt_energy_grids_PV_3_country_fast(Relax_factor, false, BS_ANS);
%
% Usage after convergence:
%   [total_installed_capa, optpowerunit_PV] = E6_opt_energy_grids_PV_3_country_fast(Relax_factor, true, BS_ANS);
%
% Main changes compared with the original script:
%   1) Binary-search mode does NOT save files.
%   2) Binary-search mode does NOT load/build unitid_lcoe and unitid_lcoe_all.
%   3) Inputs that are reused across iterations are cached by persistent variables.
%   4) The expensive final files are generated only once, after convergence.
% -------------------------------------------------------------------------

if nargin < 1 || isempty(Relax_factor)
    if evalin('base', 'exist(''Relax_factor'', ''var'')')
        Relax_factor = evalin('base', 'Relax_factor');
    else
        error('Relax_factor was not provided and does not exist in the caller/base workspace.');
    end
end

if nargin < 2 || isempty(save_output)
    save_output = false;
end

if nargin < 3 || isempty(ans_dir)
    ans_dir = '/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp585';
end

fprintf('>>> Running E6 fast PV. Relax_factor = %.6f, save_output = %d\n', Relax_factor, logical(save_output));

t_start = tic;
cache = load_basic_cache(ans_dir);
[powers, CPPP111, selected_j] = compute_powers_fast(Relax_factor, cache);
total_installed_capa = sum(powers(:,30));

if save_output
    optpowerunit_PV = write_final_outputs(ans_dir, cache, powers, CPPP111, selected_j);
else
    optpowerunit_PV = [];
end

fprintf('<<< E6 fast PV done. Total capacity = %.0f MW (%.2f GW). Elapsed %.1f s\n', ...
    total_installed_capa, total_installed_capa/1000, toc(t_start));

% If called without output arguments, still expose the key variables to caller.
if nargout == 0
    assignin('caller', 'total_installed_capa', total_installed_capa);
    assignin('caller', 'optpowerunit_PV', optpowerunit_PV);
    assignin('caller', 'powers', powers);
    assignin('caller', 'CPPP111', CPPP111);
end
end

function cache = load_basic_cache(ans_dir)
% Load reusable inputs once per MATLAB session.

persistent CACHED CACHE_ANS_DIR

if ~isempty(CACHED) && strcmp(CACHE_ANS_DIR, ans_dir)
    cache = CACHED;
    return;
end

fprintf('  Loading E6 basic inputs and building index cache...\n');

data_dir = '/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data';

S = load(fullfile(data_dir, 'discount_country.mat'));
discount = S.discount / 100;
discount(35) = 0.05;

S = load(fullfile(data_dir, 'fossilfuel_emissionfactor.mat'));
fossilfuel_emissionfactor = S.fossilfuel_emissionfactor;

S = load(fullfile(data_dir, 'Line_trans_land_ratio_country.mat'));
Line_trans_land_ratio_country = S.Line_trans_land_ratio_country;

S = load(fullfile(data_dir, 'Fixedcost_PV_country.mat'));
Fixedcost_PV_country = S.Fixedcost_PV_country;

S = load(fullfile(ans_dir, 'powerunit_w_pv_county.dat'), '-mat');
powerunit = S.powerunit_w;

S = load(fullfile(ans_dir, 'costunits01_2_all2.dat'), '-mat');
costs = S.costs;

numpowerunit = size(powerunit, 1);

lifetime_inverter = 10;
lifetime_power = 25;

discount1yr = zeros(192,1);
for i = 1:192
    for t = 1:lifetime_power
        discount1yr(i,1) = discount1yr(i,1) + 1/(1+discount(i))^(t-1);
    end
end

degrat1yr = zeros(192,1);
degration = 0.0;
for i = 1:192
    for t = 1:lifetime_power
        degrat1yr(i,1) = degrat1yr(i,1) + (1-degration)^(t-1)/(1+discount(i,1))^(t-1);
    end
end

discountinverter = zeros(192,1);
for i = 1:192
    for t = 1:floor(lifetime_power/lifetime_inverter)
        discountinverter(i,1) = discountinverter(i,1) + 1/(1+discount(i,1))^((t-1)*lifetime_inverter);
    end
end

% Pre-group costs by plant id, so each Relax_factor evaluation does not call
% find(costs(:,1)==plant_id) thousands of times.
cost_idx_cell = cell(numpowerunit, 1);
valid_cost_rows = find(costs(:,1) >= 1 & costs(:,1) <= numpowerunit & isfinite(costs(:,1)));
[plant_id_sorted, order_rel] = sort(costs(valid_cost_rows, 1));
row_order = valid_cost_rows(order_rel);
if ~isempty(plant_id_sorted)
    break_pos = [1; find(diff(plant_id_sorted) ~= 0) + 1; numel(plant_id_sorted) + 1];
    for k = 1:numel(break_pos)-1
        pid = round(plant_id_sorted(break_pos(k)));
        idx_rows = row_order(break_pos(k):break_pos(k+1)-1);
        cost_idx_cell{pid} = sort(idx_rows(:));
    end
end

country_powerunit_idx = cell(192,1);
for coun = 1:192
    country_powerunit_idx{coun} = find(powerunit(:,5) == coun);
end

cache.ans_dir = ans_dir;
cache.data_dir = data_dir;
cache.discount = discount;
cache.fossilfuel_emissionfactor = fossilfuel_emissionfactor;
cache.Line_trans_land_ratio_country = Line_trans_land_ratio_country;
cache.Fixedcost_PV_country = Fixedcost_PV_country;
cache.powerunit = powerunit;
cache.costs = costs;
cache.numpowerunit = numpowerunit;
cache.discount1yr = discount1yr;
cache.degrat1yr = degrat1yr;
cache.discountinverter = discountinverter;
cache.cost_idx_cell = cost_idx_cell;
cache.country_powerunit_idx = country_powerunit_idx;
cache.rmb2us = 1/6.8967;
cache.OMratio_majorline = 0.01;
cache.OMratio_substation = 0.01;
cache.CO2_C = 0.2727;

CACHED = cache;
CACHE_ANS_DIR = ans_dir;
end

function [powers, CPPP111, selected_j] = compute_powers_fast(Relax_factor, cache)
% Compute powers and total capacity. This is the part needed by the binary search.

numpowerunit = cache.numpowerunit;
powers = zeros(numpowerunit, 30);
CPPP111 = zeros(numpowerunit, 1);
selected_j = zeros(numpowerunit, 1);

costs = cache.costs;
powerunit = cache.powerunit;
rmb2us = cache.rmb2us;
Line_trans_land_ratio_country = cache.Line_trans_land_ratio_country;
Fixedcost_PV_country = cache.Fixedcost_PV_country;
fossilfuel_emissionfactor = cache.fossilfuel_emissionfactor;
discount1yr = cache.discount1yr;
degrat1yr = cache.degrat1yr;
discountinverter = cache.discountinverter;
OMratio_majorline = cache.OMratio_majorline;
OMratio_substation = cache.OMratio_substation;
CO2_C = cache.CO2_C;

for coun = 1:192
    moduleprice2 = Fixedcost_PV_country(coun,1) / 1000;   % 2020 USD/W
    inverterprice = Fixedcost_PV_country(coun,2) / 1000;  % 2020 USD/W
    plant_ids = cache.country_powerunit_idx{coun};

    for pp = 1:numel(plant_ids)
        pid = plant_ids(pp);
        idx = cache.cost_idx_cell{pid};
        if isempty(idx)
            continue;
        end

        electricity = costs(idx,3);   % TWh/year for each increment
        capacity = costs(idx,11);     % MW for each increment
        nstep = numel(idx);

        cum_elec = cumsum(electricity);
        cum_cap = cumsum(capacity);
        cum_grid = cumsum(costs(idx,9)  * rmb2us * Line_trans_land_ratio_country(coun,1));
        cum_sub  = cumsum(costs(idx,6)  * rmb2us * Line_trans_land_ratio_country(coun,1));
        cum_line = cumsum(costs(idx,7)  * rmb2us * Line_trans_land_ratio_country(coun,1));
        cum_mod  = cumsum(capacity      * moduleprice2);
        cum_inv  = cumsum(capacity      * inverterprice);
        cum_land = cumsum(costs(idx,12) * rmb2us * Line_trans_land_ratio_country(coun,1));
        cum_co2  = cumsum(-electricity  * fossilfuel_emissionfactor(coun,1) * CO2_C);
        cum_sink = cumsum(-costs(idx,5) * 1e-6);
        cum_luc  = cumsum( costs(idx,4) * 1e-6);

        cost11 = cum_grid * (1 + OMratio_majorline * discount1yr(coun,1));
        cost12 = cum_sub  * (1 + OMratio_substation * discount1yr(coun,1));
        cost13 = cum_line * (1 + OMratio_substation * discount1yr(coun,1));
        cost14 = cum_mod  * (1 + OMratio_substation * discount1yr(coun,1));
        cost15 = cum_inv  * (discountinverter(coun,1) + OMratio_substation * discount1yr(coun,1));
        cost16 = cum_land * (1 + OMratio_substation * discount1yr(coun,1));

        lcoe20 = (Relax_factor + cost11 + cost12 + cost13 + cost14 + cost15 + cost16) ...
            ./ cum_elec ./ degrat1yr(coun,1) / 1000;

        % Keep the original logic: first choose minimum LCOE, then enforce a 100000 MW cap.
        [~, jopt] = min(lcoe20);
        if isempty(jopt) || jopt < 1 || jopt > nstep
            continue;
        end

        if cum_cap(jopt) <= 100000
            j = jopt;
        else
            feasible = find(cum_cap <= 100000);
            if isempty(feasible)
                continue;
            end
            [~, local_min_pos] = min(lcoe20(feasible));
            j = feasible(local_min_pos);
        end

        lcoeunit_selected = zeros(1,20);
        lcoeunit_selected(1)  = cum_elec(j);
        lcoeunit_selected(2)  = cum_grid(j);
        lcoeunit_selected(3)  = cum_sub(j);
        lcoeunit_selected(4)  = cum_line(j);
        lcoeunit_selected(5)  = cum_mod(j);
        lcoeunit_selected(6)  = cum_inv(j);
        lcoeunit_selected(7)  = cum_land(j);
        lcoeunit_selected(8)  = cum_co2(j);
        lcoeunit_selected(9)  = cum_sink(j);
        lcoeunit_selected(10) = cum_luc(j);
        lcoeunit_selected(11) = cost11(j);
        lcoeunit_selected(12) = cost12(j);
        lcoeunit_selected(13) = cost13(j);
        lcoeunit_selected(14) = cost14(j);
        lcoeunit_selected(15) = cost15(j);
        lcoeunit_selected(16) = cost16(j);
        lcoeunit_selected(17) = 0;
        lcoeunit_selected(18) = 0;
        lcoeunit_selected(19) = 0;
        lcoeunit_selected(20) = lcoe20(j);

        powers(pid,1:20) = lcoeunit_selected;
        powers(pid,21:29) = lcoeunit_selected(11:19) / lcoeunit_selected(1) / degrat1yr(coun,1) / 1000;
        powers(pid,30) = cum_cap(j);
        CPPP111(pid,1) = cum_cap(j);
        selected_j(pid,1) = j;
    end
end
end

function optpowerunit_PV = write_final_outputs(ans_dir, cache, powers, CPPP111, selected_j)
% Write the same final output set as the original E6 script, but only once.

out_dir = fullfile(ans_dir, 'tmp');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

fprintf('  Final-save mode: generating unitid_lcoe / unitid_lcoe_all...\n');
[unitid_lcoe, unitid_lcoe_all] = build_unitid_outputs(cache, selected_j);

save(fullfile(out_dir, 'powers_PV_100GW_3_2_all2_5%_inilow.mat'), 'powers', '-v7.3');
save(fullfile(out_dir, 'CPPP111_PV_100GW_3_2_all2_5%_inilow.mat'), 'CPPP111', '-v7.3');
save(fullfile(out_dir, 'unitid_lcoe_100GW_3_2_all2_5%_inilow.dat'), 'unitid_lcoe');
save(fullfile(out_dir, 'unitid_lcoe_all_100GW_3_2_all2_5%_inilow.dat'), 'unitid_lcoe_all');

fprintf('  Final-save mode: sorting powers by LCOE and saving index files...\n');
S = load(fullfile(ans_dir, 'tranmission_lines_all.dat'), '-mat');
lines = S.lines;

numpowerunit = size(powers,1);
[~, IX] = sort(powers(:,20), 1);
optpowerunit = zeros(numpowerunit, 34);
idxm = find(lines(:,6) == 0);
numlines = idxm(end);

powerunit_IX = IX;
CPPP111_IX = CPPP111(IX,:);
powerunit_num_IX = cache.powerunit(IX,:);
lines_IX = lines(numlines + IX, :);

optpowerunit(:,1:30) = powers(IX,1:30);
optpowerunit(:,31) = IX;
optpowerunit(:,32) = optpowerunit(:,8) + optpowerunit(:,9);
optpowerunit(:,33) = cumsum(optpowerunit(:,32));
optpowerunit(:,34) = cumsum(optpowerunit(:,1));

save(fullfile(out_dir, 'CPPP111_PV_IX_100GW_3_2_all2_5%_inilow.mat'), 'CPPP111_IX', '-v7.3');
optpowerunit_PV = optpowerunit(:,1:34);
save(fullfile(out_dir, 'optpowerunit_PV_100GW_3_2_all2_5%_inilow.mat'), 'optpowerunit_PV');
powerunit_IX_PV = powerunit_IX;
save(fullfile(out_dir, 'powerunit_IX_PV_100GW_3_2_all2_5%_inilow.mat'), 'powerunit_IX_PV');
save(fullfile(out_dir, 'tranmission_lines_IX_100GW_3_2_all2_5%_inilow.mat'), 'lines_IX');
powerunit_num_IX_PV = powerunit_num_IX;
save(fullfile(out_dir, 'powerunit_num_IX_PV_100GW_3_2_all2_5%_inilow.mat'), 'powerunit_num_IX_PV');

[m, ~] = find(powerunit_num_IX_PV(:,5) == 35);
fprintf('  Country 35 PV capacity: %.6f TW\n', sum(optpowerunit_PV(m,30))/1e6);
fprintf('  Country 35 PV generation: %.6f TWh/year\n', sum(optpowerunit_PV(m,1)));
end

function [unitid_lcoe, unitid_lcoe_all] = build_unitid_outputs(cache, selected_j)
% Build unitid_lcoe and unitid_lcoe_all only in final-save mode.

S = load(fullfile(cache.data_dir, 'GADM_country120_xz2.mat'));
GADM_country120 = S.GADM_country120;

S = load(fullfile(cache.ans_dir, 'unitid_w_pv_county.dat'), '-mat');
unitid = S.unitid_w;

S = load(fullfile(cache.ans_dir, 'unitid_all_w_pv_county.dat'), '-mat');
unitid_all = S.unitid_all_w;

unitid_lcoe = zeros(21600,10800);
unitid_lcoe_all = zeros(21600,10800);

for coun = 1:192
    plant_ids = cache.country_powerunit_idx{coun};
    if isempty(plant_ids)
        continue;
    end

    [mm1, nn1] = find(GADM_country120 == coun);
    if isempty(mm1)
        continue;
    end

    r0_country = min(mm1);
    r1_country = max(mm1);
    c0_country = min(nn1);
    c1_country = max(nn1);

    country_mask = GADM_country120(r0_country:r1_country, c0_country:c1_country) == coun;
    unitid22 = unitid(r0_country:r1_country, c0_country:c1_country);
    unitid22(~country_mask) = 0;
    unitid_all22 = unitid_all(r0_country:r1_country, c0_country:c1_country);
    unitid_all22(~country_mask) = 0;

    for pp = 1:numel(plant_ids)
        pid = plant_ids(pp);
        j = selected_j(pid);
        if j <= 0
            continue;
        end

        idx = cache.cost_idx_cell{pid};
        if isempty(idx) || j > numel(idx)
            continue;
        end
        radius = cache.costs(idx(j), 8);

        [m_all_box, n_all_box] = find(unitid_all22 == pid);
        if isempty(m_all_box)
            continue;
        end

        r0_box = min(m_all_box);
        r1_box = max(m_all_box);
        c0_box = min(n_all_box);
        c1_box = max(n_all_box);

        sub_unit = unitid22(r0_box:r1_box, c0_box:c1_box);
        sub_all = unitid_all22(r0_box:r1_box, c0_box:c1_box);

        centerx = cache.powerunit(pid,1) - r0_country + 1 - r0_box + 1;
        centery = cache.powerunit(pid,2) - c0_country + 1 - c0_box + 1;

        [m_unit, n_unit] = find(sub_unit == pid);
        if ~isempty(m_unit)
            z = floor(abs(m_unit - centerx) + abs(n_unit - centery) * 4) + 1;
            keep = z <= radius;
            if any(keep)
                global_r = m_unit(keep) + r0_box - 1 + r0_country - 1;
                global_c = n_unit(keep) + c0_box - 1 + c0_country - 1;
                unitid_lcoe(sub2ind(size(unitid_lcoe), global_r, global_c)) = pid;
            end
        end

        [m_unit_all, n_unit_all] = find(sub_all == pid);
        if ~isempty(m_unit_all)
            z_all = floor(abs(m_unit_all - centerx) + abs(n_unit_all - centery) * 4) + 1;
            keep_all = z_all <= radius;
            if any(keep_all)
                global_r_all = m_unit_all(keep_all) + r0_box - 1 + r0_country - 1;
                global_c_all = n_unit_all(keep_all) + c0_box - 1 + c0_country - 1;
                unitid_lcoe_all(sub2ind(size(unitid_lcoe_all), global_r_all, global_c_all)) = pid;
            end
        end
    end

    if mod(coun, 20) == 0 || coun == 192
        fprintf('    unitid country progress: %d / 192\n', coun);
    end
end
end
