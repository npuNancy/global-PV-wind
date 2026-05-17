fprintf('>>> 正在运行: E12_3_dp (DP版本)\n');
% E12_3 DP版本：使用动态规划替代原始的粗搜索+细搜索枚举
% DP 状态: dp(s, j) = 前 s 个阶段建到第 j 个电厂时的最小成本
% 复杂度: O(10 × N²) vs 原始 O(100^4)
tic
clear;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/initialcost_ratio_country_0111low_off.mat')  % offshorewind的成本与China的对比
zerotracker_year_country = ones(192,1)*2070;
% load('H:/world/data/zerotracker_year_country.mat'); %
% % year to achieve C neutrality of each country
% zerotracker_year_country(zerotracker_year_country<2040)=2040;
% zerotracker_year_country = ceil(zerotracker_year_country/10)*10
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/Country_classify.mat')
% 1:developed country; 2: developing country; 3: Least Developed Countries
Country_classify(Country_classify>=2)=2;
% load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/CP2020_country.mat'); % GW 2020
% 1 Nuclear, 2	Hydroelectricity,3 Tide and wave, 4 Hydroelectric pumped storage, 5 Geothermal,
% 6 Solar, 7 Wind, 8 Biomass and waste
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/CP_PV_ons_off2020.mat'); % MW 2020
% 1 Solar photovoltaic, 2 Onshore wind energy, 3 Offshore wind energy
CP_PV_ons_off2020_2 = CP_PV_ons_off2020;
CP_PV_ons_off2020 (CP_PV_ons_off2020==0)=NaN;
CP_mean = mean (CP_PV_ons_off2020,'omitnan');  % MW 2020
clear CP_PV_ons_off2020
CP_PV_ons_off2020 = CP_PV_ons_off2020_2;

% load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/powerdemand_monhour2060_eleoil.mat')  %  TWh/h
% p_all2060=sum(powerdemand_monhour2060_eleoil)'; % 	TWh/year
% clear powerdemand_monhour2060_eleoil
% load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/powerdemand_monhour2060_ele_xz2.mat')  %  TWh/h
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/powerdemand_monhour2060_ele_0327.mat')  %  TWh/h
% load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/powerdemand_monhour2060_ele_1112_2.mat')  %  TWh/h
p_all2060=sum(powerdemand_monhour2060_ele)'; % 	TWh/year
clear powerdemand_monhour2060_ele

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/ID_pro3.mat') % FID 	FIRST_ID_0  ID_country120_0214	FIRST_ID_1
for i = 1:1:192
    [m,n]=find(ID_pro(:,3)==i);
    FID_pro = unique(ID_pro(m,1));
    p_all2060_country(i,1) =sum(p_all2060(FID_pro+1,1));
    clear FID_pro
    % i
end
clear p_all2060
clear ID_pro

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp245/optpowerunit_PV_100GW_3_2_all2_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp245/powerunit_IX_PV_100GW_3_2_all2_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp245/powerunit_num_IX_PV_100GW_3_2_all2_5%_inilow.mat'); %
optpowerunit_PV(:,35) = 1;
optpowerunit_PV(:,40) = powerunit_IX_PV; % 电厂编号

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/ANS_ssp245/optpowerunit_onshorewind_100GW_3_2_all_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/ANS_ssp245/powerunit_IX_onshorewind_100GW_3_2_all_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/ANS_ssp245/powerunit_num_IX_onshorewind_100GW_3_2_all_5%_inilow.mat'); %
optpowerunit_onshorewind(:,35) = 2;
optpowerunit_onshorewind(:,40) = powerunit_IX_onshorewind; % 电厂编号


load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp245/optpowerunit_offshorewind_100GW_county_5%.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp245/powerunit_IX_offshorewind_100GW_county_5%.mat'); %
% load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/数据处理/unitid_lcoe_offshorewind1227_2_xz_100GW_county_5%.mat');
% unitid_lcoe_offshorewind = unitid_lcoe;
% clear unitid_lcoe
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp245/off_pro_IX_100GW_county_5%.mat'); %
% 1.power plant ID;2 country;3 pro;4 county

