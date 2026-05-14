fprintf('>>> 正在运行: E5_1_labatu_notransstorage_region_pv_country_LRglobal.m\n');
tic
clear;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/ANS_ssp585/3power_country_region_county0811_all_country_5%_LRglobal_inilow_pv_pro2070.mat'); % TWh/year
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/ANS_ssp585/3unit_PV_region_county0811_all_country_5%_LRglobal_inilow_pv_pro2070.mat');
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/ANS_ssp585/learnprice_region_county0811_all_country_5%_LRglobal_inilow_pv_pro2070.mat'); % 10 regions * 6


save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/ANS_ssp585/3power_country_region_county0811_all_country_5%_LRglobal_inilow_pv_pro_Cneu.mat','power_country'); % TWh/year
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/ANS_ssp585/3unit_PV_region_county0811_all_country_5%_LRglobal_inilow_pv_pro_Cneu.mat','unit_PV_global');
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/ANS_ssp585/learnprice_region_county0811_all_country_5%_LRglobal_inilow_pv_pro_Cneu.mat','learnprice_region'); % 10 regions * 6
fprintf('<<< 运行完成: E5_1_labatu_notransstorage_region_pv_country_LRglobal.m\n');
