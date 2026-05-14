
% 运行指定的脚本
Relax_factor = 50;
% run('s1_powerunits.m');
% run('s2_transmission.m');
% run('s3_powercosts.m');
% run('s4_powercosts_fig1b.m');
run('s5_PV_unitid_lcoe.m');
run('s6_opt_energy_grids_PV.m');
sum(optpowerunit_PV(:,30))
