function total_installed_capa = E5_opt_energy_grids_offshorewind_1227_100GW_5_fast(Relax_factor, save_output, ans_dir)
% E5_opt_energy_grids_offshorewind_1227_100GW_5_fast.m
% -------------------------------------------------------------------------
% Fast / final-save version of E5_opt_energy_grids_offshorewind_1227_100GW_5.m.
%
% Usage in binary search:
%   total_installed_capa = E5_opt_energy_grids_offshorewind_1227_100GW_5_fast(Relax_factor, false, BS_ANS);
%
% Usage after convergence:
%   total_installed_capa = E5_opt_energy_grids_offshorewind_1227_100GW_5_fast(Relax_factor, true, BS_ANS);
%
% Offshore wind has a fundamentally different structure from PV/Onshore:
%   - Iterates over country IDs (bb1) rather than 1:192
%   - Capacity in kW (cap limit 10^8 kW = 100 GW)
%   - Different cost column layout in costunits_offshorewind
%   - Scaling factor r when even the first step exceeds the cap
%   - Grid is 21600x43200 (half-degree global)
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
    ans_dir = '/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp585';
end

fprintf('>>> Running E5 fast Offshorewind. Relax_factor = %.6f, save_output = %d\n', Relax_factor, logical(save_output));

t_start = tic;
cache = load_basic_cache(ans_dir);
[powers, off_ID, selected_step, selected_r] = compute_powers_offshore(Relax_factor, cache);
total_installed_capa = sum(powers(:,3)) / 1000;  % kW -> MW

if save_output
    write_final_outputs(ans_dir, cache, powers, off_ID, selected_step, selected_r);
end

fprintf('<<< E5 fast Offshorewind done. Total capacity = %.0f MW (%.2f GW). Elapsed %.1f s\n', ...
    total_installed_capa, total_installed_capa/1000, toc(t_start));

if nargout == 0
    assignin('caller', 'total_installed_capa', total_installed_capa);
    assignin('caller', 'powers', powers);
end
end

function cache = load_basic_cache(ans_dir)
persistent CACHED CACHE_ANS_DIR

if ~isempty(CACHED) && strcmp(CACHE_ANS_DIR, ans_dir)
    cache = CACHED;
    return;
end

fprintf('  Loading E5 Offshorewind basic inputs and building index cache...\n');

data_dir = '/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data';

S = load(fullfile(data_dir, 'discount_country.mat'));
discount = S.discount / 100;
discount(35) = 0.05;

S = load(fullfile(data_dir, 'fossilfuel_emissionfactor.mat'));
fossilfuel_emissionfactor = S.fossilfuel_emissionfactor;

S = load(fullfile(data_dir, 'initialcost_ratio_country_0111low_off.mat'));
initialcost_ratio_country = S.initialcost_ratio_country;

S = load(fullfile(data_dir, 'pro_county.mat'));
pro_county = S.pro_county;

S = load(fullfile(data_dir, 'dist_id_country120_1227_xz_county.mat'));
dist_id_country120 = S.dist_id_country120;

bb = unique(dist_id_country120);
bb1 = bb(2:end,1);  % unique country IDs (excluding background)

S = load(fullfile(ans_dir, 'costunits_offshorewind1227_xz2_xz_county.dat'), '-mat');
costunits_offshorewind = S.costunits_offshorewind;

numpowerunit = size(unique(costunits_offshorewind(:,1)), 1);

module_price = 1.008;  % USD/W
rmb2us = 1/6.8967;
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

