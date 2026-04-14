All files are for a paper that is under review.

Please use these files with caution, as the paper is still under review.

Data, code or files here may be modified.

A notification will be released when there is update of the data.

Please note that run '1_PV_and_wind_power_plant_optimization' first to optimize spatial distribution and size of PV，onshorewind and offshore wind power plants, then run '2_MAC of PV and wind power' to obtain temporal distribution and matginal abatement cost of PV and wind power plants, lastly run '3_C neutrality' to obtain power composition in various year under C neutrality target year in 2040.

Rong Wang

11 November 2024

Contact: rongwang@fudan.edu.cn



所有文件都是针对正在审查的论文。

请谨慎使用这些文件，因为该论文仍在审查中。

此处的数据、代码或文件可能会被修改。

当数据更新时，将发布通知。

请注意，
首先运行“1_PV和风电场优化”，以优化PV、岸风和海上风电场的空间分布和规模，
然后运行“2_MAC的PV和风电”，以获得PV和风电厂的时间分布和原始减排成本，
最后运行“3_C中性”，以获得2040年C中性目标年下各年的电力构成。

王蓉

2024年11月11日

联系人：rongwang@fudan.edu.cn

```bash
cd 1_PV_and_wind_power_plant_optimization/UHV_station/
matlab -batch "0_UHV_station0722"
matlab -batch "eval(fileread('test_5-1.m'))"
```