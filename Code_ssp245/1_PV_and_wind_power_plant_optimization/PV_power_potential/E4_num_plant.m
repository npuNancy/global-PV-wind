fprintf('>>> 正在运行: E4_num_plant.m\n');
% -------------------------------------------------------------------------
% E4_num_plant.m（UHV 分区/站点分配：给每个 PV 场站打上 dom(REG) 与 UHV 站点 ID）
% -------------------------------------------------------------------------
% 功能：
%   1) 将每个 PV 场站中心点写入 pos 栅格（pos(row,col)=plantId），便于按区域快速取场站集合。
%   2) 选出“面积较大”的国家（Area_country > Q1，Q1 为 25 分位）作为需要 UHV 分区的国家；
%      并把 Alaska（pro==3401）从 USA 单独剥离为 country=184.1。
%   3) 对这些国家：
%        - 非中国：以国家几何中心把国土分成 4 个象限 dom=1..4
%        - 中国：按 pro_CN_reg 把省级 pro 映射到 7 个分区 dom=1..7
%      然后把每个 dom 内的场站集合与 UHV_Station_country 表中同国同 dom 的站点 ID 对应。
%   4) 计算每个场站分摊到的需电量（把站点 demand 在 dom 内按电厂数量均分），并输出：
%        - powerdemand_plant_pv(plantId,1)：该场站对应的电力需求（TWh/year）
%        - REG_plant_pv(plantId,:) = [countryId, dom(REG), UHV_station_rowIndex]
%          其中 REG 在本项目中指“国家内部的 UHV 分区编号(dom)”，不是全球大区 region。
%
% 输出（写入 PV_power_potential/ANS_ssp245/）：
%   - Country_ID_withUHV.mat
%   - powerdemand_plant_pv_all.mat
%   - REG_plant_pv_all.mat
% -------------------------------------------------------------------------

tic
clear;

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp245/powerunit_w_pv_county.dat','-mat');
powerunit = powerunit_w;
clear powerunit_w
% load('H:/world/code/index_mineral_pv_county0811.mat') %
% 按照成本排序后保留的PV电厂原始序号 powerunit = powerunit_w(index_mineral_pv,:); clear
% powerunit_w

pos = zeros(21600,10800);
% pos(sub2ind(size(pos), powerunit(:,1), powerunit(:,2)))=1;
for i = 1:size(powerunit,1)
    pos(powerunit(i,1), powerunit(i,2))=i;
end

%
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/Area_country.mat')
Q1 = prctile(Area_country,25);
[mmm,n]=find(Area_country>Q1);
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/GADM_country120_xz2.mat')
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/GADM_pro120_xz2.mat')  % 0-3638
[m,n]=find(GADM_pro120==3401);
GADM_country120(sub2ind(size(GADM_country120), m, n))=184.1; % Alaska
mmm = [mmm;184.1];
Country_ID_withUHV = mmm;
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp245/Country_ID_withUHV.mat', 'Country_ID_withUHV', '-v7.3')  % 各电厂所在的REG的ID