% Pre-group costunits by country, then by plant
% country_idx{coun_pos} = struct with plant_ids, plant_cost_rows, plant_pro_ids
n_bb1 = numel(bb1);
country_idx = cell(n_bb1, 1);
for cc = 1:n_bb1
    country_id = bb1(cc);
    rows = find(costunits_offshorewind(:,9) == country_id);
    if isempty(rows)
        country_idx{cc} = [];
        continue;
    end
    cu_sub = costunits_offshorewind(rows, :);
    plant_ids = unique(cu_sub(:,1));
    plant_pro_ids = unique(cu_sub(:,8));

    % Build per-plant cost row mapping
    plant_cells = cell(numel(plant_ids), 1);
    for pi = 1:numel(plant_ids)
        plant_cells{pi} = rows(cu_sub(:,1) == plant_ids(pi));
    end

    % Map pro IDs to province codes
    [is, pos] = ismember(plant_pro_ids, pro_county(:,2));
    pppppp = pro_county(pos, 1);

    country_idx{cc}.country_id = country_id;
    country_idx{cc}.plant_ids = plant_ids;
    country_idx{cc}.plant_cells = plant_cells;
    country_idx{cc}.plant_pro_ids = plant_pro_ids;
    country_idx{cc}.pppppp = pppppp;
end

cache.ans_dir = ans_dir;
cache.data_dir = data_dir;
cache.fossilfuel_emissionfactor = fossilfuel_emissionfactor;
cache.initialcost_ratio_country = initialcost_ratio_country;
cache.pro_county = pro_county;
cache.bb1 = bb1;
cache.costunits_offshorewind = costunits_offshorewind;
cache.numpowerunit = numpowerunit;
cache.discount1yr = discount1yr;
cache.degrat1yr = degrat1yr;
cache.country_idx = country_idx;
cache.module_price = module_price;
cache.OMratio_substation = 0.03;
cache.CO2_C = 0.2727;

CACHED = cache;
CACHE_ANS_DIR = ans_dir;
end

function [powers, off_ID, selected_step, selected_r] = compute_powers_offshore(Relax_factor, cache)

numpowerunit = cache.numpowerunit;
powers = zeros(numpowerunit, 10);
off_ID = zeros(numpowerunit, 4);
selected_step = zeros(numpowerunit, 1);
selected_r = ones(numpowerunit, 1);

costunits_offshorewind = cache.costunits_offshorewind;
fossilfuel_emissionfactor = cache.fossilfuel_emissionfactor;
initialcost_ratio_country = cache.initialcost_ratio_country;
discount1yr = cache.discount1yr;
degrat1yr = cache.degrat1yr;
module_price = cache.module_price;
OMratio_substation = cache.OMratio_substation;
CO2_C = cache.CO2_C;
bb1 = cache.bb1;

nnnnp = 1;

