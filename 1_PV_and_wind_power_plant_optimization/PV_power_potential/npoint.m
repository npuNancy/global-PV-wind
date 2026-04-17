
% Author: Rong Wang // contact rongwang@fudan.edu.cn //
% Date: 2021.5.21
% Determine the number of grids as a function of the distance to the center
%
% -------------------------------------------------------------------------
% npoint.m（用于 E1：生成“理论累计点数曲线” np0）
% -------------------------------------------------------------------------
% 目的：
%   给定一个规则网格中的点集（通常取一个足够大的正方形窗口），以“加权曼哈顿距离”
%   从中心向外分层统计并累计点数，得到 np0(j)=半径层<=j 的理论累计点数。
%   后续 fdist2() 会用 npoint / np0 判断扩张是否过于分散。
%
% 距离定义：z = floor(|Δrow| + 4*|Δcol|) + 1
% -------------------------------------------------------------------------

function np0  =  npoint( gridx , gridy )

% (1) 初始中心：点集均值（四舍五入到索引）
x=round(mean(gridx,1));
y=round(mean(gridy,1));

% (2) 调整中心：选取一个真实格点，使其到点集的最小距离层最小
z=floor(abs(gridx-x)+abs(gridy-y)*4)+1;
zmin=min(z,[],1); idx1=find(z==zmin); % adjustment of the center
x=gridx(idx1(1));
y=gridy(idx1(1));

% (3) 重新计算每个点到中心的距离层号
z=floor(abs(gridx(:)-x)+abs(gridy(:)-y)*4)+1;

% (4) 按距离层统计并做累计：np0(j)=半径层<=j 的点数
np0=zeros(max(z,[],1),1);
for i=1:size(z,1)
    np0(z(i),1)=np0(z(i),1)+1;
end
for i=1:(size(np0,1)-1)
    np0(i+1,1)=np0(i,1)+np0(i+1,1);
end
np0(1,1)=1;


