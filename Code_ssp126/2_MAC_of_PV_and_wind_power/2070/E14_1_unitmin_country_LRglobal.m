fprintf('>>> 正在运行: E14_1_unitmin_country_LRglobal.m\n');
% 实际各国learning rate，当为nan和inf时和全球统一
tic
clear;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/optpowerunit_PV_100GW_3_2_all2_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/powerunit_IX_PV_100GW_3_2_all2_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/tranmission_lines_IX_100GW_3_2_all2_5%_inilow.mat');  % lines_IX
lines_IX(size(optpowerunit_PV,1)+1:end,:)=[];
lines_IX_PV = lines_IX;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/powerunit_num_IX_PV_100GW_3_2_all2_5%_inilow.mat'); %
optpowerunit_PV(:,35) = 1;
optpowerunit_PV(:,40) = powerunit_IX_PV;

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/ANS_ssp126/optpowerunit_onshorewind_100GW_3_2_all_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/ANS_ssp126/powerunit_IX_onshorewind_100GW_3_2_all_5%_inilow.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/ANS_ssp126/tranmission_lines_IX_100GW_3_2_all_5%_inilow.mat');  % lines_IX
lines_IX(size(optpowerunit_onshorewind,1)+1:end,:)=[];
lines_IX_onshorewind = lines_IX;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/ANS_ssp126/powerunit_num_IX_onshorewind_100GW_3_2_all_5%_inilow.mat'); %
optpowerunit_onshorewind(:,35) = 2;
optpowerunit_onshorewind(:,40) = powerunit_IX_onshorewind;

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp126/optpowerunit_offshorewind_100GW_county_5%.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp126/powerunit_IX_offshorewind_100GW_county_5%.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp126/tranmission_lines_IX_100GW_county_5%.mat');  % lines_IX
lines_IX(size(optpowerunit_offshorewind,1)+1:end,:)=[];
lines_IX_offshorewind = lines_IX;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/ANS_ssp126/off_pro_IX_100GW_county_5%.mat'); %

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


load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/3unit_PV_region_county0811_all_country_5%_LRglobal_inilow_pv_pro20702_8_2070.mat');% unit_PV_global
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/3unit_onshorewind_region_county0811_all_country_5%_LRglobal_inilow_ons_pro20702_8_2070.mat');% unit_onshorewind_global
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/3unit_offshorewind_region_county0811_all_country_5%_LRglobal_inilow_off_pro20702_8_2070.mat');% unit_offshorewind_global
optpowerunit_PV(:,41)  = unit_PV_global(optpowerunit_PV(:,40),1);
optpowerunit_onshorewind(:,41)  = unit_onshorewind_global(optpowerunit_onshorewind(:,40),1);
optpowerunit_offshorewind(:,41)  = unit_offshorewind_global(optpowerunit_offshorewind(:,40),1);

%% 根据mineral计算的太阳能和风能在40年内最多建厂数目
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/index_mineral_pv_time2_county0811_all_cou_5%_LRglobal_inilow_pro2_8_2070.mat') % 按照成本排序&考虑建厂时间后保留的PV电厂原始序号
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/index_mineral_ons_time2_county0811_all_cou_5%_LRglobal_inilow_pro2_8_2070.mat') % 按照成本排序&考虑建厂时间后保留的onshorewind电厂原始序号
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/index_mineral_off_time2_county0811_all_cou_5%_LRglobal_inilow_pro2_8_2070.mat') % 按照成本排序&考虑建厂时间后保留的offshorewind电厂原始序号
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
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/unitmin_global_IX_county0811_all_cou_5%_LRglobal_inilow_pro2_8_2070.mat','unitmin');

% 将行列号转换为经纬度
% lines_IX_IX(:,1) 为 row，lines_IX_IX(:,2) 为 col
lat = 90 - lines_IX_IX(:,1) / 120 + 1 / 240;
lon = lines_IX_IX(:,2) / 30 - 180 - 1 / 60;

% 组装数值矩阵
% 注意：optpowerunit_IX(:,30) 是 MW，因此除以 1000 得到 GW
plant_table_2070_pro2 = [
    lat, ...
    lon, ...
    optpowerunit_IX(:,30) / 1000, ...
    optpowerunit_IX(:,20), ...
    unitmin, ...
    optpowerunit_IX(:,35)
];

plant_table_2070_pro2_header = { ...
    'lat', ...
    'lon', ...
    'GW', ...
    'LCOE_USD_per_kWh', ...
    'period', ...
    'type' ...
};

save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/plant_table_2070_pro2_lat_lon_GW_LCOE_period_type.mat', ...
     'plant_table_2070_pro2', ...
     'plant_table_2070_pro2_header');

% 可选：同时保存 CSV，方便 Python / Excel 直接读取
plant_table_2070_pro2_T = array2table(plant_table_2070_pro2, 'VariableNames', plant_table_2070_pro2_header);

writetable(plant_table_2070_pro2_T, '/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/plant_table_2070_pro2_lat_lon_GW_LCOE_period_type.csv');fprintf('<<< 运行完成: E14_1_unitmin_country_LRglobal.m\n');