for cc = 1:numel(bb1)
    country_id = bb1(cc);
    ci = cache.country_idx{cc};
    if isempty(ci)
        continue;
    end

    plant_ids = ci.plant_ids;
    plant_cells = ci.plant_cells;
    pppppp = ci.pppppp;
    mmmmmm = ci.plant_pro_ids;

    % Build off_ID rows
    n_plants_in_country = numel(plant_ids);
    off_ID(nnnnp:nnnnp+n_plants_in_country-1, 1) = plant_ids;
    off_ID(nnnnp:nnnnp+n_plants_in_country-1, 2) = country_id;
    off_ID(nnnnp:nnnnp+n_plants_in_country-1, 3) = pppppp;
    off_ID(nnnnp:nnnnp+n_plants_in_country-1, 4) = mmmmmm;
    nnnnp = nnnnp + n_plants_in_country;

    for pi = 1:n_plants_in_country
        pid = plant_ids(pi);
        idx = plant_cells{pi};
        if isempty(idx)
            continue;
        end

        cu = costunits_offshorewind(idx, :);
        elec  = cu(:,5) / 1e9;                       % TWh/year
        cost  = cu(:,4) .* initialcost_ratio_country(country_id, 1);  % million dollar
        cp    = cu(:,3);                               % kW
        area  = cu(:,6);                               % km2
        steps = cu(:,2);                               % distance step

        cum_elec = cumsum(elec);
        cum_cost = cumsum(cost);
        cum_cp   = cumsum(cp);
        cum_area = cumsum(area);
        cum_co2  = cumsum(-elec .* fossilfuel_emissionfactor(country_id,1) .* CO2_C);
        cum_mod  = cumsum(cp .* 1000 .* module_price / 1e6 .* initialcost_ratio_country(country_id,1));

        cost_with_om = cum_cost .* (1 + OMratio_substation * discount1yr(country_id,1));
        mod_with_om  = cum_mod .* (1 + OMratio_substation * discount1yr(country_id,1));

        lcoe = (Relax_factor + cost_with_om) ./ cum_elec ./ degrat1yr(country_id,1) / 1000;

        [~, jopt] = min(lcoe);
        if isempty(jopt) || jopt < 1
            continue;
        end

        % Cap logic: 10^8 kW
        jj = jopt;
        r  = 1;
        if cum_cp(jopt) > 1e8
            feasible = find(cum_cp <= 1e8);
            if ~isempty(feasible)
                [~, local_pos] = min(lcoe(feasible));
                jj = feasible(local_pos);
                r = 1;
            else
                r = 1e8 / cum_cp(1);
                cum_elec(1)  = cum_elec(1)  .* r;
                cum_cost(1)  = cum_cost(1)  .* r;
                cp(1)        = cp(1)        .* r;
                cum_cp(1)    = cum_cp(1)    .* r;
                area(1)      = area(1)      .* r;
                cum_area(1)  = cum_area(1)  .* r;
                cum_co2(1)   = cum_co2(1)   .* r;
                cost_with_om(1) = cost_with_om(1) .* r;
                cum_mod(1)   = cum_mod(1)   .* r;
                mod_with_om(1) = mod_with_om(1) .* r;
                jj = 1;
            end
        end

        powers(pid, 1)  = cum_elec(jj);
        powers(pid, 2)  = cum_cost(jj);
        powers(pid, 3)  = cum_cp(jj);
        powers(pid, 4)  = cum_area(jj);
        powers(pid, 5)  = cum_co2(jj);
        powers(pid, 6)  = cost_with_om(jj);
        powers(pid, 9)  = cum_mod(jj);
        powers(pid, 10) = mod_with_om(jj);

        selected_step(pid) = steps(jj);
        selected_r(pid)    = r;
    end
end
end

function write_final_outputs(ans_dir, cache, powers, off_ID, selected_step, selected_r)

out_dir = fullfile(ans_dir, 'tmp');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

fprintf('  Final-save: loading grid data for offshore unitid_lcoe...\n');

data_dir = cache.data_dir;

S = load(fullfile(ans_dir, 'ID_dist_offshore120_1227_xz2_xz_county.mat'));
ID_dist_offshore120 = S.ID_dist_offshore120;

S = load(fullfile(data_dir, 'S_offshorewind_1227_xzz_county.mat'));
S_offshorewind = S.S_offshorewind;

S = load(fullfile(data_dir, 'dist_id_pro120_1227_xz_county.mat'));
dist_id_pro120 = S.dist_id_pro120;

% Build dist_id_pro120_1 (masked to valid offshore areas)
dist_id_pro120_1 = ones(21600,43200)*(-1);
[m,n] = find(S_offshorewind ~= 0);
dist_id_pro120_1(sub2ind(size(dist_id_pro120_1), m, n)) = dist_id_pro120(sub2ind(size(dist_id_pro120), m, n));
clear dist_id_pro120 S_offshorewind

% Load country grid
S = load(fullfile(data_dir, 'dist_id_country120_1227_xz_county.mat'));
dist_id_country120 = S.dist_id_country120;

offshorewind_power_lcoemin = zeros(21600,43200);
unitid_lcoe = ones(21600,43200)*(-1);
position_off = zeros(cache.numpowerunit, 2);
r_unitid_lcoe = zeros(cache.numpowerunit, 1);

bb1 = cache.bb1;

