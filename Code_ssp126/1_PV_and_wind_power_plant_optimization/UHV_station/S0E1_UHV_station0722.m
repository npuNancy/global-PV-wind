fprintf('>>> 正在运行: S0E1_UHV_station0722.m\n');
tic
clear;

% 调试输出，确认脚本启动
disp('S0E1_UHV_station0722!');

%% 1) 读取中国分区用电需求（用于中国 7 个分区站点）
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/powerdemand_monhour2070_ele288_1112_2_max.mat')  % 形状: (288, 3639), TWh/h
powerdemand_pro2060_ele = sum(powerdemand_monhour2070_ele288)'; % 按省份聚合为 3639*1 的列向量（单位 TWh/h），pro ID 从 0 开始，0-3638 共 3639 个省级单元
clear powerdemand_monhour2070_ele288

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/pro_CN_reg.mat') % 形状: (34, 2), 列1:pro ID; 列2:中国分区ID(1-7)
for i = 1:1:7
    [m,n] = find(pro_CN_reg(:,2)==i);
    powerdemand_CN2060(i,1) = sum(powerdemand_pro2060_ele(pro_CN_reg(m,1),1));
end

%% 2) 读取国家/省映射与 GDP 栅格，聚合各国需求
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/GDP_PPP2015.mat'); % 2015年PPP GDP栅格
% load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/GDP_PPP2015_mock.mat'); % 2015年PPP GDP栅格 Mock 数据，全部为 1，用于测试脚本运行
% disp('这里加载的是 GDP_PPP2015_mock.mat，里面的 GDP_PPP2015 栅格数据全部为 1，用于测试脚本运行。请确认后续计算结果是否符合预期。');

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/ID_pro3.mat')  % 形状: (3384, 4) % 1.FID; 2.FIRST_ID_0; 3.country ID; 4.FIRST_ID_1
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/GADM_pro120_xz.mat')  % 形状: (21600, 10800) % 全球 1/120°×1/30° 栅格上的省级（pro）编号栅格（0–3638）

% 先按国家聚合需求（1..192）
for i = 1:192
    [m,n]=find(ID_pro(:,3)==i);
    ind = unique(ID_pro(m,1)+1);
    % 剔除其他国家主体需求后该国主体需求（如 USA 剔除 Alaska 后的 USA 主体需求）
    powerdemand_country2060_ele_noothers(i,1) = sum(powerdemand_pro2060_ele(ind,1));
    clear m
    clear n
end

% 美国特殊处理：剔除 Alaska（pro=3401）后重算 USA 主体
for i = 184
    [m,n]=find(ID_pro(:,3)==i & ID_pro(:,1)~=3401);
    ind = unique(ID_pro(m,1)+1);
    % 剔除 Alaska 后的 USA 主体需求
    powerdemand_country2060_ele_noothers(i,1) = sum(powerdemand_pro2060_ele(ind,1));
    clear m
    clear n
end

% Alaska 单独聚合
[m,n]=find(ID_pro(:,1)==3401);
ind = unique(ID_pro(m,1)+1);
powerdemand_country2060_ele_noothers_Alaska = sum(powerdemand_pro2060_ele(ind,1));

%% 3) 根据国家面积确定是否采用 4 象限多站点
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/Area_country.mat') % km2 % 形状: (192, 1)
Q1 = prctile(Area_country,25); % 面积分位数，作为大国/小国划分标准
[mmm,n]=find(Area_country>Q1); % 大国列表 mmm（面积 > 25 分位数 Q1 的国家 ID），按 4 象限布站
UHV_station = zeros(192,1);
UHV_station(mmm,1) = 1;

%% 4) 生成各国 UHV 站点位置（大国 4 象限，小国 1 站点）
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/GADM_country120_xz.mat') % 形状: (21600, 10800)

% 将 Alaska 从 USA 中拆分为单独国家编号 184.1
[m,n]=find(GADM_pro120==3401);
GADM_country120(sub2ind(size(GADM_country120), m, n))=184.1; % Alaska
% 将 Alaska 的国家 ID 184.1 加入国家列表 mmm 中
mmm = [mmm;184.1];

