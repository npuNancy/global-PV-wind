修改的 3 个优化文件：

|文件 |	修改内容|
|----|---|
|E6 (PV)|	+global Relax_factor; LCOE公式加 Relax_factor; save→tmp/; load→tmp/|
|E6 (Onshore)|	同上|
|E5 (Offshore)|	+global Relax_factor; LCOE公式加 Relax_factor; save→tmp/|


创建的 3 个 auto_run 脚本：

|文件|	目标装机量|	前置步骤|	搜索文件|
|----|---|---|---|
| auto_run_PV.m	    |  7,982,290 MW	    | E1-E5 |	E6 |
| auto_run_on.m    |  	4,047,320 MW	| E1-E5 |	E6 |
| auto_run_off.m    |  	404,050 MW	    | E1-E4 |	E5 |


运行方式： 先 cd 到对应目录，再执行：

```sh
matlab -batch auto_run_PV &> auto_run_PV.log
matlab -batch auto_run_on &> auto_run_on.log
matlab -batch auto_run_off &> auto_run_off.log
```



关键设计： 二分搜索状态变量使用 global 声明，确保 E6/E5 的 clear; 不会清除循环控制变量。收敛后自动将 tmp/ 结果复制到 ANS_ssp245/。

