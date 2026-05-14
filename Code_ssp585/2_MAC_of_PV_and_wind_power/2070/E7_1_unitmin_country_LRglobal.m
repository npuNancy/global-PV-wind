fprintf('>>> 正在运行: E7_1_unitmin_country_LRglobal.m\n');
% 实际各国learning rate，当为nan和inf时和全球统一
tic
clear;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp585/optpowerunit_PV_100GW_3_2_all2_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp585/powerunit_IX_PV_100GW_3_2_all2_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp585/tranmission_lines_IX_100GW_3_2_all2_5%_inilow.mat');  % lines_IX
lines_IX(size(optpowerunit_PV,1)+1:end,:)=[];
lines_IX_PV = lines_IX;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp585/powerunit_num_IX_PV_100GW_3_2_all2_5%_inilow.mat'); %
optpowerunit_PV(:,35) = 1;
optpowerunit_PV(:,40) = powerunit_IX_PV;

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/ANS_ssp585/optpowerunit_onshorewind_100GW_3_2_all_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/ANS_ssp585/powerunit_IX_onshorewind_100GW_3_2_all_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/ANS_ssp585/tranmission_lines_IX_100GW_3_2_all_5%_inilow.mat');  % lines_IX
lines_IX(size(optpowerunit_onshorewind,1)+1:end,:)=[];
lines_IX_onshorewind = lines_IX;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/ANS_ssp585/powerunit_num_IX_onshorewind_100GW_3_2_all_5%_inilow.mat'); %
optpowerunit_onshorewind(:,35) = 2;
optpowerunit_onshorewind(:,40) = powerunit_IX_onshorewind;

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp585/optpowerunit_offshorewind_100GW_county_5%.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp585/powerunit_IX_offshorewind_100GW_county_5%.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp585/tranmission_lines_IX_100GW_county_5%.mat');  % lines_IX
lines_IX(size(optpowerunit_offshorewind,1)+1:end,:)=[];
lines_IX_offshorewind = lines_IX;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp585/off_pro_IX_100GW_county_5%.mat'); %

optpowerunit_offshorewind(:,20)=optpowerunit_offshorewind(:,8);
optpowerunit_offshorewind(:,30)=optpowerunit_offshorewind(:,3)/1000; %MW
optpowerunit_offshorewind(:,35) = 3;
optpowerunit_offshorewind(:,40) = powerunit_IX_offshorewind;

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
off_pro_IX(:,3)=c;
clear a
clear b
clear c
clear m


load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/ANS_ssp585/3unit_PV_region_county0811_all_country_5%_LRglobal_inilow_pv_pro2070.mat');% unit_PV_global
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/ANS_ssp585/3unit_onshorewind_region_county0811_all_country_5%_LRglobal_inilow_ons_pro2070.mat');% unit_onshorewind_global
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/ANS_ssp585/3unit_offshorewind_region_county0811_all_country_5%_LRglobal_inilow_off_pro2070.mat');% unit_offshorewind_global

optpowerunit_PV(:,41)  = unit_PV_global(optpowerunit_PV(:,40),1);
optpowerunit_onshorewind(:,41)  = unit_onshorewind_global(optpowerunit_onshorewind(:,40),1);
optpowerunit_offshorewind(:,41)  = unit_offshorewind_global(optpowerunit_offshorewind(:,40),1);

%% 根据mineral计算的太阳能和风能在40年内最多建厂数目
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/ANS_ssp585/index_mineral_pv_time2_county0811_all_cou_5%_LRglobal_inilow_pro.mat') % 按照成本排序&考虑建厂时间后保留的PV电厂原始序号
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/ANS_ssp585/index_mineral_ons_time2_county0811_all_cou_5%_LRglobal_inilow_pro.mat') % 按照成本排序&考虑建厂时间后保留的onshorewind电厂原始序号
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/ANS_ssp585/index_mineral_off_time2_county0811_all_cou_5%_LRglobal_inilow_pro.mat') % 按照成本排序&考虑建厂时间后保留的offshorewind电厂原始序号
[is,pos]=ismember(index_mineral_pv_time2,optpowerunit_PV(:,40));
% is是与B大小一致的向量，如果在A中为1，不在为0
% pos是B中元素如果在A中出现，出现的位置。
optpowerunit_PV2 = optpowerunit_PV(pos,:);
powerunit_num_IX_PV2 = powerunit_num_IX_PV(pos,:);
powerunit_num_IX_PV_ori2 = powerunit_num_IX_PV_ori(pos,:);
lines_IX_PV2 = lines_IX_PV(pos,:);
clear optpowerunit_PV
clear powerunit_num_IX_PV
clear lines_IX_PV
clear powerunit_num_IX_PV_ori
optpowerunit_PV = optpowerunit_PV2;
powerunit_num_IX_PV = powerunit_num_IX_PV2;
powerunit_num_IX_PV_ori = powerunit_num_IX_PV_ori2;
lines_IX_PV = lines_IX_PV2;
clear optpowerunit_PV2
clear powerunit_num_IX_PV2
clear index_mineral_pv
clear lines_IX_PV2
clear powerunit_num_IX_PV_ori2