n11 = 1; % UHV 站点序号
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/region_ID_new0811.mat'); % 形状: (192, 1)
for i = 1:size(mmm,1)
    % 非中国：按 4 象限布站（dom=1..4）. 中国ID=35
    if mmm(i)~=35
        [m,n] = find(GADM_country120==mmm(i)); % 找到该国的所有栅格点
        GDP_1 = sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m, n)))); % 该国 GDP 总量
        m_mean = round(mean(m,1)); % 该国栅格 row 的平均值（近似纬度中心）
        n_mean = round(mean(n,1)); % 该国栅格 col 的平均值（近似经度中心）
        m_mean_all(i,1) = m_mean; % 记录该国 row 平均值
        n_mean_all(i,2) = n_mean; % 记录该国 col 平均值

        for dom=1:4
            if dom==1
                idx=find(m>m_mean & n<=n_mean); % 左上
            elseif dom==2
                idx=find(m>m_mean & n>n_mean); % 右上
            elseif dom==3
                idx=find(m<=m_mean & n>n_mean); % 右下
            elseif dom==4
                idx=find(m<=m_mean & n<=n_mean); % 左下
            end

            % 按象限 GDP 占比分摊该国需求
            if mmm(i)~=184.1
                powerdemand = powerdemand_country2060_ele_noothers(mmm(i),1) * ...
                    sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m(idx), n(idx))))) / GDP_1;
            end
            if mmm(i)==184.1
                powerdemand = powerdemand_country2060_ele_noothers_Alaska * ...
                    sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m(idx), n(idx))))) / GDP_1;
            end

            % 站点位置：优先 GDP 加权中心，若该象限 GDP 全 0 则退化为几何中心
            if sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m(idx), n(idx)))))~=0
                position_c(n11,1) = round(sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m(idx), n(idx))).*m(idx)))./ ...
                    sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m(idx), n(idx))))));
                position_c(n11,2) = round(sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m(idx), n(idx))).*n(idx)))./ ...
                    sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m(idx), n(idx))))));
            end

            if sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m(idx), n(idx)))))==0
                position_c(n11,1) = round(mean(m(idx)));
                position_c(n11,2) = round(mean(n(idx)));
            end

            % 记录站点属性
            % position_c: 列1-2 站点 row/col；列3 country ID；列4 region ID；列5 pro ID；列6 分摊后需求；列7 象限编号
            position_c(n11,3) = mmm(i); % country ID
            position_c(n11,4) = region_ID(floor(position_c(n11,3)),1); % region ID
            position_c(n11,5) = GADM_pro120(position_c(n11,1),position_c(n11,2)); % pro ID
            position_c(n11,6) = powerdemand; % 分摊后需求
            position_c(n11,7) = dom; % 象限编号
            n11 = n11+1;
        end
        % i
    end

    % 中国：不做 4 象限，直接使用 7 个国内分区
    if mmm(i)==35
        position_c(n11:n11+6,3) = mmm(i); % country ID
        position_c(n11:n11+6,4) = region_ID(floor(position_c(n11,3)),1); % region ID
        position_c(n11:n11+6,5) = -1; % pro ID 在此脚本置为 -1
        position_c(n11:n11+6,6) = powerdemand_CN2060; % 7 分区需求
        position_c(n11:n11+6,7) = [1:1:7]'; % dom=1..7
        n11 = n11+7;
        % i
    end
end

% 小国（面积<=Q1）仅布置 1 个站点，dom=0
[mmm,n]=find(UHV_station==0);
for i = 1:size(mmm,1)
    [m,n] = find(GADM_country120==mmm(i));
    GDP_1 = sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m, n))));
    m_mean = round(mean(m,1));
    n_mean = round(mean(n,1));
    powerdemand = powerdemand_country2060_ele_noothers(mmm(i),1);

    if sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m, n))))~=0
        position_c(n11,1) = round(sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m, n)).*m))./ ...
            sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m, n)))));
        position_c(n11,2) = round(sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m, n)).*n))./ ...
            sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m, n)))));
    end
    if sum(sum(GDP_PPP2015(sub2ind(size(GDP_PPP2015), m, n))))==0
        position_c(n11,1) = m_mean;
        position_c(n11,2) = n_mean;
    end

    position_c(n11,3) = mmm(i); % country ID
    position_c(n11,4) = region_ID(floor(position_c(n11,3)),1); % region ID
    position_c(n11,5) = GADM_pro120(position_c(n11,1),position_c(n11,2)); % pro ID
    position_c(n11,6) = powerdemand;
    position_c(n11,7) = 0; % 单站点国家
    n11 = n11+1;
    % i
end

% 最终站点表：
% 列1 站点序号；列2-8分别是 row,col,country,region,pro,powerdemand,dom
UHV_Station_country = [[1:1:size(position_c,1)]' position_c];
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/UHV_Station_country_all.mat', 'UHV_Station_country', '-v7.3')

%% 5) 计算任意两站点间大圆距离（km）
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/UHV_Station_country_all.mat')
UHV_Station_country(:,1)=[];
position_c = UHV_Station_country;

% 栅格 row/col 转经纬度
position_c(:,1) = 90-position_c(:,1)/120+1/240; % row -> latitude
position_c(:,2) = position_c(:,2)/30-180-1/60; % col -> longitude

for i = 1:size(position_c,1)
    for j = 1:size(position_c,1)
        % 经差 <=180 度：直接计算
        if abs(position_c(i,2)-position_c(j,2))<=180
            distance_UHV_Station(i,j) = distance(position_c(i,1),position_c(i,2),position_c(j,1),position_c(j,2))/180*pi*6371; % km
        end

        % 经差 >180 度：跨日界线，先换算到等效经度再计算
        if abs(position_c(i,2)-position_c(j,2))>180
            if position_c(i,2)<0
                a=180+position_c(i,2);
                b=180-position_c(j,2);
                distance_UHV_Station(i,j) = distance(position_c(i,1),a,position_c(j,1),b)/180*pi*6371; % km
            end
            if position_c(i,2)>0
                a=180-position_c(i,2);
                b=180+position_c(j,2);
                distance_UHV_Station(i,j) = distance(position_c(i,1),a,position_c(j,1),b)/180*pi*6371; % km
            end
        end
    end
    % i
end

save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/ANS_ssp126/distance_UHV_Station_all.mat', 'distance_UHV_Station', '-v7.3')

function angDeg = distance(lat1Deg, lon1Deg, lat2Deg, lon2Deg)
%DISTANCE 计算两点间球面中心角（单位：度）。
% 用于替代 Mapping Toolbox 的 distance(lat1,lon1,lat2,lon2)。

deg2rad = pi / 180;
rad2deg = 180 / pi;

phi1 = lat1Deg .* deg2rad;
phi2 = lat2Deg .* deg2rad;
dphi = (lat2Deg - lat1Deg) .* deg2rad;
dlam = (lon2Deg - lon1Deg) .* deg2rad;

a = sin(dphi ./ 2) .^ 2 + cos(phi1) .* cos(phi2) .* sin(dlam ./ 2) .^ 2;
a = max(0, min(1, a));

c = 2 .* atan2(sqrt(a), sqrt(1 - a));
angDeg = c .* rad2deg;
end

% 输出调试信息
disp('Done');
fprintf('<<< 运行完成: S0E1_UHV_station0722.m\n');
