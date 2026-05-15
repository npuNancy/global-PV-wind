fprintf('>>> 正在运行: E12_3_labatu_notransstorage_region_off_country_LRglobal_dp.m\n');
% 实际各国learning rate，当为nan和inf时和全球统一
clear;
total_tic = tic;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/initialcost_ratio_country_0111low_off.mat')  % offshorewind的成本与China的对比
zerotracker_year_country = ones(192,1)*2070;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/Country_classify.mat')
Country_classify(Country_classify>=2)=2;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/CP_PV_ons_off2020.mat'); % MW 2020
CP_PV_ons_off2020_2 = CP_PV_ons_off2020;
CP_PV_ons_off2020 (CP_PV_ons_off2020==0)=NaN;
CP_mean = mean (CP_PV_ons_off2020,'omitnan');  % MW 2020
clear CP_PV_ons_off2020
CP_PV_ons_off2020 = CP_PV_ons_off2020_2;

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/powerdemand_monhour2060_ele_0327.mat')  %  TWh/h
p_all2060=sum(powerdemand_monhour2060_ele)'; % 	TWh/year
clear powerdemand_monhour2060_ele

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/ID_pro3.mat')
for i = 1:1:192
    [m,n]=find(ID_pro(:,3)==i);
    FID_pro = unique(ID_pro(m,1));
    p_all2060_country(i,1) =sum(p_all2060(FID_pro+1,1));
    clear FID_pro
end
clear p_all2060
clear ID_pro

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/optpowerunit_PV_100GW_3_2_all2_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/powerunit_IX_PV_100GW_3_2_all2_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/powerunit_num_IX_PV_100GW_3_2_all2_5%_inilow.mat'); %
optpowerunit_PV(:,35) = 1;
optpowerunit_PV(:,40) = powerunit_IX_PV; % 电厂编号

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/ANS_ssp126/optpowerunit_onshorewind_100GW_3_2_all_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/ANS_ssp126/powerunit_IX_onshorewind_100GW_3_2_all_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/ANS_ssp126/powerunit_num_IX_onshorewind_100GW_3_2_all_5%_inilow.mat'); %
optpowerunit_onshorewind(:,35) = 2;
optpowerunit_onshorewind(:,40) = powerunit_IX_onshorewind; % 电厂编号

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp126/optpowerunit_offshorewind_100GW_county_5%.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp126/powerunit_IX_offshorewind_100GW_county_5%.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp126/off_pro_IX_100GW_county_5%.mat'); %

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
end
Ph_country = sum(a,2);

powerunit_num_IX_PV_ori = powerunit_num_IX_PV(:,5);
powerunit_num_IX_onshorewind_ori = powerunit_num_IX_onshorewind(:,5);
off_pro_IX_ori = off_pro_IX(:,2);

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
clear a b c m

%%
unit_PV_global = zeros(size(optpowerunit_PV,1),1);
unit_onshorewind_global = zeros(size(optpowerunit_onshorewind,1),1);
unit_offshorewind_global = zeros(size(optpowerunit_offshorewind,1),1);

%% 根据mineral计算的太阳能和风能在40年内最多建厂数目
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/index_mineral_pv_county0811_2_all_CNfirst_5%_inilow_pro2_8_2070.mat')
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/index_mineral_ons_county0811_2_all_CNfirst_5%_inilow_pro2_8_2070.mat')
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/index_mineral_off_county0811_2_all_CNfirst_5%_inilow_pro2_8_2070.mat')

[is,pos]=ismember(index_mineral_pv,optpowerunit_PV(:,40));
optpowerunit_PV2 = optpowerunit_PV(pos,:);
powerunit_num_IX_PV2 = powerunit_num_IX_PV(pos,:);
powerunit_num_IX_PV_ori2 = powerunit_num_IX_PV_ori(pos,:);
clear optpowerunit_PV powerunit_num_IX_PV powerunit_num_IX_PV_ori
optpowerunit_PV = optpowerunit_PV2;
powerunit_num_IX_PV = powerunit_num_IX_PV2;
powerunit_num_IX_PV_ori = powerunit_num_IX_PV_ori2;
clear powerunit_num_IX_PV_ori2 optpowerunit_PV2 powerunit_num_IX_PV2 index_mineral_pv

