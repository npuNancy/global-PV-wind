All files are for a paper that is under review.

Please use these files with caution, as the paper is still under review.

Data, code or files here may be modified.

A notification will be released when there is update of the data.

Please note that '2040' and '2070' are optimization process of temporal distribution and matginal abatement cost of PV and wind power plants under C neutrality target year of 2040 and 2070, respectively.

Rong Wang

20 July 2023

Contact: rongwang@fudan.edu.cn


所有文件都是针对正在审查的论文。

请谨慎使用这些文件，因为该论文仍在审查中。

此处的数据、代码或文件可能会被修改。

当数据更新时，将发布通知。

请注意，“2040”和“2070”分别是2040年和2070年C中性目标年下光伏和风电场的时间分布和原始减排成本的优化过程。

王蓉

2023年7月20日

联系人：rongwang@fudan.edu.cn

---------------

这个目录下有大量重复代码。
重复最严重的几组
1. E21/E27（MAC_no替换电厂）— 16个文件，每组8个变体

- 同一组内8个文件之间只差2-3%（仅切换加载哪个数据文件、是否清零储能）
- E21 vs E27 也只差约10%（路径后缀不同、10 vs 11个时段）
- 14,800行可压缩为1,000行
2. E20（etrans_1000）— 11个文件

同子簇内差异 < 3%（仅注释/取消注释5-7行 + 输出文件名不同）
完全可以用一个文件 + 参数来控制
3. 跨版本对拷贝

对比	差异
E4 vs E12（labatu）	仅输入/输出文件路径后缀不同，~99%相同
E7 vs E14（unitmin/learnprice）	仅数据路径后缀不同，~95-98%相同
E9 vs E17 vs E19（marginalcost）	同类型储能跨版本，~95-99%相同
E8 vs E15（trans_capacity）	几乎100%相同，仅格式微差
4. E29（MAC2060）— 8个文件

仅时间时段映射和输出文件名不同，核心算法完全一致，~90-95%相同