[is,pos]=ismember(index_mineral_ons_time2,optpowerunit_onshorewind(:,40));
optpowerunit_onshorewind2 = optpowerunit_onshorewind(pos,:);
powerunit_num_IX_onshorewind2 = powerunit_num_IX_onshorewind(pos,:);
lines_IX_onshorewind2 = lines_IX_onshorewind(pos,:);
powerunit_num_IX_onshorewind_ori2 = powerunit_num_IX_onshorewind_ori(pos,:);
clear optpowerunit_onshorewind
clear powerunit_num_IX_onshorewind
clear powerunit_num_IX_onshorewind_ori
clear lines_IX_onshorewind
optpowerunit_onshorewind = optpowerunit_onshorewind2;
powerunit_num_IX_onshorewind = powerunit_num_IX_onshorewind2;
powerunit_num_IX_onshorewind_ori = powerunit_num_IX_onshorewind_ori2;
lines_IX_onshorewind = lines_IX_onshorewind2;
clear optpowerunit_onshorewind2
clear powerunit_num_IX_onshorewind2
clear index_mineral_ons
clear lines_IX_onshorewind2
clear powerunit_num_IX_onshorewind_ori2

[is,pos]=ismember(index_mineral_off_time2,optpowerunit_offshorewind(:,40));
optpowerunit_offshorewind2 = optpowerunit_offshorewind(pos,:);
off_pro_IX2 = off_pro_IX(pos,:);
off_pro_IX_ori2 = off_pro_IX_ori(pos,:);
% powerunit_num_IX_offshorewind2 = powerunit_num_IX_offshorewind(pos,:);
lines_IX_offshorewind2 = lines_IX_offshorewind(pos,:);
clear optpowerunit_offshorewind
% clear powerunit_num_IX_offshorewind
clear off_pro_IX
clear off_pro_IX_ori
clear lines_IX_offshorewind
optpowerunit_offshorewind = optpowerunit_offshorewind2;
off_pro_IX = off_pro_IX2;
off_pro_IX_ori = off_pro_IX_ori2;
% powerunit_num_IX_offshorewind = powerunit_num_IX_offshorewind2;
lines_IX_offshorewind = lines_IX_offshorewind2;
clear optpowerunit_offshorewind2
clear off_pro_IX2
clear off_pro_IX_ori2
% clear powerunit_num_IX_offshorewind2
clear lines_IX_offshorewind2

%%
optpowerunit = [optpowerunit_PV;optpowerunit_onshorewind;optpowerunit_offshorewind];
clear optpowerunit_PV
clear optpowerunit_onshorewind
clear optpowerunit_offshorewind
lines_IX_offshorewind(:,12:18)=0;
lines_IX = [lines_IX_PV;lines_IX_onshorewind;lines_IX_offshorewind];
clear lines_IX_PV
clear lines_IX_onshorewind
clear lines_IX_offshorewind
powerunit_num_IX = [powerunit_num_IX_PV(:,5);powerunit_num_IX_onshorewind(:,5);off_pro_IX(:,3)];
powerunit_country_IX = [powerunit_num_IX_PV_ori;powerunit_num_IX_onshorewind_ori;off_pro_IX_ori];
[B,IX]=sort(optpowerunit(:,20),1);
numpowerunit = size(optpowerunit,1);
powerunit_IX(:,1)=IX;
optpowerunit_IX=optpowerunit(IX,:);
lines_IX_IX(:,1:15)=lines_IX(IX,1:15);
powerunit_num_IX_IX(:,:)=powerunit_num_IX(IX,:);
powerunit_country_IX_IX(:,:)=powerunit_country_IX(IX,:);
clear optpowerunit
clear lines_IX
clear powerunit_num_IX
clear powerunit_country_IX
clear IX
unitmin = optpowerunit_IX(:,41);
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/ANS_ssp585/unitmin_global_IX_county0811_all_cou_5%_LRglobal_inilow_pro_8_2070.mat','unitmin');


% row/col -> lat/lon
% lines_IX_IX(:,1:2) 是场站接入线起点坐标，通常对应场站位置
lat = 90 - lines_IX_IX(:,1) / 120 + 1/240;
lon = lines_IX_IX(:,2) / 30 - 180 - 1/60;

plant_table_2070 = [
    lat, ...                         % 1. lat
    lon, ...                         % 2. lon
    optpowerunit_IX(:,30) / 1000, ...% 3. GW
    optpowerunit_IX(:,20), ...       % 4. $/kWh
    optpowerunit_IX(:,41), ...       % 5. period
    optpowerunit_IX(:,35) ...        % 6. type
];

% 1.lat; 2. lon; 3.GW; 4.$/kWh; 5.period(2021-2070年，5年为一个阶段，即1为2021-2025,10为2066-2070); 6.type(1.pv; 2.onshore; 3.offshore)
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/ANS_ssp585/plant_table_2070_lat_lon_GW_LCOE_period_type.mat', 'plant_table_2070');fprintf('<<< 运行完成: E7_1_unitmin_country_LRglobal.m\n');