[is,pos]=ismember(index_mineral_ons,optpowerunit_onshorewind(:,40));
optpowerunit_onshorewind2 = optpowerunit_onshorewind(pos,:);
powerunit_num_IX_onshorewind2 = powerunit_num_IX_onshorewind(pos,:);
powerunit_num_IX_onshorewind_ori2 = powerunit_num_IX_onshorewind_ori(pos,:);
clear powerunit_num_IX_onshorewind_ori optpowerunit_onshorewind powerunit_num_IX_onshorewind
optpowerunit_onshorewind = optpowerunit_onshorewind2;
powerunit_num_IX_onshorewind = powerunit_num_IX_onshorewind2;
powerunit_num_IX_onshorewind_ori = powerunit_num_IX_onshorewind_ori2;
clear optpowerunit_onshorewind2 powerunit_num_IX_onshorewind2 index_mineral_ons powerunit_num_IX_onshorewind_ori2

[is,pos]=ismember(index_mineral_off,optpowerunit_offshorewind(:,40));
optpowerunit_offshorewind2 = optpowerunit_offshorewind(pos,:);
off_pro_IX2 = off_pro_IX(pos,:);
off_pro_IX_ori2 = off_pro_IX_ori(pos,:);
clear off_pro_IX_ori optpowerunit_offshorewind off_pro_IX
optpowerunit_offshorewind = optpowerunit_offshorewind2;
off_pro_IX = off_pro_IX2;
off_pro_IX_ori = off_pro_IX_ori2;
clear off_pro_IX_ori2 optpowerunit_offshorewind2 powerunit_num_IX_onshorewind2 off_pro_IX2

sum(optpowerunit_PV(:,1))+sum(optpowerunit_onshorewind(:,1))+sum(optpowerunit_offshorewind(:,1))
%%
learnprice_region = zeros(192,6);
cost_all2020_cou = zeros(192,1);
cost_ave_cou = zeros(192,1);
costmin_cou = zeros(192,1);
for country = 1:1:192
    [id_m_off,n]=find(off_pro_IX_ori(:,1)==country);
    optpowerunit = [optpowerunit_offshorewind(id_m_off,:)];
    numpowerunit_off(country,1) = size(optpowerunit,1);
    if ~isempty(optpowerunit)
        [B,IX]=sort(optpowerunit(:,20),1);
        numpowerunit = size(optpowerunit,1);
        for i=1:numpowerunit
            i2=IX(i);
            powerunit_IX(i,1)=i2;
            optpowerunit_IX(i,1:40)=optpowerunit(i2,1:40);
        end

        power_country(country,1) = sum(optpowerunit_IX(:,1));

        if Country_classify(country)==1
            LR_offshorewind1 = 0.073;
            LR_offshorewind2= 0.1643;
        else
            LR_offshorewind1 = 0.122;
            LR_offshorewind2= 0.25;
        end
        CP0_offshorewind = CP_PV_ons_off2020(country,3);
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

        for i = 1:size(r_offshorewind,1)
            LR_offshorewind(i,1) = LR_offshorewind1;
            learnprice_offshorewind(i,1) = (r_offshorewind(i,1)).^(log(1- LR_offshorewind(i,1))/log(2));
            LR_offshorewind_2(i,1) = LR_offshorewind2;
            learnprice_offshorewind_2(i,1) = (r_offshorewind(i,1)).^(log(1- LR_offshorewind_2(i,1))/log(2));
        end
        clear LR_offshorewind LR_offshorewind_2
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

        % 加速：预计算后续反复使用的累计成本列，避免在最内层循环重复索引。
        cost6_off = cost_offshorewind(:,6);
        cost7_off = cost_offshorewind(:,7);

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
            optpowerunit1(i,30)=optpowerunit1(i-1,30)+optpowerunit_IX(i,30);
            optpowerunit1(i,1)=optpowerunit1(i-1,1)+optpowerunit_IX(i,1);
        end
        optpowerunit_IX(:,36)=optpowerunit1(:,30)/optpowerunit1(end,30);
        pe_ratio = optpowerunit1(:,1)/p_all2060_country(country,1);
        costmin=1e18;
        module_price_offshore = 1.008; % USD/W

        if size(optpowerunit_IX,1)>1
            % 加速：使用动态规划替代原 p1-p9 暴力枚举。
            % 先在 1% 网格上求 5 阶段粗解，再在粗解附近用 0.5%/1% 网格求 10 阶段细解。
            % E12_3 粗搜索使用 initialcost_ratio_country(country).*module_price_offshore，细搜索使用 module_price_offshore。
            [unitmin, penemin, penemin_real, costmin, cost_all2020, cost_ave] = optimize_schedule_dp_off_E12( ...
                optpowerunit_IX(:,36), pe_ratio, cost6_off, cost7_off, ...
                CP0_offshorewind_cum, learnprice_offshorewind, learnprice_offshorewind_2, ...
                module_price_offshore, initialcost_ratio_country(country), numpowerunit);
        end

        if size(optpowerunit_IX,1)==1
            unitmin=ones((zerotracker_year_country(country)-2020)/5,1);
        end

        cost_all2020_cou(country,1) = cost_all2020;
        cost_ave_cou(country,1) = cost_ave;
        costmin_cou(country,1) = costmin;

        %%
        unit_PV=[];
        unit_onshorewind=[];
        unit_offshorewind=[];
        for i = 1:size(powerunit_IX,1)
            aa=i;
            bb=optpowerunit_IX(aa,40);
            if optpowerunit_IX(aa,35) ==1
                unit_PV(bb,1)=i;
            end
            if optpowerunit_IX(aa,35) ==2
                unit_onshorewind(bb,1)=i;
            end
            if optpowerunit_IX(aa,35) ==3
                unit_offshorewind(bb,1)=i;
            end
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
    end

