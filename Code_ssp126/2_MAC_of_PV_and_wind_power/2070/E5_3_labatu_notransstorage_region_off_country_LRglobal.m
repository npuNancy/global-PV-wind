fprintf('>>> 正在运行: E5_3_labatu_notransstorage_region_off_country_LRglobal.m\n');
% 实际各国learning rate，当为nan和inf时和全球统一
tic
clear;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/3power_country_region_county0811_all_country_5%_LRglobal_inilow_off_pro2070.mat'); % TWh/year
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/3unit_offshorewind_region_county0811_all_country_5%_LRglobal_inilow_off_pro2070.mat');
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/learnprice_region_county0811_all_country_5%_LRglobal_inilow_off_pro2070.mat'); % 10 regions * 6



save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/3power_country_region_county0811_all_country_5%_LRglobal_inilow_off_pro_Cneu.mat','power_country'); % TWh/year
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/3unit_offshorewind_region_county0811_all_country_5%_LRglobal_inilow_off_pro_Cneu.mat','unit_offshorewind_global');
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/learnprice_region_county0811_all_country_5%_LRglobal_inilow_off_pro_Cneu.mat','learnprice_region'); % 10 regions * 6
fprintf('<<< 运行完成: E5_3_labatu_notransstorage_region_off_country_LRglobal.m\n');
