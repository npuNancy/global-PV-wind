% -------------------------------------------------------------------------
% E2_powerunit_pv_all_county.m
% -------------------------------------------------------------------------
% 功能（把 E1 的“分国输出”拼回全球）：
%   E1 会对每个国家分别裁剪一个最小包络框计算，并输出该国的：
%     - powerunit_<coun>_sameC.mat
%     - unitid_<coun>_sameC.mat（适宜格点→场站 ID）
%     - unitid_all_<coun>_sameC.mat（场站范围内所有格点→场站 ID）
%     - unitid_cy_<coun>_sameC.mat（格点所属 county ID，用于后续按县统计）
%   本脚本把这些“局部窗口坐标系”的结果，映射/拼接回全球坐标系（21600×10800），
%   并对场站 ID 做全局连续编号（通过 num 偏移实现）。
%
% 关键难点：跨 180° 经线的国家
%   - position_county(coun,1:4) 给出该国裁剪窗口（minRow,maxRow,minCol,maxCol）
%   - position_county(coun,5)==2 表示该国在 E1 中采用了“左右半球交换”的版本
%     （即列 1:5400 与 5401:10800 对调），这里需要再交换回全球坐标。
%
% 输出（写入 PV_power_potential/ANS_ssp126/）：
%   - powerunit_w_pv_county.dat
%   - unitid_w_pv_county.dat
%   - unitid_all_w_pv_county.dat
%   - unitid_cy_w_pv_county.dat
% -------------------------------------------------------------------------

tic
clear;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/position_county_PV_sameC.dat','-mat');
% position_county: [minRow,maxRow,minCol,maxCol,flag]
%   flag==2：该国跨 180° 经线，E1 阶段使用了“左右半球交换”的裁剪方式
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/GADM_country120_xz2.mat')


powerunit_w = [];
unitid_w = zeros(21600,10800);
unitid_all_w = zeros(21600,10800);
unitid_cy_w = zeros(21600,10800);

% num：场站全局编号偏移量。
%   - 每个国家在 E1 阶段内部的 unitid 都是从 1 开始编号。
%   - 这里通过给 unitid 加上 num，使得拼接后的全局 unitid 连续且唯一。
num=0;

% 逐国家编号循环：把每个国家的局部结果映射回全球坐标
for iii = 1:max(max(GADM_country120))
    coun = iii;

    load(strcat('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/powerunit_',num2str(coun),'_sameC.mat'));
    load(strcat('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/unitid_',num2str(coun),'_sameC.mat'));
    load(strcat('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/unitid_all_',num2str(coun),'_sameC.mat'));
    load(strcat('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/unitid_cy_',num2str(coun),'_sameC.mat'));
    if (~isempty(powerunit))
        unitid_w11 = zeros(21600,10800);
        unitid_all_w11 = zeros(21600,10800);
        unitid_pro_w11 = zeros(21600,10800);
        if position_county(coun,5)~=2
            powerunit_w1(:,1) = powerunit(:,1)+position_county(coun,1)-1;
            powerunit_w1(:,2) = powerunit(:,2)+position_county(coun,3)-1;
            powerunit_w1(:,3:6) = powerunit(:,3:6);
            unitid_w11(position_county(coun,1):position_county(coun,2),position_county(coun,3):position_county(coun,4))=unitid;
            unitid_all_w11(position_county(coun,1):position_county(coun,2),position_county(coun,3):position_county(coun,4))=unitid_all;
            unitid_pro_w11(position_county(coun,1):position_county(coun,2),position_county(coun,3):position_county(coun,4))=unitid_cy;
        end

        if position_county(coun,5)==2
            unitid_w111 = zeros(21600,10800);
            unitid_all_w111 = zeros(21600,10800);
            unitid_pro_w111 = zeros(21600,10800);
            powerunit_w1(:,1) = powerunit(:,1)+position_county(coun,1)-1;
            powerunit_w1(:,2) = powerunit(:,2)+position_county(coun,3)-1;
            powerunit_w1(:,3:6) = powerunit(:,3:6);

            % 跨 180° 经线国家：E1 阶段使用了“列交换（左右半球对调）”的裁剪方式。
            % 这里需要把场站中心点的列号也做同样的交换：
            %   - 全球经度列总数为 10800（1/30°），半球分界在 5400。
            for i = 1:size(powerunit_w1,1)
                if powerunit_w1(i,2)<=5400
                    powerunit_w1(i,2) = powerunit_w1(i,2)+5400; % 东半球 → 西半球对应位置
                else if powerunit_w1(i,2)>5400
                        powerunit_w1(i,2) = powerunit_w1(i,2)-5400; % 西半球 → 东半球对应位置
                end
                end
            end
            unitid_w111(position_county(coun,1):position_county(coun,2),position_county(coun,3):position_county(coun,4))=unitid;
            unitid_all_w111(position_county(coun,1):position_county(coun,2),position_county(coun,3):position_county(coun,4))=unitid_all;
            unitid_pro_w111(position_county(coun,1):position_county(coun,2),position_county(coun,3):position_county(coun,4))=unitid_cy;

            unitid_w11(:,1:5400) = unitid_w111(:,5401:10800);
            unitid_w11(:,5401:10800) = unitid_w111(:,1:5400);
            unitid_all_w11(:,1:5400) = unitid_all_w111(:,5401:10800);
            unitid_all_w11(:,5401:10800) = unitid_all_w111(:,1:5400);
            unitid_pro_w11(:,1:5400) = unitid_pro_w111(:,5401:10800);
            unitid_pro_w11(:,5401:10800) = unitid_pro_w111(:,1:5400);
        end

        powerunit_w = [powerunit_w;powerunit_w1];
        clear powerunit_w1
        [m,n]=find(unitid_w11~=0);
        unitid_w(sub2ind(size(unitid_w), m, n))= unitid_w11(sub2ind(size(unitid_w11), m, n))+num;
        [m,n]=find(unitid_all_w11~=0);
        unitid_all_w(sub2ind(size(unitid_all_w), m, n))= unitid_all_w11(sub2ind(size(unitid_all_w11), m, n))+num;
        [m,n]=find(unitid_pro_w11~=0);
        unitid_cy_w(sub2ind(size(unitid_cy_w), m, n))= unitid_pro_w11(sub2ind(size(unitid_pro_w11), m, n));
        num = num+max(max(unitid_w11));
    end
    coun
end
unitid_cy_w = floor(unitid_cy_w);


save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/unitid_w_pv_county.dat','unitid_w'); % 电厂id，实际面积
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/unitid_all_w_pv_county.dat','unitid_all_w'); % 电厂id，电厂范围内所有面积
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/unitid_cy_w_pv_county.dat','unitid_cy_w'); % cy,每个国家内部排序
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126/powerunit_w_pv_county.dat','powerunit_w');
