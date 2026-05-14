
% Author: Rong Wang // contact rongwang@fudan.edu.cn //
% Date: 2021.5.21
% Determine the number of grids as a function of the distance to the center
%
% -------------------------------------------------------------------------
% fdist2.m（用于 E1：在一个候选域内“从中心向外扩张”，确定电站的紧凑范围）
% -------------------------------------------------------------------------
% 输入：
%   gridx, gridy   : 子域内“适宜格点”的行列坐标（同一裁剪窗口坐标系）
%   gridx2, gridy2 : 子域内“所有格点”（用于 unitid_all）的行列坐标
%
% 全局参数（由 E1 设置）：
%   np0        : 理论累计点数曲线（npoint() 生成），用于把扩张曲线归一化
%   npfraction : 紧凑度阈值（默认 0.6）。当累计点数/理论累计点数 > npfraction 时，
%                认为扩张已经“太分散”，用该距离层作为电站可接受的最大半径。
%
% 距离定义（各向异性）：
%   z = floor(|Δrow| + 4*|Δcol|) + 1
%   其中经向(列)差乘 4，是为了与 1/120°×1/30° 的分辨率比例匹配。
%
% 输出：
%   x,y  : 调整后的中心点（选取使 z 最小的一个实际格点作为中心）
%   num  : 在阈值距离层内的“适宜格点”数量
%   xy   : 阈值距离层内的适宜格点坐标集合 (num×2)
%   xy12 : 阈值距离层内的“所有格点”坐标集合
% -------------------------------------------------------------------------

function [ x, y, num, xy, xy12 ]  =  fdist2( gridx , gridy , gridx2 , gridy2 )

global np0 npfraction

% (1) 先用适宜格点的均值作为“初始中心”（可能不是一个真实格点）
x=round(mean(gridx,1));
y=round(mean(gridy,1));

% (2) 计算每个适宜格点到初始中心的距离层，并把中心调整到“距离最小”的一个真实格点上
z=floor(abs(gridx-x)+abs(gridy-y)*4)+1;
zmin=min(z,[],1); idx1=find(z==zmin); % adjustment of the center
x=gridx(idx1(1));
y=gridy(idx1(1));

% (3) 以调整后的中心为基准，得到：
%     z   ：适宜格点的距离层号
%     z22 ：所有格点的距离层号（用于 unitid_all）
z=floor(abs(gridx(:)-x)+abs(gridy(:)-y)*4)+1;
z22=floor(abs(gridx2(:)-x)+abs(gridy2(:)-y)*4)+1;

% (4) 统计并累计：每个距离层以内包含多少“适宜格点”
npoint=zeros(max(z,[],1),1);
for i=1:size(z,1)
    npoint(z(i),1)=npoint(z(i),1)+1;
end
for i=1:(size(npoint,1)-1)
    npoint(i+1,1)=npoint(i,1)+npoint(i+1,1);
end
npoint(1,1)=1;

%     z2=npoint(:,1)./np0(1:size(npoint,1),1);
if size(npoint,1)<=size(np0,1)
    z2=npoint(:,1)./np0(1:size(npoint,1),1);
else
    z2=npoint(1:size(np0,1),1)./np0(:);
end
% (5) 用归一化扩张曲线 z2=npoint/np0 判断“扩张紧凑度”，超过阈值 npfraction 时停止。
%     idx2(end) 就是允许的最大距离层号（电站的“紧凑半径”）。
idx2=find(z2>npfraction);

num=npoint(idx2(end),1);

idx3=find(z<=idx2(end));
xy=zeros(size(idx3,1),2);
xy(:,1)=gridx(idx3);
xy(:,2)=gridy(idx3);

idx32=find(z22<=idx2(end));
xy12=zeros(size(idx32,1),2);
xy12(:,1)=gridx2(idx32);
xy12(:,2)=gridy2(idx32);