for cc = 1:numel(bb1)
    country_id = bb1(cc);
    ci = cache.country_idx{cc};
    if isempty(ci)
        continue;
    end

    plant_ids = ci.plant_ids;
    mmmmmm = ci.plant_pro_ids;

    [mmm1, nnn1] = find(dist_id_country120 == country_id);
    if isempty(mmm1)
        continue;
    end

    mm1m = min(min(mmm1));
    nnn1m = min(min(nnn1));
    r1m = max(max(mmm1));
    c1m = max(max(nnn1));

    dist_id_pro120_2 = ones(r1m-mm1m+1, c1m-nnn1m+1)*(-1);
    ID_dist_offshore120_2 = zeros(r1m-mm1m+1, c1m-nnn1m+1);

    dist_id_pro120_2(sub2ind(size(dist_id_pro120_2), mmm1-mm1m+1, nnn1-nnn1m+1)) = ...
        dist_id_pro120_1(sub2ind(size(dist_id_pro120_1), mmm1, nnn1));
    ID_dist_offshore120_2(sub2ind(size(ID_dist_offshore120_2), mmm1-mm1m+1, nnn1-nnn1m+1)) = ...
        ID_dist_offshore120(sub2ind(size(ID_dist_offshore120), mmm1, nnn1));

    for pi = 1:numel(plant_ids)
        pid = plant_ids(pi);
        pro_id = mmmmmm(pi);
        step_val = selected_step(pid);
        r_val = selected_r(pid);

        r_unitid_lcoe(pid) = r_val;

        [m_pts, n_pts] = find(dist_id_pro120_2 == pro_id & ID_dist_offshore120_2 <= step_val);
        if ~isempty(m_pts)
            offshorewind_power_lcoemin(sub2ind(size(offshorewind_power_lcoemin), ...
                m_pts+mm1m-1, n_pts+nnn1m-1)) = powers(pid, 1);
            unitid_lcoe(sub2ind(size(unitid_lcoe), ...
                m_pts+mm1m-1, n_pts+nnn1m-1)) = pid;

            position_off(pid, 1) = mean(m_pts + mm1m - 1);
            [~, idx_m] = min(abs(m_pts - mean(m_pts)));
            n1 = n_pts(idx_m);
            [~, idx_n] = min(abs(n1 - mean(n1)));
            position_off(pid, 2) = (n1(idx_n) + nnn1m - 1) / 4;
        end
    end

    if mod(cc, 20) == 0 || cc == numel(bb1)
        fprintf('    unitid country progress: %d / %d\n', cc, numel(bb1));
    end
end

clear dist_id_pro120_1 ID_dist_offshore120 dist_id_country120 dist_id_pro120_2 ID_dist_offshore120_2

% Save all output files
save(fullfile(out_dir, 'off_ID_county_5%_100GW_.mat'), 'off_ID', '-v7.3');
save(fullfile(out_dir, 'position_off_100GW_county_5%.mat'), 'position_off', '-v7.3');
save(fullfile(out_dir, 'r_unitid_lcoe_100GW_county_5%.mat'), 'r_unitid_lcoe', '-v7.3');
save(fullfile(out_dir, 'powers_offshorewind1227_2_xz_100GW_county_5%.mat'), 'powers', '-v7.3');

lcoe_offshorewind = powers(:,8);
save(fullfile(out_dir, 'lcoe_offshorewind1227_2_xz_100GW_county_5%.mat'), 'lcoe_offshorewind', '-v7.3');
save(fullfile(out_dir, 'unitid_lcoe_offshorewind1227_2_xz_100GW_county_5%.mat'), 'unitid_lcoe', '-v7.3');
save(fullfile(out_dir, 'offshorewind_power_lcoemin1227_2_xz_100GW_county_5%.mat'), 'offshorewind_power_lcoemin', '-v7.3');

fprintf('  All offshore output files saved.\n');
end