end
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/3power_country_region_county0811_all_country_5%_LRglobal_inilow_off_pro20702_8_2070.mat','power_country');
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/3unit_offshorewind_region_county0811_all_country_5%_LRglobal_inilow_off_pro20702_8_2070.mat','unit_offshorewind_global');
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/learnprice_region_county0811_all_country_5%_LRglobal_inilow_off_pro20702_8_2070.mat','learnprice_region');
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/cost_all2020_cou_off_pro20702_8_2070.mat','cost_all2020_cou');
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/cost_ave_cou_off_pro20702_8_2070.mat','cost_ave_cou');
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/costmin_cou_off_pro20702_8_2070.mat','costmin_cou');
total_elapsed_time_sec = toc(total_tic);
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/runtime_E12_3_off_dp_pro20702_8_2070.mat','total_elapsed_time_sec');
fprintf('<<< 运行完成: E12_3_labatu_notransstorage_region_off_country_LRglobal_dp.m；总耗时 = %.2f s (%.2f min)\n', total_elapsed_time_sec, total_elapsed_time_sec/60);

function [unitmin, penemin, penemin_real, costmin, cost_all2020, cost_ave] = optimize_schedule_dp_off_E12( ...
    opt_ratio, pe_ratio, cost6_off, cost7_off, ...
    CP0_offshorewind_cum, learnprice_offshorewind, learnprice_offshorewind_2, ...
    module_price_offshore, initialcost_ratio, numpowerunit)
%OPTIMIZE_SCHEDULE_DP_OFF_E12
% 用动态规划替代原脚本中 p1-p9 的暴力枚举。
% E12_3 粗搜索使用 initialcost_ratio.*module_price_offshore，细搜索使用 module_price_offshore。
% 同时跟踪 cost_all2020 (pene=100%时) 和 cost_ave (20/40/60/80/100% 时)。

    unit_lut_05 = build_unit_lut_05_off_E12(opt_ratio, numpowerunit);

    % 1% 网格的 5 阶段粗搜索：对应原始 p1-p4 穷举。
    coarse_candidates = cell(5,1);
    coarse_candidates{1} = 0:1:100;
    coarse_candidates{2} = 0:1:100;
    coarse_candidates{3} = 0:1:100;
    coarse_candidates{4} = 0:1:100;
    coarse_candidates{5} = 100;

    [~, penemin_coarse, ~, ~, cost_all2020, cost_ave] = dp_schedule_candidates_off_E12_coarse( ...
        coarse_candidates, unit_lut_05, opt_ratio, pe_ratio, ...
        cost6_off, cost7_off, CP0_offshorewind_cum, ...
        learnprice_offshorewind, learnprice_offshorewind_2, module_price_offshore, initialcost_ratio);

    peneminA = round(penemin_coarse(:,1) * 100);
    peneminA = max(0, min(100, peneminA(:)));

    % 0.5%/1% 网格的 10 阶段细搜索：对应原始 p1-p9 附近搜索。
    fine_candidates = cell(10,1);
    fine_candidates{1}  = 0:0.5:peneminA(1);
    fine_candidates{2}  = peneminA(1);
    fine_candidates{3}  = peneminA(1):1:peneminA(2);
    fine_candidates{4}  = peneminA(2);
    fine_candidates{5}  = peneminA(2):1:peneminA(3);
    fine_candidates{6}  = peneminA(3);
    fine_candidates{7}  = peneminA(3):1:peneminA(4);
    fine_candidates{8}  = peneminA(4);
    fine_candidates{9}  = peneminA(4):1:peneminA(5);
    fine_candidates{10} = 100;

    [unitmin, penemin, penemin_real, costmin] = dp_schedule_candidates_off_E12_fine( ...
        fine_candidates, unit_lut_05, opt_ratio, pe_ratio, ...
        cost6_off, cost7_off, CP0_offshorewind_cum, ...
        learnprice_offshorewind, learnprice_offshorewind_2, module_price_offshore);
