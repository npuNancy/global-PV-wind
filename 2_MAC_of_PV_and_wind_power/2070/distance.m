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
