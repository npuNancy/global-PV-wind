fprintf('>>> 正在运行: E3_transmission.m\n');
%% E3_transmission.m（并网/输电：为每个 PV 场站生成“接入主干线”的距离与属性）
% -------------------------------------------------------------------------
% 功能：
%   1) 读取中国 UHV 主干线文本（transmissionline0626.txt），拆分为若干线段，
%      并把经纬度转换为项目统一的栅格坐标（行=纬度1/120°，列=经度1/30°）。
%   2) 合并全球（含非中国）的变电站/并网点表 position_substation_2_CN0811_all。
%   3) 对每个 PV 场站（powerunit），寻找“最近的并网点/主干线端点”（优先同国），
%      并把“场站→并网点”的接入线追加到 lines 矩阵末尾。
%   4) 回填每条线段起点的 county/pro 信息，输出 tranmission_lines_all.dat。
%
% 输出 lines 矩阵（在后续 E5/E6 中被大量使用）的关键列含义（以本脚本写入为准）：
%   1-2：起点(row,col)；3-4：终点(row,col)
%   5  ：主干线编号（transmissionline0626.txt 中的行号 i）
%   6  ：并网点/变电站索引（仅对“接入线”有效；主干线段此列为 0）
%   7  ：powerunit ID（仅对“接入线”有效）
%   8  ：场站到并网点的距离（加权曼哈顿距离：|Δrow|+4|Δcol|）
%   9  ：起点 county ID；10：起点 pro ID
%   11 ：国家 ID
%   16 ：线路类型（1=1000kVAC, 2=±1100kVDC, 3=±800kVDC）
% -------------------------------------------------------------------------
% 原始说明：把中国的 UHV 电站数据与全球数据合并，并为每个电站匹配最近并网点。

tic
clear;
trans = load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/transmissionline0626.txt');
aaa = ones(15,1);
aaa(16,1) = 2;
aaa(17:39,1) = 3;
% 1-15行是1000kV交流电站，对应变电站； 1
% 16行是±1100kV直流电站，对应换流站； 2
% 17-39行±800kV直流电站，对应换流站； 3
% save transmissionline0626.txt -ascii trans
% image(unitid,'cdatamapping','scaled');
id=0; % id of transmission line
for i=1:size(trans,1)
    idx=find(trans(i,:)~=0);
    num=(size(idx,2)-1)/2;
    if num>2
        % first part
        id=id+1;
        lines(id,1:2)=trans(i,2:3);
        lines(id,3:4)=trans(i,6:7);
        lines(id,5)=i;
        lines(id,16)=aaa(i,1);
        % centeral part
        for j=1:(num-3)
            id=id+1;
            lines(id,1:4)=trans(i,(j*2+4):(j*2+7));
            lines(id,5)=i;
            lines(id,16)=aaa(i,1);
        end
        % last part
        id=id+1;
        lines(id,1:2)=trans(i,idx(end-1):idx(end));
        lines(id,3:4)=trans(i,4:5);
        lines(id,5)=i;
        lines(id,16)=aaa(i,1);
    else
        id=id+1;
        lines(id,1:4)=trans(i,2:5);
        lines(id,5)=i;
        lines(id,16)=aaa(i,1);
    end
end
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/region_ID_new0811.mat'); %
lines(:,11)=35;
lines(:,17)=region_ID(35);
lines(:,18)=0;
lines(1:id,1)=floor((55-lines(1:id,1))*120)+35*120+1; % conversion of lat to y
lines(1:id,3)=floor((55-lines(1:id,3))*120)+35*120+1; % conversion of lat to y
lines(1:id,2)=floor((lines(1:id,2)-73)*30)+(180+73)*30+1; % conversion of lon to x
lines(1:id,4)=floor((lines(1:id,4)-73)*30)+(180+73)*30+1; % conversion of lon to x

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/position_substation_2_CN0811_all.mat'); % 2*2° position_xy  lat;lon
% 1 行； 2 列； 10 pro ID；11 国家ID；17 region ID；18 该序号所分配的power demand (TWh/year)
[m,n] = find(position_xy(:,11)==35);
position_xy(m,:)=[];

lines = [lines;position_xy];
% N55-N15, E73-E138 lat1/120; lon1/30
id=size(lines,1); % id of transmission line
% lines(1:id,1)=floor((90-position_xy(1:id,1))*120)+1; % conversion of lat to y
% lines(1:id,2)=floor((position_xy(1:id,2)+180)*30)+1; % conversion of lon to x
% lines(1:id,3)=floor((90-position_xy(1:id,3))*120)+1; % conversion of lat to y
% lines(1:id,4)=floor((position_xy(1:id,4)+180)*30)+1; % conversion of lon to x
clear position_xy


%%

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp245/powerunit_w_pv_county.dat','-mat');
powerunit = powerunit_w;
clear powerunit_w
% load('H:/world/code/index_mineral_pv_county0811.mat') % 按照成本排序后保留的PV电厂原始序号
% powerunit = powerunit_w(index_mineral_pv,:);
% clear powerunit_w
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/GADM_pro120_xz2.mat')
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/GADM_county120_xz2.mat')
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/GADM_country120_xz2.mat')

% regions = [2,3,2,5,6,6,7,6,3,1,6,4,1,1,4,2,2,4,0,3,5,5,7,5,2,2,3,3,6,5,7,7,2,7];
num=size(powerunit,1);
% transmission line for substation
for i=1:num
    mindistance=1000000;
    substation=0;
    %     coun = powerunit(i,5);
    [m,n]=find(lines(1:id,11)==powerunit(i,5));
    if ~isempty(m)
        for j=1:size(m,1)
            distance=abs(powerunit(i,1)-lines(m(j),1))+abs(powerunit(i,2)-lines(m(j),2))*4;
            if distance<mindistance % & lines(m(j),11)== powerunit(i,5)
                if lines(m(j),3)~=0
                    prov=GADM_pro120(lines(m(j),3),lines(m(j),4));
                    if prov~=-1 % >=1 && prov<=34
                        mindistance=distance;
                        substation=m(j);
                    end
                end
                if lines(m(j),3)==0
                    mindistance=distance;
                    substation=m(j);
                end

            end
        end
    else
        for j=1:id
            distance=abs(powerunit(i,1)-lines(j,1))+abs(powerunit(i,2)-lines(j,2))*4;
            if distance<mindistance % & lines(m(j),11)== powerunit(i,5)
                if lines(j,3)~=0
                    prov=GADM_pro120(lines(j,3),lines(j,4));
                    if prov~=-1 % >=1 && prov<=34
                        mindistance=distance;
                        substation=j;
                    end
                end
                if lines(j,3)==0
                    mindistance=distance;
                    substation=j;
                end
            end
        end
    end
    lines(id+i,1:2)=powerunit(i,1:2); % start point of the line
    lines(id+i,3:4)=lines(substation,1:2); % end point of the line
    lines(id+i,5)=lines(substation,5); % major line
    lines(id+i,6)=substation;
    lines(id+i,7)=i;
    lines(id+i,8)=mindistance;
    lines(id+i,11)=powerunit(i,5);% country
    %     i
end

t=lines;
lines=t(1:(id+i),:); % delete unused data
for j=1:(id+i)
    lines(j,9)=floor(GADM_county120(lines(j,1),lines(j,2)));
    lines(j,10)=GADM_pro120(lines(j,1),lines(j,2));
end
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp245/tranmission_lines_all.dat','lines');

fprintf('<<< 运行完成: E3_transmission.m\n');
