# china_pv_wind_matlab code_ssp245 代码说明文档

## 概述

`china_pv_wind_matlab/code_ssp245` 是一项关于中国光伏和风力发电时空优化的研究代码，基于 SSP245 气候情景。该代码在一篇 Nature 论文（Rong Wang, 2023）的框架基础上，引入了 **松弛系数（Relax_factor）** 机制，通过二分搜索调整 LCOE 曲线，使选定的场站总装机量精确达到未来的目标需求值。

与当前仓库中的全球优化代码不同，该代码仅针对中国区域，且增加了以下关键特性：

- 使用 SSP245 气候情景下的风险地图（risk map）筛选可用场地
- 通过松弛系数二分搜索实现目标装机量约束
- 支持批量处理多张风险地图（`search.m` / `search_wind.m`）

---

## 目录结构

```
code_ssp245/
├── README.txt                          # 原始说明（Rong Wang, 2023）
├── PV_power/                           # 光伏优化模块
│   ├── auto_run.m                      # 主入口：PV 优化 + 松弛系数二分搜索
│   ├── auto_run_simple.m               # 简化版入口
│   ├── search.m                        # 批量处理多张风险地图
│   ├── s1_powerunits.m                 # Step 1：识别可用光伏单元
│   ├── s2_transmission.m               # Step 2：输电线路连接与成本
│   ├── s3_powercosts.m                 # Step 3：各单元成本明细
│   ├── s4_powercosts_fig1b.m           # Step 4：成本可视化数据
│   ├── s5_PV_unitid_lcoe.m             # Step 5：LCOE 计算（含松弛系数）
│   ├── s6_opt_energy_grids_PV.m        # Step 6：按 LCOE 排序选取最优单元
│   ├── fdist2.m                        # 工具函数：距离计算
│   └── npoint.m                        # 工具函数：网格点操作
├── Wind_power/                         # 陆上风电优化模块
│   ├── run_base.m                      # 主入口：风电优化 + 松弛系数二分搜索
│   ├── search_wind.m                   # 批量处理多张风险地图
│   ├── step1_powerunits.m              # Step 1：识别可用风电机组
│   ├── step2_transmission.m            # Step 2：输电线路连接与成本
│   ├── step3_powercosts.m              # Step 3：各机组成本明细
│   ├── step4_powercosts_fig1b.m        # Step 4：成本可视化数据
│   ├── step5_LCOE.m                    # Step 5：LCOE 计算（含松弛系数）
│   └── step6_opt_energy_grids_Onshorewind.m  # Step 6：按 LCOE 排序选取最优单元
├── Offshore_wind_power potential/      # 海上风电模块
│   ├── 1_S_offshore.m                  # 识别可用海上区域（水深 < 60m）
│   ├── 2_cost_offshorewind.m           # 海上风电成本计算
│   ├── 3_ID_dist_offshore120.m         # 海上距离与分区
│   ├── 4_transmission_offshorewind.m   # 输电线路
│   ├── 5_powercosts_offshorewind.m     # 成本明细
│   └── 6_opt_energy_grids_offshorewind_1123.m  # 优化选址
└── Optimization_and_MAC/               # 时序优化与边际减排成本
    ├── step1_1_opt_time_PV.m           # PV 建设时序优化（4 阶段成本最小化）
    ├── step1_2_opt_time_ons.m          # 陆上风电建设时序优化
    ├── 1.3_optimization_time_off.m     # 海上风电建设时序优化
    ├── 1.4_optimization_time_IX_all.m  # 整合三类电源的时序
    ├── 2_power use efficiency and storage.m      # 电力利用效率与储能（固定负荷）
    ├── 3_trans_capacity and cost.m              # 特高压输电容量与成本（固定负荷）
    ├── 4.1.1_Marginalcost_battery_withtrans.m   # 电池储能边际成本
    ├── 4.1.2_Marginalcost_mechanicalsto_withtrans.m  # 机械储能边际成本
    ├── 4.1.3_compare_LCOE.m                    # 储能方案比较
    ├── 4.2_MAC2060.m                           # MAC 曲线（固定负荷，2060年）
    ├── 5.powergenerat_monhour_pv0928_8TW.m     # 8TW 光伏月/时发电曲线
    ├── 6.hourlypowerload_xz.m                  # 2060 年逐时电力负荷
    ├── 7_power use efficiency and storage_xz.m  # 电力利用效率与储能（灵活负荷）
    ├── 8_trans_capacity and cost_xz.m          # 特高压输电（灵活负荷）
    ├── 9.1.1_Marginalcost_battery_withtrans.m   # 电池储能边际成本（灵活负荷）
    ├── 9.1.2_Marginalcost_mechanicalsto_withtrans.m  # 机械储能边际成本（灵活负荷）
    ├── 9.1.3_compare_LCOE.m                    # 储能方案比较（灵活负荷）
    └── 9.2_MAC2060.m                           # MAC 曲线（灵活负荷，2060年）
```

---

## 核心机制：松弛系数（Relax_factor）

### 问题背景

原始 Nature 论文的方法是：按 LCOE 从低到高排序所有候选场站，选取一定比例的场站。但这种方式无法保证总装机量恰好满足未来的目标需求。