end


function unit_lut_05 = build_unit_lut_05_off_E12(opt_ratio, numpowerunit)
    pct_grid = (0:0.5:100)' / 100;
    unit_lut_05 = zeros(numel(pct_grid), 1);
    for kk = 1:numel(pct_grid)
        idx = find(opt_ratio >= pct_grid(kk), 1, 'first');
        if isempty(idx)
            idx = numpowerunit;
        end
        unit_lut_05(kk,1) = idx;
    end
end


function [unitmin, penemin, penemin_real, costmin, cost_all2020, cost_ave] = dp_schedule_candidates_off_E12_coarse( ...
    candidates, unit_lut_05, opt_ratio, pe_ratio, ...
    cost6_off, cost7_off, CP0_offshorewind_cum, ...
    learnprice_offshorewind, learnprice_offshorewind_2, module_price_offshore, initialcost_ratio)
% E12_3 粗搜索：使用 initialcost_ratio.*module_price_offshore

    nstage = numel(candidates);
    dp = cell(nstage,1);
    prev_choice = cell(nstage,1);

    cand1 = candidates{1};
    dp{1} = inf(numel(cand1),1);
    prev_choice{1} = zeros(numel(cand1),1);
    for ic = 1:numel(cand1)
        cur_unit = lookup_unit_from_pct_off_E12(cand1(ic), unit_lut_05);
        dp{1}(ic) = segment_cost_off_E12_coarse(0, cur_unit, ...
            cost6_off, cost7_off, CP0_offshorewind_cum, ...
            learnprice_offshorewind, learnprice_offshorewind_2, module_price_offshore, initialcost_ratio);
    end

    for ss = 2:nstage
        cand_prev = candidates{ss-1};
        cand_cur = candidates{ss};
        dp{ss} = inf(numel(cand_cur),1);
        prev_choice{ss} = zeros(numel(cand_cur),1);

        for ic = 1:numel(cand_cur)
            cur_pct = cand_cur(ic);
            cur_unit = lookup_unit_from_pct_off_E12(cur_pct, unit_lut_05);

            best_cost = inf;
            best_ip = 0;
            for ip = 1:numel(cand_prev)
                if cand_prev(ip) > cur_pct
                    continue;
                end

                prev_unit = lookup_unit_from_pct_off_E12(cand_prev(ip), unit_lut_05);
                if prev_unit == 1
                    prev_built = 0;
                else
                    prev_built = prev_unit;
                end

                add_cost = segment_cost_off_E12_coarse(prev_built, cur_unit, ...
                    cost6_off, cost7_off, CP0_offshorewind_cum, ...
                    learnprice_offshorewind, learnprice_offshorewind_2, module_price_offshore, initialcost_ratio);

                total_cost = dp{ss-1}(ip) + add_cost;
                if total_cost < best_cost
                    best_cost = total_cost;
                    best_ip = ip;
                end
            end

            dp{ss}(ic) = best_cost;
            prev_choice{ss}(ic) = best_ip;
        end
    end

    [costmin, best_idx] = min(dp{nstage});

    best_indices = zeros(nstage,1);
    best_indices(nstage) = best_idx;
    for ss = nstage:-1:2
        best_indices(ss-1) = prev_choice{ss}(best_indices(ss));
    end

    unitmin = zeros(nstage,1);
    penemin = zeros(nstage,2);
    penemin_real = zeros(nstage,2);

    for ss = 1:nstage
        pct = candidates{ss}(best_indices(ss));
        unitmin(ss,1) = lookup_unit_from_pct_off_E12(pct, unit_lut_05);
        penemin(ss,1) = pct / 100;
    end

    unit1 = 1;
    for ss = 1:nstage
        if unitmin(ss,1) >= unit1 && unitmin(ss,1) ~= 1
            penemin(ss,2) = opt_ratio(unitmin(ss,1));
            penemin_real(ss,2) = pe_ratio(unitmin(ss,1),1);
            unit1 = unitmin(ss,1) + 1;
        end
    end

    for ss = 1:(nstage-1)
        if penemin(ss+1,2) == 0
            penemin(ss+1,2) = penemin(ss,2);
        end
    end

    % E12_3: 跟踪 cost_all2020 和 cost_ave
    cost_all2020 = costmin;
    if penemin(1,1)==0.2 && penemin(2,1)==0.4 && penemin(3,1)==0.6 && penemin(4,1)==0.8 && penemin(5,1)==1
        cost_ave = costmin;
    else
        % 计算 20/40/60/80/100% 对应的 cost
        pene_ave = [0.2; 0.4; 0.6; 0.8; 1.0];
        costall_ave = 0;
        unit1_ave = 1;
        for yy = 1:5
            idx_ave = lookup_unit_from_pct_off_E12(pene_ave(yy)*100, unit_lut_05);
            if idx_ave >= unit1_ave && idx_ave ~= 1
                if unit1_ave == 1
                    costall_ave = costall_ave + cost6_off(idx_ave) + cost7_off(idx_ave);
                else
                    add = segment_cost_off_E12_coarse(unit1_ave-1, idx_ave, ...
                        cost6_off, cost7_off, CP0_offshorewind_cum, ...
                        learnprice_offshorewind, learnprice_offshorewind_2, module_price_offshore, initialcost_ratio);
                    costall_ave = costall_ave + add;
                end
                unit1_ave = idx_ave + 1;
            end
        end
        cost_ave = costall_ave;
    end