load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/ANS_ssp245/UHV_Station_country_all.mat')
% 1SubstatIon; 2行；3列；4国家ID; 5region ID; 6pro ID(0-3638); 7该序号所分配的power
% demand (TWh/year); 8REG(1-4)
n11 = 1;
n12 = 1;
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/region_ID_new0811.mat'); %
load('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Data/pro_CN_reg.mat') % 第一列是pro ID，第二列是对应中国国内的region ID (1-7)
for i = 1:size(mmm,1)
    if mmm(i)~=35
        [m,n] = find(GADM_country120==mmm(i));
        m_mean = round(mean(m,1));
        n_mean = round(mean(n,1));
        m_mean_all(i,1) = m_mean;
        n_mean_all(i,2) = n_mean;

        % 将该国按几何中心 (m_mean,n_mean) 划分为 4 个 dom。
        % 注意：这里的“Upleft/Upright/...”是基于矩阵索引 m,n 的相对大小命名，
        % 不是严格的地理方位注释（地理方位需结合 row→纬度、col→经度的映射理解）。
        for dom=1:4
            if dom==1
                idx=find(m>m_mean & n<=n_mean); %  Upleft
            elseif dom==2
                idx=find(m>m_mean & n>n_mean); %  Upright
            elseif dom==3
                idx=find(m<=m_mean & n>n_mean); %  Downright
            elseif dom==4
                idx=find(m<=m_mean & n<=n_mean); %  Downleft
            end
            aa=unique(pos(sub2ind(size(pos), m(idx), n(idx))));
            aa(1)=[];

            % Num_pant_PV 用作中间表（按“国家-分区(dom)”展开到每个电厂）：
            %   col1: dom 编号（非中国 1-4；中国 1-7）
            %   col2: plantId（powerunit 的序号）
            %   col3: 该 dom 内 plant 数量（用于均分站点 demand）
            %   col4: countryId
            %   col5: UHV_Station_country 的站点 ID（实际存的是表第 1 列 SubstationID）
            if ~isempty(aa)
                Num_pant_PV(n12:n12+size(aa,1)-1,1) = dom;% UHV_Station_country序号
                Num_pant_PV(n12:n12+size(aa,1)-1,2) = aa;% 电厂序号
                Num_pant_PV(n12:n12+size(aa,1)-1,3) = size(aa,1); % 该部分的电厂个数
                Num_pant_PV(n12:n12+size(aa,1)-1,4) = mmm(i); % country ID
                [mma,nna]=find(UHV_Station_country(:,4)==mmm(i) & UHV_Station_country(:,8)==dom);
                Num_pant_PV(n12:n12+size(aa,1)-1,5) = UHV_Station_country(mma,1); % UHV Station的ID
                n11 = n11+1;
                n12 = n12+size(aa,1);
            end
            if isempty(aa)
                Num_pant_PV(n12,1) = dom;% UHV_Station_country序号
                Num_pant_PV(n12,2) = nan;% 电厂序号
                Num_pant_PV(n12,3) = 0; % 该部分的电厂个数
                Num_pant_PV(n12,4) = mmm(i); % country ID
                n11 = n11+1;
                n12 = n12+1;
            end
        end
        % i
    end

    if mmm(i)==35
        for dom=1:1:7
            [mp,np] = find(pro_CN_reg(:,2)==dom);
            aa1 = [];
            for iii = 1:size(mp,1)
                [mmm22,nnn22] = find(GADM_pro120==pro_CN_reg(mp(iii),1));
                if ~isempty(mmm22)
                    aa=unique(pos(sub2ind(size(pos), mmm22, nnn22)));
                    aa(1)=[];
                    aa1 = [aa1;aa];
                end
            end
            aa = aa1;
            clear aa1
            if ~isempty(aa)
                Num_pant_PV(n12:n12+size(aa,1)-1,1) = dom;% UHV_Station_country序号
                Num_pant_PV(n12:n12+size(aa,1)-1,2) = aa;% 电厂序号
                Num_pant_PV(n12:n12+size(aa,1)-1,3) = size(aa,1); % 该部分的电厂个数
                Num_pant_PV(n12:n12+size(aa,1)-1,4) = mmm(i); % country ID
                [mma,nna]=find(UHV_Station_country(:,4)==mmm(i) & UHV_Station_country(:,8)==dom);
                Num_pant_PV(n12:n12+size(aa,1)-1,5) = UHV_Station_country(mma,1); % UHV Station的ID
                n11 = n11+1;
                n12 = n12+size(aa,1);
            end
            if isempty(aa)
                Num_pant_PV(n12,1) = dom;% UHV_Station_country序号
                Num_pant_PV(n12,2) = nan;% 电厂序号
                Num_pant_PV(n12,3) = 0; % 该部分的电厂个数
                Num_pant_PV(n12,4) = mmm(i); % country ID
                n11 = n11+1;
                n12 = n12+1;
            end
        end
        % i
    end
end

aa=unique(Num_pant_PV(:,2));
aa(find(isnan(aa)==1))=[];

% 1SubstatIon; 2行；3列；4国家ID;
% 5region ID; 6pro ID(0-3638); 7该序号所分配的power demand (TWh/year); 8REG(1-4)
powerdemand_plant_pv = ones(size(powerunit,1),1)*(-1);
REG_plant_pv = ones(size(powerunit,1),3)*(-1);
for i = 1:size(aa,1)
    [m,n]=find(Num_pant_PV(:,2)==aa(i));
    powerdemand_plant_pv(Num_pant_PV(m,2),1) = UHV_Station_country(Num_pant_PV(m,5),7)./Num_pant_PV(m,3);
    REG_plant_pv(Num_pant_PV(m,2),1) = Num_pant_PV(m,4); % country ID
    REG_plant_pv(Num_pant_PV(m,2),2) = Num_pant_PV(m,1); % UHV_Station_country序号,1-4，China 1-7
    REG_plant_pv(Num_pant_PV(m,2),3) = Num_pant_PV(m,5); % UHV Station的ID
end
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp245/powerdemand_plant_pv_all.mat', 'powerdemand_plant_pv', '-v7.3')  % 各电厂分配的power demand (TWh/year)，该区域有UHV的地方才有需电量
save('/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp245/REG_plant_pv_all.mat', 'REG_plant_pv', '-v7.3')  % 各电厂所在的国家，REG的ID， UHV Station的ID



fprintf('<<< 运行完成: E4_num_plant.m\n');