% clear off_pro_IX
optpowerunit_offshorewind(:,20)=optpowerunit_offshorewind(:,8);
optpowerunit_offshorewind(:,30)=optpowerunit_offshorewind(:,3)/1000; %MW
optpowerunit_offshorewind(:,35) = 3;
optpowerunit_offshorewind(:,40) = powerunit_IX_offshorewind; % 电厂编号

r_pv_world = sum(optpowerunit_PV(:,30))/sum(CP_PV_ons_off2020(:,1))
r_ons_world = sum(optpowerunit_onshorewind(:,30))/sum(CP_PV_ons_off2020(:,2))
r_off_world = sum(optpowerunit_offshorewind(:,30))/sum(CP_PV_ons_off2020(:,3))

for country =  1:1:192
    clear powerunit_IX;
    [id_m_pv,n]=find(powerunit_num_IX_PV(:,5)==country);
    [id_m_ons,n]=find(powerunit_num_IX_onshorewind(:,5)==country);
    [id_m_off,n]=find(off_pro_IX(:,2)==country);
    a(country,1) = sum(optpowerunit_PV(id_m_pv,1));
    a(country,2) = sum(optpowerunit_onshorewind(id_m_ons,1));
    a(country,3) = sum(optpowerunit_offshorewind(id_m_off,1));
    % country
end
Ph_country = sum(a,2);
% save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/optimized_Time/Ph_country_8_2070.mat','Ph_country'); % TWh/year

powerunit_num_IX_PV_ori = powerunit_num_IX_PV(:,5);
powerunit_num_IX_onshorewind_ori = powerunit_num_IX_onshorewind(:,5);
off_pro_IX_ori = off_pro_IX(:,2);

%
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/region_ID_new0811.mat'); %

a = zeros(size(powerunit_num_IX_PV,1),1);
b = zeros(size(powerunit_num_IX_onshorewind,1),1);
c = zeros(size(off_pro_IX,1),1);
for country =  1:1:192
    [m,n] = find(powerunit_num_IX_PV(:,5)==country);
    a(m,1) = region_ID(country,1);
    [m,n] = find(powerunit_num_IX_onshorewind(:,5)==country);
    b(m,1) = region_ID(country,1);
    [m,n] = find(off_pro_IX(:,2)==country);
    c(m,1) = region_ID(country,1);
end
powerunit_num_IX_PV(:,5)=a;
powerunit_num_IX_onshorewind(:,5)=b;
off_pro_IX(:,2)=c;
clear a
clear b
clear c
clear m

% for reg =  1:1:11
%     [m,n] = find(region_ID(:,1)==reg);
%     a(reg,:) = sum(CP_PV_ons_off2020(m,:));
%     b(reg,:) = sum(p_all2060_country(m,:));
% end
% clear CP_PV_ons_off2020
% clear p_all2060_country
% CP_PV_ons_off2020 = a;
% p_all2060_country = b;
% clear a
% clear b

%%
unit_PV_global = zeros(size(optpowerunit_PV,1),1);
unit_onshorewind_global = zeros(size(optpowerunit_onshorewind,1),1);
unit_offshorewind_global = zeros(size(optpowerunit_offshorewind,1),1);

%% 根据mineral计算的太阳能和风能在40年内最多建厂数目
% load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/index_mineral_pv_county0811_2_all.mat') % 按照成本排序后保留的PV电厂原始序号
% load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/index_mineral_ons_county0811_2_all.mat') % 按照成本排序后保留的onshorewind电厂原始序号
% load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/index_mineral_off_county0811_2_all.mat') % 按照成本排序后保留的offshorewind电厂原始序号
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/index_mineral_pv_county0811_2_all_CNfirst_5%_inilow_pro2_8_2070.mat') % 按照成本排序后保留的PV电厂原始序号
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/index_mineral_ons_county0811_2_all_CNfirst_5%_inilow_pro2_8_2070.mat') % 按照成本排序后保留的onshorewind电厂原始序号
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/index_mineral_off_county0811_2_all_CNfirst_5%_inilow_pro2_8_2070.mat') % 按照成本排序后保留的offshorewind电厂原始序号