end


function [unitmin, penemin, penemin_real, costmin] = dp_schedule_candidates_off_E12_fine( ...
    candidates, unit_lut_05, opt_ratio, pe_ratio, ...
    cost6_off, cost7_off, CP0_offshorewind_cum, ...
    learnprice_offshorewind, learnprice_offshorewind_2, module_price_offshore)
% E12_3 细搜索：使用 module_price_offshore (不含 initialcost_ratio)

    nstage = numel(candidates);
    dp = cell(nstage,1);
    prev_choice = cell(nstage,1);

    cand1 = candidates{1};
    dp{1} = inf(numel(cand1),1);
    prev_choice{1} = zeros(numel(cand1),1);
    for ic = 1:numel(cand1)
        cur_unit = lookup_unit_from_pct_off_E12(cand1(ic), unit_lut_05);
        dp{1}(ic) = segment_cost_off_E12_fine(0, cur_unit, ...
            cost6_off, cost7_off, CP0_offshorewind_cum, ...
            learnprice_offshorewind, learnprice_offshorewind_2, module_price_offshore);
    end

    for ss = 2:nstage
        cand_prev = candidates{ss-1};
        cand_cur = candidates{ss};
        dp{ss} = inf(numel(cand_cur),1);
        prev_choice{ss} = zeros(numel(cand_cur),1);

        for ic = 1:numel(cand_cur)
            cur_pct = cand_cur(ic);
            cur_unit = lookup_unit_from_pct_off_E12(cur_pct, unit_lut_05);

            best_cost = inf;
            best_ip = 0;
            for ip = 1:numel(cand_prev)
                if cand_prev(ip) > cur_pct
                    continue;
                end

                prev_unit = lookup_unit_from_pct_off_E12(cand_prev(ip), unit_lut_05);
                if prev_unit == 1
                    prev_built = 0;
                else
                    prev_built = prev_unit;
                end

                add_cost = segment_cost_off_E12_fine(prev_built, cur_unit, ...
                    cost6_off, cost7_off, CP0_offshorewind_cum, ...
                    learnprice_offshorewind, learnprice_offshorewind_2, module_price_offshore);

                total_cost = dp{ss-1}(ip) + add_cost;
                if total_cost < best_cost
                    best_cost = total_cost;
                    best_ip = ip;
                end
            end

            dp{ss}(ic) = best_cost;
            prev_choice{ss}(ic) = best_ip;
        end
    end

    [costmin, best_idx] = min(dp{nstage});

    best_indices = zeros(nstage,1);
    best_indices(nstage) = best_idx;
    for ss = nstage:-1:2
        best_indices(ss-1) = prev_choice{ss}(best_indices(ss));
    end

    unitmin = zeros(nstage,1);
    penemin = zeros(nstage,2);
    penemin_real = zeros(nstage,2);

    for ss = 1:nstage
        pct = candidates{ss}(best_indices(ss));
        unitmin(ss,1) = lookup_unit_from_pct_off_E12(pct, unit_lut_05);
        penemin(ss,1) = pct / 100;
    end

    unit1 = 1;
    for ss = 1:nstage
        if unitmin(ss,1) >= unit1 && unitmin(ss,1) ~= 1
            penemin(ss,2) = opt_ratio(unitmin(ss,1));
            penemin_real(ss,2) = pe_ratio(unitmin(ss,1),1);
            unit1 = unitmin(ss,1) + 1;
        end
    end

    for ss = 1:(nstage-1)
        if penemin(ss+1,2) == 0
            penemin(ss+1,2) = penemin(ss,2);
        end
    end