### 解决方案

引入 `Relax_factor`，在 LCOE 计算公式中加入一个可调参数：

```
LCOE = (Relax_factor + 总成本) / 年发电量
```

具体代码（`s5_PV_unitid_lcoe.m` 第 99 行）：

```matlab
lcoeunit(j,20) = (Relax_factor + sum(lcoeunit(j,11:19),2)) / lcoeunit(j,1)/degrat1yr/1000;
```

`Relax_factor` 的作用是整体平移 LCOE 曲线。通过二分搜索找到合适的值，使得按 LCOE 排序后选取的场站总装机量恰好等于目标值。

### 二分搜索流程

以 PV 为例（`auto_run.m`）：

```
1. 初始化：min_thres = -1000, max_thres = 1000
2. Relax_factor = (min_thres + max_thres) / 2
3. 用当前 Relax_factor 计算 LCOE → 选取场站 → 统计总装机量
4. 如果总装机量 > 目标值 → max_thres = Relax_factor（降低装机量）
   如果总装机量 < 目标值 → min_thres = Relax_factor（增加装机量）
5. 重复直到 |装机量差值| < 1000 MW 且搜索区间 < 0.001
6. 将最终结果从 tmp/ 复制到 base/
```

### 目标装机量

| 能源类型 | 目标装机量（MW） | 计算公式 |
|---------|-----------------|---------|
| 光伏 PV | ~3,445,058 | `5994944 * 1010 / 1757` |
| 陆上风电 | ~1,757,352 | `2113663 * 11.02 / 13.25` |

公式结构为 `基线目标装机量 × (SSP245 指标 / 基线指标)`，每一项含义如下：

**光伏 PV：`5994944 * 1010 / 1757`**

| 项 | 值 | 含义 |
|----|-----|------|
| `5994944` | 5,994,944 MW | 基线场景（Nature 论文原始结果）下中国 PV 的总装机量，即 `sum(optpowerunit_PV(:,30))` |
| `1757` | — | 基线场景下 PV 的某种资源指标（推测为等效利用小时数，full-load hours ≈ 1757 h → 容量因子约 20%） |
| `1010` | — | SSP245 场景下 PV 的同种资源指标（推测为等效利用小时数 ≈ 1010 h → 容量因子约 11.5%） |
| 比值 `1010/1757` | ≈ 0.575 | SSP245 相对基线的 PV 资源变化比例 |

**陆上风电：`2113663 * 11.02 / 13.25`**

| 项 | 值 | 含义 |
|----|-----|------|
| `2113663` | 2,113,663 MW | 基线场景下中国陆上风电的总装机量 |
| `13.25` | — | 基线场景下风电的某种资源指标（推测为平均风速 m/s 或容量因子相关指标） |
| `11.02` | — | SSP245 场景下风电的同种资源指标 |
| 比值 `11.02/13.25` | ≈ 0.832 | SSP245 相对基线的风电资源变化比例 |

> **关于指标含义的说明**：代码中未对 1010、1757、11.02、13.25 这四个数值的含义做注释。根据数值量级推断，它们可能代表等效利用小时数（PV）和风速/容量因子指标（风电），用于将基线场景的目标装机量按 SSP245 的气候资源变化进行缩放。缩放后的目标装机量确保在 SSP245 的太阳能/风能资源条件下，仍能达到与基线场景相当的发电量目标。

---

## 运行流程

### 第一阶段：场站选址（空间优化）

```
并行运行：
  PV_power/auto_run.m ──────────┐
  Wind_power/run_base.m ────────┤
  Offshore_wind_power/ (step 1-6)┤
                                 ▼
                    各模块独立输出优化后的场站数据
```

每个模块的内部流程一致：

1. **Step 1 — 识别可用场地**：基于气象数据（太阳辐射/风速）、土地利用、坡度、生态保护区、DEM 等筛选可用网格单元
2. **Step 2 — 输电线路**：计算每个单元到最近变电站的连接距离和成本
3. **Step 3 — 成本计算**：包括组件、逆变器、变电站、输电线路、土地、碳排放等 12 项成本明细
4. **Step 4 — 成本可视化**：生成用于图表的数据
5. **Step 5 — LCOE 计算**：含松弛系数，为每个场站计算度电成本
6. **Step 6 — 优化选取**：按 LCOE 排序，选取最优场站

### 第二阶段：时序优化与 MAC 曲线

按以下顺序依次运行（见 `Optimization_and_MAC/README.txt`）：

```
步骤 1：建设时序优化
  step1_1_opt_time_PV.m      → PV 建设时序（4 个十年期）
  step1_2_opt_time_ons.m     → 陆上风电建设时序
  1.3_optimization_time_off.m → 海上风电建设时序
  1.4_optimization_time_IX_all.m → 整合

步骤 2-4：固定负荷场景
  2_power use efficiency and storage.m   → 电力利用效率
  3_trans_capacity and cost.m            → 特高压输电
  4.1.1 ~ 4.1.3                         → 储能方案选择
  4.2_MAC2060.m                          → MAC 曲线

步骤 5-9：灵活负荷场景
  5. powergenerat_monhour_pv0928_8TW.m   → 逐时发电曲线
  6. hourlypowerload_xz.m                → 逐时电力负荷
  7 ~ 9.2                                → 同步骤 2-4，但使用优化的逐时负荷
```