[is,pos]=ismember(index_mineral_pv,optpowerunit_PV(:,40));
% is是与B大小一致的向量，如果在A中为1，不在为0
% pos是B中元素如果在A中出现，出现的位置。
optpowerunit_PV2 = optpowerunit_PV(pos,:);
powerunit_num_IX_PV2 = powerunit_num_IX_PV(pos,:);
powerunit_num_IX_PV_ori2 = powerunit_num_IX_PV_ori(pos,:);
clear optpowerunit_PV
clear powerunit_num_IX_PV
clear powerunit_num_IX_PV_ori
optpowerunit_PV = optpowerunit_PV2;
powerunit_num_IX_PV = powerunit_num_IX_PV2;
powerunit_num_IX_PV_ori = powerunit_num_IX_PV_ori2;
clear powerunit_num_IX_PV_ori2
clear optpowerunit_PV2
clear powerunit_num_IX_PV2
clear index_mineral_pv

[is,pos]=ismember(index_mineral_ons,optpowerunit_onshorewind(:,40));
optpowerunit_onshorewind2 = optpowerunit_onshorewind(pos,:);
powerunit_num_IX_onshorewind2 = powerunit_num_IX_onshorewind(pos,:);
powerunit_num_IX_onshorewind_ori2 = powerunit_num_IX_onshorewind_ori(pos,:);
clear powerunit_num_IX_onshorewind_ori
clear optpowerunit_onshorewind
clear powerunit_num_IX_onshorewind
optpowerunit_onshorewind = optpowerunit_onshorewind2;
powerunit_num_IX_onshorewind = powerunit_num_IX_onshorewind2;
powerunit_num_IX_onshorewind_ori = powerunit_num_IX_onshorewind_ori2;
clear optpowerunit_onshorewind2
clear powerunit_num_IX_onshorewind2
clear index_mineral_ons
clear powerunit_num_IX_onshorewind_ori2

[is,pos]=ismember(index_mineral_off,optpowerunit_offshorewind(:,40));
optpowerunit_offshorewind2 = optpowerunit_offshorewind(pos,:);
off_pro_IX2 = off_pro_IX(pos,:);
off_pro_IX_ori2 = off_pro_IX_ori(pos,:);
clear off_pro_IX_ori
clear optpowerunit_offshorewind
clear off_pro_IX
optpowerunit_offshorewind = optpowerunit_offshorewind2;
off_pro_IX = off_pro_IX2;
off_pro_IX_ori = off_pro_IX_ori2;
clear off_pro_IX_ori2
clear optpowerunit_offshorewind2
clear powerunit_num_IX_onshorewind2
clear off_pro_IX2