end


function unit_idx = lookup_unit_from_pct_off_E12(pct, unit_lut_05)
    lut_idx = round(pct * 2) + 1;
    lut_idx = max(1, min(numel(unit_lut_05), lut_idx));
    unit_idx = unit_lut_05(lut_idx);
end


function c = segment_cost_off_E12_coarse(prev_built, cur_unit, ...
    cost6_off, cost7_off, CP0_offshorewind_cum, ...
    learnprice_offshorewind, learnprice_offshorewind_2, module_price_offshore, initialcost_ratio)
% E12_3 粗搜索成本：使用 initialcost_ratio.*module_price_offshore

    if cur_unit <= prev_built || cur_unit == 1
        c = 0;
        return;
    end

    if prev_built == 0
        c = cost6_off(cur_unit) + cost7_off(cur_unit);
    else
        unit1 = prev_built + 1;
        mp = initialcost_ratio .* module_price_offshore;
        aa = mp.*(CP0_offshorewind_cum(cur_unit,1)-CP0_offshorewind_cum(prev_built,1))*learnprice_offshorewind(unit1);
        aa2 = ((cost6_off(cur_unit)-cost6_off(prev_built)) - mp.*(CP0_offshorewind_cum(cur_unit,1)-CP0_offshorewind_cum(prev_built,1)))*learnprice_offshorewind_2(unit1);
        aa3 = (cost7_off(cur_unit)-cost7_off(prev_built));
        c = aa + aa2 + aa3;
    end
end


function c = segment_cost_off_E12_fine(prev_built, cur_unit, ...
    cost6_off, cost7_off, CP0_offshorewind_cum, ...
    learnprice_offshorewind, learnprice_offshorewind_2, module_price_offshore)
% E12_3 细搜索成本：使用 module_price_offshore (不含 initialcost_ratio)

    if cur_unit <= prev_built || cur_unit == 1
        c = 0;
        return;
    end

    if prev_built == 0
        c = cost6_off(cur_unit) + cost7_off(cur_unit);
    else
        unit1 = prev_built + 1;
        aa = module_price_offshore.*(CP0_offshorewind_cum(cur_unit,1)-CP0_offshorewind_cum(prev_built,1))*learnprice_offshorewind(unit1);
        aa2 = ((cost6_off(cur_unit)-cost6_off(prev_built)) - module_price_offshore.*(CP0_offshorewind_cum(cur_unit,1)-CP0_offshorewind_cum(prev_built,1)))*learnprice_offshorewind_2(unit1);
        aa3 = (cost7_off(cur_unit)-cost7_off(prev_built));
        c = aa + aa2 + aa3;
    end
end