---

## 关键参数

### 经济参数

| 参数 | 值 | 说明 |
|------|---|------|
| 汇率 | 1 RMB = 1/6.8967 USD | 人民币转 2019 年美元 |
| 折现率 | 5%/年 | 资金时间价值 |
| 光伏组件价格 | 1.75 RMB/Wp | 含支架 0.32、安装 0.75 等 |
| 逆变器价格 | 0.14 RMB/Wp | 每 10 年更换 |
| 电厂寿命 | 25 年 | 光伏和风电 |
| 化石燃料排放因子 | 0.783 tCO2/MWh | 替代化石能源的碳减排 |
| 碳-二氧化碳换算 | CO2_C = 0.2727 | C → CO2 换算系数 |

### 学习率（技术进步导致成本下降）

| 技术 | 阶段 1 学习率 | 阶段 2 学习率 |
|------|-------------|-------------|
| 光伏 | LR1 = 0.32 | LR2 = 0.18 |
| 陆上风电 | LR1 = 0.10 | LR2 = 0.18 |
| 海上风电 | LR1 = 0.10 | LR2 = 0.18 |

学习价格公式：`learnprice = (累计装机/初始装机) ^ (log(1-LR)/log(2))`

### 储能成本

| 类型 | 功率成本 Cp | 能量成本 Ce | O&M | 寿命 |
|------|-----------|-----------|-----|------|
| 电池储能 | 595.73 $/kW | 345 $/kWh | 1.5 $/kWh | 15 年 |
| 机械储能 | 1200 $/kW | 100 $/kWh | 1.5 $/kWh | 50 年 |

### 建设时序优化

将 2020-2060 分为 4 个十年期（p1, p2, p3, p4=100%），通过三重循环遍历所有可能的建设进度组合（p1+p2+p3 ≤ 100），选取总成本最小的方案。每期的模块成本乘以对应阶段的学习价格。

---

## 数据流

### 输入数据

```
/data6/lisibo/wind_optimization/energy/data_ours/riskmap/
├── riskmap_PV/          # SSP245 光伏风险地图（多个 .mat 文件）
├── riskmap_wind/        # SSP245 风电风险地图
└── riskmap_new_LR/      # 基线风险地图

/data6/lisibo/wind_optimization/energy/
├── powerdemand_ele_c.mat   # 2060 年各行业各省份需电量
└── SRTM30_CN120.mat        # 中国地形数据（水深判断）
```

### 中间结果

```
ANS_ssp245_PV/
├── tmp/                 # 二分搜索过程中的临时结果
│   ├── powerunit.dat    # 场站位置与属性
│   ├── unitid.dat       # 网格-场站映射
│   ├── costs.dat        # 成本明细矩阵
│   └── optpowerunit_PV.mat  # 优化后的场站（按 LCOE 排序）
├── base/                # 最终确定的结果（搜索完成后从 tmp/ 复制）
└── {riskmap_name}/      # 各风险地图对应的独立结果

ANS_ssp245_wind/
└── LR_W_CF/             # 学习率-风电-容量因子路径下的结果

ANS_ONS1/                # 陆上风电基线结果
ANS_OFFS1/               # 海上风电基线结果
ANS/                     # 共享结果（MAC 曲线、储能、输电等）
```

---

## 与当前仓库代码的关系

| 维度 | 当前仓库（全球优化） | code_ssp245（中国优化） |
|------|-------------------|----------------------|
| 空间范围 | 全球 | 中国 |
| 气候情景 | 基线（无 SSP 区分） | SSP245 |
| 装机量约束 | 按比例选取 | 松弛系数 + 目标值约束 |
| 风险地图 | 无 | 使用 SSP245 风险地图筛选 |
| 建设时序 | 4 阶段遍历优化 | 相同方法 |
| MAC 计算 | 含跨国输电 | 仅国内输电 |
| 入口脚本 | run_all_2070.sh | auto_run.m / run_base.m |

---

## 注意事项

1. 代码中的路径指向 `/data6/lisibo/wind_optimization/energy/`，属于另一位作者的目录，运行前需根据实际数据位置修改
2. 海上风电模块不使用松弛系数，直接按 LCOE 优化（因为海上风电场站数量有限，仅 11 个省级区域）
3. `search.m` 会遍历所有风险地图文件，对每张地图尝试 50-100 百分位阈值，自动寻找能成功收敛的阈值
4. `Optimization_and_MAC` 中的步骤 5-9 使用"灵活负荷"（xz 后缀），是对步骤 2-4 的改进：使用优化的逐时负荷曲线替代固定负荷曲线
5. MAC 曲线按 B 值（边际减排成本，$/tCO2）排序，在 8 TW 累计装机处截断
6. 碳排放修正考虑了替代能源类型：95.67% 煤电 + 4.07% 气电 + 0.26% 油电的排放因子加权