sum(optpowerunit_PV(:,1))+sum(optpowerunit_onshorewind(:,1))+sum(optpowerunit_offshorewind(:,1))
% powerunit_country_IX = [powerunit_num_IX_PV_ori;powerunit_num_IX_onshorewind_ori;off_pro_IX_ori];
%%
learnprice_region = zeros(192,6);
cost_all2020_cou = zeros(192,1);
cost_ave_cou = zeros(192,1);
costmin_cou = zeros(192,1);
% unitid_s1_PV=zeros(21600,43200);
% unitid_s1_onshorewind=zeros(21600,43200);
% unitid_s1_offshorewind=zeros(21600,43200);
for country = 1:1:192
    % === 防御性清理：防止跨国残留数据污染 ===
    optpowerunit_IX = [];
    powerunit_IX = [];
    unitmin = [];
    penemin = [];
    penemin_real = [];
    unit2 = [];
    pene = [];
    pene_real = [];

    [id_m_off,n]=find(off_pro_IX_ori(:,1)==country);
    optpowerunit = [optpowerunit_offshorewind(id_m_off,:)];
    numpowerunit_off(country,1) = size(optpowerunit,1);
    if ~isempty(optpowerunit)
        [B,IX]=sort(optpowerunit(:,20),1);
        numpowerunit = size(optpowerunit,1);
        for i=1:numpowerunit
            i2=IX(i);
            powerunit_IX(i,1)=i2;
            optpowerunit_IX(i,1:40)=optpowerunit(i2,1:40); % lat lon
        end

        power_country(country,1) = sum(optpowerunit_IX(:,1));

        % offhorewind
        if Country_classify(country)==1 % developed country 发达国家
            LR_offshorewind1 = 0.073; %0.18; % 0.37; %  0.37 PV module
            LR_offshorewind2= 0.1643;
        else
            LR_offshorewind1 = 0.122; %0.18; % 0.37; %  0.37 PV module
            LR_offshorewind2= 0.25;
        end
        CP0_offshorewind = CP_PV_ons_off2020(country,3); % 8990;% 11130; % MW
        CP_offshorewind = zeros(numpowerunit,1);
        CP_offshorewind(1,1) = CP0_offshorewind;
        for i = 1: numpowerunit
            if optpowerunit_IX(i,35)==3
                CP_offshorewind(i+1,1) =  CP_offshorewind(i,1) + optpowerunit_IX(i,30);
            else
                CP_offshorewind(i+1,1) =  CP_offshorewind(i,1);
            end
        end
        CP0_offshorewind_cum = CP_offshorewind(2:end,1)-CP0_offshorewind;
        if CP0_offshorewind<CP_mean(3)
            CP0_offshorewind = CP_mean(3);
        end
        r_offshorewind = CP_offshorewind./CP0_offshorewind;
        r_offshorewind(r_offshorewind<1)=1;
        for i = 1:size(CP_offshorewind,1)-1
            CP_offshorewind22(i,1) = CP_offshorewind(i+1,1)-CP_offshorewind(1,1);
            CP_offshorewind22(i,2) = (CP_offshorewind(i+1,1)-CP_offshorewind(1,1))/(CP_offshorewind(end,1)-CP_offshorewind(1,1));
        end

        % CP_offshorewind=CP_offshorewind;

        for i = 1:size(r_offshorewind,1)
            LR_offshorewind(i,1) = LR_offshorewind1;
            learnprice_offshorewind(i,1) = (r_offshorewind(i,1)).^(log(1- LR_offshorewind(i,1))/log(2));
            LR_offshorewind_2(i,1) = LR_offshorewind2;
            learnprice_offshorewind_2(i,1) = (r_offshorewind(i,1)).^(log(1- LR_offshorewind_2(i,1))/log(2));
        end
        clear LR_offshorewind
        clear LR_offshorewind_2
        learnprice_offshorewind(find(isnan(learnprice_offshorewind)==1))=1;
        learnprice_offshorewind_2(find(isnan(learnprice_offshorewind_2)==1))=1;
        learnprice_region(country,5)=learnprice_offshorewind(end);
        learnprice_region(country,6)=learnprice_offshorewind_2(end);

        cost_offshorewind = zeros(numpowerunit,10);
        cost_storage_offshorewind = zeros(numpowerunit,1);
        if optpowerunit_IX(1,35)==3
            cost_offshorewind(1,6:10) =  optpowerunit_IX(1,6:10);
        end
        for i = 2: numpowerunit
            if optpowerunit_IX(i,35)==3
                cost_offshorewind(i,6:10) =  cost_offshorewind(i-1,6:10) + optpowerunit_IX(i,6:10);
            else
                cost_offshorewind(i,6:10) =  cost_offshorewind(i-1,6:10);
            end
        end
        clear CP_offshorewind
        clear CP0_offshorewind
        %%
        P_PV111= zeros(numpowerunit,1);
        P_onshorewind111= zeros(numpowerunit,1);
        P_offshorewind111= zeros(numpowerunit,1);
        for i = 1: numpowerunit
            if optpowerunit_IX(i,35)==1
                P_PV111(i,1) =  optpowerunit_IX(i,1);
            else if optpowerunit_IX(i,35)==2
                    P_onshorewind111(i,1) =  optpowerunit_IX(i,1);
            else if optpowerunit_IX(i,35)==3
                    P_offshorewind111(i,1) =  optpowerunit_IX(i,1);
            end
            end
            end
        end
        P_ratio_3type(:,1) = cumsum(P_PV111)./p_all2060_country(country,1);
        P_ratio_3type(:,2) = cumsum(P_onshorewind111)./p_all2060_country(country,1);
        P_ratio_3type(:,3) = cumsum(P_offshorewind111)./p_all2060_country(country,1);
        %
        optpowerunit1= zeros(numpowerunit,30);
        optpowerunit1(1,30)=optpowerunit_IX(1,30);
        optpowerunit1(1,1)=optpowerunit_IX(1,1);

        for i=2:numpowerunit
            optpowerunit1(i,30)=optpowerunit1(i-1,30)+optpowerunit_IX(i,30); % cumulative capacity
            optpowerunit1(i,1)=optpowerunit1(i-1,1)+optpowerunit_IX(i,1); % electricity generation, TWh/year
        end
        optpowerunit_IX(:,36)=optpowerunit1(:,30)/optpowerunit1(end,30);
        pe_ratio = optpowerunit1(:,1)/p_all2060_country(country,1);
        costmin=1e18;
        % costmax = 0;
        module_price_offshore = 1.008; % USD/W

        % === DP 优化：替代原始的粗搜索(5阶段) + 细搜索(10阶段) ===
        NUM_STAGES = (zerotracker_year_country(country)-2020)/5;
        N = numpowerunit;
        unitmin = zeros(NUM_STAGES, 1);

        if N == 1
            unitmin = ones(NUM_STAGES, 1);
        elseif optpowerunit1(end, 30) == 0 || isnan(optpowerunit1(end, 30))
            unitmin = round(linspace(1, N, NUM_STAGES))';
            unitmin(end) = N;
            fprintf('country=%d: E12_3 DP fallback (zero total capacity), numpowerunit=%d\n', country, N);
        else
            % Offshore wind cost: col 6 (investment), col 7 (O&M)
            c6 = cost_offshorewind(:,6);
            c7 = cost_offshorewind(:,7);
            mpo = module_price_offshore;  % 1.008 (constant)
            cp_cum = CP0_offshorewind_cum(:,1);

            dp = inf(NUM_STAGES, N+1);
            par = zeros(NUM_STAGES, N+1);

            % 基础情况: 阶段 1
            dp(1, 1) = 0;
            for j = 1:N
                dp(1, j+1) = c6(j) + c7(j);
            end

            % 递推: 阶段 2..NUM_STAGES
            for s = 2:NUM_STAGES
                for j = 0:N
                    best = inf;
                    best_i = -1;
                    for i = 0:j
                        if dp(s-1, i+1) == inf, continue; end

                        if i == j
                            seg_c = 0;
                        elseif i == 0
                            seg_c = c6(j) + c7(j);
                        else
                            % 1. module cost: module_price * delta_capacity * learnprice
                            aa = mpo * (cp_cum(j) - cp_cum(i)) * learnprice_offshorewind(i);
                            % 2. other investment: (delta_c6 - module_cost) * learnprice_2
                            aa2 = ((c6(j) - c6(i)) - mpo * (cp_cum(j) - cp_cum(i))) * learnprice_offshorewind_2(i);
                            % 3. O&M cost: delta_c7 (no learning)
                            aa3 = c7(j) - c7(i);
                            seg_c = aa + aa2 + aa3;
                        end

                        total = dp(s-1, i+1) + seg_c;
                        if total < best
                            best = total;
                            best_i = i;
                        end
                    end
                    dp(s, j+1) = best;
                    par(s, j+1) = best_i;
                end
            end

            % 回溯
            if dp(NUM_STAGES, N+1) == inf || isnan(dp(NUM_STAGES, N+1))
                unitmin = round(linspace(1, N, NUM_STAGES))';
                unitmin(end) = N;
                fprintf('country=%d: E12_3 DP fallback (no valid solution), numpowerunit=%d\n', country, N);
            else
                cur = N;
                for s = NUM_STAGES:-1:1
                    unitmin(s) = cur;
                    cur = par(s, cur+1);
                end
                unitmin(end) = N;
            end
        end

        % 验证 unitmin
        if numel(unitmin) ~= NUM_STAGES || unitmin(end) ~= N
            fprintf('country=%d: E12_3 unitmin validation failed\n', country);
            unitmin = round(linspace(1, N, NUM_STAGES))';
            unitmin(end) = N;
        end


        %%
        unit_PV=[];
        unit_onshorewind=[];
        unit_offshorewind=[];
        for i = 1:size(powerunit_IX,1)
            %     aa=powerunit_IX(i);
            aa=i;
            bb=optpowerunit_IX(aa,40);
            if optpowerunit_IX(aa,35) ==1
                unit_PV(bb,1)=i;% 排序之前的
            end
            if optpowerunit_IX(aa,35) ==2
                unit_onshorewind(bb,1)=i;% 排序之前的
            end
            if optpowerunit_IX(aa,35) ==3
                unit_offshorewind(bb,1)=i;% 排序之前的
            end
            %     i
        end

        if ~isempty(unit_PV)
            unit_PV(unit_PV<=unitmin(1,1)& unit_PV>0)=1;
            unit_PV(unit_PV<=unitmin(2,1)& unit_PV>unitmin(1,1))=2;
            unit_PV(unit_PV<=unitmin(3,1)& unit_PV>unitmin(2,1))=3;
            unit_PV(unit_PV<=unitmin(4,1)& unit_PV>unitmin(3,1))=4;
            unit_PV(unit_PV<=unitmin(5,1)& unit_PV>unitmin(4,1))=5;
            unit_PV(unit_PV<=unitmin(6,1)& unit_PV>unitmin(5,1))=6;
            unit_PV(unit_PV<=unitmin(7,1)& unit_PV>unitmin(6,1))=7;
            unit_PV(unit_PV<=unitmin(8,1)& unit_PV>unitmin(7,1))=8;
            unit_PV(unit_PV<=unitmin(9,1)& unit_PV>unitmin(8,1))=9;
            unit_PV(unit_PV<=unitmin(10,1)& unit_PV>unitmin(9,1))=10;
        end
        if ~isempty(unit_onshorewind)
            unit_onshorewind(unit_onshorewind<=unitmin(1,1)& unit_onshorewind>0)=1;
            unit_onshorewind(unit_onshorewind<=unitmin(2,1)& unit_onshorewind>unitmin(1,1))=2;
            unit_onshorewind(unit_onshorewind<=unitmin(3,1)& unit_onshorewind>unitmin(2,1))=3;
            unit_onshorewind(unit_onshorewind<=unitmin(4,1)& unit_onshorewind>unitmin(3,1))=4;
            unit_onshorewind(unit_onshorewind<=unitmin(5,1)& unit_onshorewind>unitmin(4,1))=5;
            unit_onshorewind(unit_onshorewind<=unitmin(6,1)& unit_onshorewind>unitmin(5,1))=6;
            unit_onshorewind(unit_onshorewind<=unitmin(7,1)& unit_onshorewind>unitmin(6,1))=7;
            unit_onshorewind(unit_onshorewind<=unitmin(8,1)& unit_onshorewind>unitmin(7,1))=8;
            unit_onshorewind(unit_onshorewind<=unitmin(9,1)& unit_onshorewind>unitmin(8,1))=9;
            unit_onshorewind(unit_onshorewind<=unitmin(10,1)& unit_onshorewind>unitmin(9,1))=10;
        end
        if ~isempty(unit_offshorewind)
            unit_offshorewind(unit_offshorewind<=unitmin(1,1)& unit_offshorewind>0)=1;
            unit_offshorewind(unit_offshorewind<=unitmin(2,1)& unit_offshorewind>unitmin(1,1))=2;
            unit_offshorewind(unit_offshorewind<=unitmin(3,1)& unit_offshorewind>unitmin(2,1))=3;
            unit_offshorewind(unit_offshorewind<=unitmin(4,1)& unit_offshorewind>unitmin(3,1))=4;
            unit_offshorewind(unit_offshorewind<=unitmin(5,1)& unit_offshorewind>unitmin(4,1))=5;
            unit_offshorewind(unit_offshorewind<=unitmin(6,1)& unit_offshorewind>unitmin(5,1))=6;
            unit_offshorewind(unit_offshorewind<=unitmin(7,1)& unit_offshorewind>unitmin(6,1))=7;
            unit_offshorewind(unit_offshorewind<=unitmin(8,1)& unit_offshorewind>unitmin(7,1))=8;
            unit_offshorewind(unit_offshorewind<=unitmin(9,1)& unit_offshorewind>unitmin(8,1))=9;
            unit_offshorewind(unit_offshorewind<=unitmin(10,1)& unit_offshorewind>unitmin(9,1))=10;
        end


        [m,n]=find(unit_PV~=0);
        if ~isempty(m)
            unit_PV_global(m,1)=unit_PV(m,1);
        end
        [m,n]=find(unit_onshorewind~=0);
        if ~isempty(m)
            unit_onshorewind_global(m,1)=unit_onshorewind(m,1);
        end
        [m,n]=find(unit_offshorewind~=0);
        if ~isempty(m)
            unit_offshorewind_global(m,1)=unit_offshorewind(m,1);
        end

        % 验证 unit_offshorewind_global 值域
        bad = find(unit_offshorewind_global ~= 0 & (unit_offshorewind_global < 1 | unit_offshorewind_global > NUM_STAGES));
        if ~isempty(bad)
            fprintf('country=%d: WARNING unit_offshorewind_global %d values outside [1,%d], clamping\n', country, numel(bad), NUM_STAGES);
            unit_offshorewind_global(bad) = 0;
        end

        clear powerunit_IX;
        clear optpowerunit_IX;
        clear learnprice_PV;
        clear learnprice_PV_2;
        clear CP_PV22;
        clear learnprice_onshorewind;
        clear learnprice_onshorewind_2;
        clear CP_onshorewind22;
        clear CP_offshorewind22;
        clear learnprice_offshorewind;
        clear learnprice_offshorewind_2;
        clear P_ratio_3type
        clear unit_PV;
        clear unit_onshorewind;
        clear unit_offshorewind;
        clear penex;
        clear pene_real;
        clear pene;
        clear penex_real;
        clear penemin_real;
        clear P_ratio_3type;clear pe_ratio

        clear pene_reg;
        clear costmax1;
        clear costmin1
        clear penemax1
        clear penemin1
        % country
    end

end
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/3power_country_region_county0811_all_country_5%_LRglobal_inilow_off_pro20702_8_2070.mat','power_country'); % TWh/year
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/3unit_offshorewind_region_county0811_all_country_5%_LRglobal_inilow_off_pro20702_8_2070.mat','unit_offshorewind_global');
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/learnprice_region_county0811_all_country_5%_LRglobal_inilow_off_pro20702_8_2070.mat','learnprice_region'); % 10 regions * 6
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/cost_all2020_cou_off_pro20702_8_2070.mat','cost_all2020_cou');
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/cost_ave_cou_off_pro20702_8_2070.mat','cost_ave_cou'); % 10 regions * 6
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/costmin_cou_off_pro20702_8_2070.mat','costmin_cou'); %
fprintf('<<< 运行完成: E12_3_dp (DP版本)\n');
