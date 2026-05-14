fprintf('>>> 正在运行: E6_1_unitmin_country_LRglobal-2.m\n');
% 实际各国learning rate，当为nan和inf时和全球统一
tic
clear;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/index_mineral_pv_county0811_2_all_CNfirst_5%_inilow_pro.mat')
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/index_mineral_ons_county0811_2_all_CNfirst_5%_inilow_pro.mat')
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/index_mineral_off_county0811_2_all_CNfirst_5%_inilow_pro.mat')

index_mineral_pv_time2 = index_mineral_pv;
index_mineral_ons_time2 = index_mineral_ons;
index_mineral_off_time2 = index_mineral_off;

save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/index_mineral_pv_time2_county0811_all_cou_5%_LRglobal_inilow_pro_8_2070.mat','index_mineral_pv_time2') % 按照成本排序&考虑建厂时间后保留的PV电厂原始序号
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/index_mineral_ons_time2_county0811_all_cou_5%_LRglobal_inilow_pro_8_2070.mat','index_mineral_ons_time2') % 按照成本排序后&考虑建厂时间后保留的onshorewind电厂原始序号
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/index_mineral_off_time2_county0811_all_cou_5%_LRglobal_inilow_pro_8_2070.mat','index_mineral_off_time2') % 按照成本排序后&考虑建厂时间后保留的offshorewind电厂原始序号

save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/index_mineral_pv_time2_county0811_all_cou_5%_LRglobal_inilow_pro.mat','index_mineral_pv_time2') % 按照成本排序&考虑建厂时间后保留的PV电厂原始序号
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/index_mineral_ons_time2_county0811_all_cou_5%_LRglobal_inilow_pro.mat','index_mineral_ons_time2') % 按照成本排序&考虑建厂时间后保留的onshorewind电厂原始序号
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/index_mineral_off_time2_county0811_all_cou_5%_LRglobal_inilow_pro.mat','index_mineral_off_time2') % 按照成本排序&考虑建厂时间后保留的offshorewind电厂原始序号
fprintf('<<< 运行完成: E6_1_unitmin_country_LRglobal-2.m\n');
