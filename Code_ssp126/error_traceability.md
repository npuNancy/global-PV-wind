# E4_1 原始代码错误追溯文档

> 以 `Code_ssp126` 为例，ssp245/ssp585 机制相同。

---

## Too Long; Didn't Read：

核心结论：

根因链：E5 中部分格点 electricity=0 → E6 中 LCOE=NaN/Inf → auto_run 二分搜索使更多电站不可行 → E4_1 中某些国家全部电站无效

4 个 Bug 的关系：不是独立 bug，而是一条因果链——上游数据异常 → 粗搜索失败（Bug 2）→ 细搜索也失败（Bug 3）→ 变量残留跨国污染（Bug 1）→ 映射值非法（Bug 4）

Code/ 不受影响的原因：Code/ 没有 Relax_factor，所有电站都有有效 LCOE，E4_1 的"每个国家至少有有效电站"的隐含假设始终成立。Bug 只在 Code_ssp* 引入装机容量约束后才暴露。


## 1. 数据流水线概览

```
E1 (场站选址) ──→ powerunit_w_pv_county.dat        (场站坐标/国家映射)
                 suitableland_PV_sameC.dat          (适宜土地栅格)

E2 (合并拼接) ──→ powerunit_w_pv_county.dat        (全球场站合并)
                 unitid_w_pv_county.dat             (格点→场站映射)

E3 (输电线路) ──→ tranmission_lines_all.dat         (主干线+接入线)

E4 (需求分配) ──→ powerdemand_plant_pv_all.mat      (场站级需求)
                 REG_plant_pv_all.mat               (场站→区域映射)

E5 (成本计算) ──→ costunits01_2_all2.dat            (成本单元 costs 矩阵)

E6 (LCOE 优化) ──→ optpowerunit_PV_*.mat            (按LCOE排序的场站清单)  ← E4_1 直接加载
                   powerunit_IX_PV_*.mat            (排序索引)
                   powerunit_num_IX_PV_*.mat        (排序后的场站信息)

auto_run_PV.m ── 二分搜索 Relax_factor → 控制 E6 的总装机容量 = BS_TARGET
```

---

## 2. Code_ssp* 与 Code/ 的关键区别

| | Code/ | Code_ssp126/ |
|---|---|---|
| E6 LCOE 公式 | `sum(costs)/elec/...` | `(Relax_factor + sum(costs))/elec/...` |
| Relax_factor | 无（固定为0） | 二分搜索，ssp126 收敛到 -105.327 |
| 容量控制 | 无约束（全量输出） | BS_TARGET = 11,510 GW |
| auto_run 脚本 | 无 | auto_run_PV.m（二分搜索） |
| 结果 NaN | 0 | 294,666 个 NaN（49,111 个 LCOE = NaN） |

**关键影响**：负 Relax_factor 使 LCOE 升高，更多电站变得"不可行"（LCOE = Inf/NaN），导致下游 E4_1 中部分国家所有电站的 LCOE 均为无效值。

---

## 3. 上游 .mat 数据潜在问题分析

### 3.1 E5 输出：`costunits01_2_all2.dat`（costs 矩阵）

| 列 | 含义 | 潜在问题 |
|---|---|---|
| costs(:,3) | 年发电量 TWh/year | **可为 0**：某些格点的太阳能容量因子 CP_PV_all = 0（高纬度、荒漠等），导致该成本单元 electricity = 0 |
| costs(:,11) | 装机容量 MW | 通常 > 0（取决于土地面积），不受发电量影响 |

**后果**：如果某电站的所有成本单元 electricity = 0，则该电站无法计算有效 LCOE。

### 3.2 E6 输出：`optpowerunit_PV_*.mat`（67,671 × 34）

| 列 | 含义 | E6 产生问题的机制 |
|---|---|---|
| col 1 | 年发电量 TWh/year | 来源于 `costs(:,3)` 的累积。若所有层的 electricity = 0，则 col 1 = 0 |
| col 20 | LCOE USD/kWh | **NaN 来源**：`LCOE = (Relax_factor + sum(costs)) / electricity / ...`。当 electricity = 0 时，0/0 = NaN |
| col 30 | 装机容量 MW | **可为 0**：E6 仅在 `jopt ~= 0` 时赋值 `powers(mp(ii),30) = ...`。若所有 LCOE = Inf/NaN → jopt 保持 0 → col 30 保持初始值 0 |

**E6 代码关键路径**（原版 E6_opt_energy_grids_PV_3_country.m）：

```matlab
jopt = 0;
lcoemin = 1000;
for j = 1:size(idx,1)
    electricity = costs(idx(j),3);
    ...
    lcoeunit(j,20) = (Relax_factor + sum(lcoeunit(j,11:19),2)) ...
                      / lcoeunit(j,1) / degrat1yr(coun,1) / 1000;
    if lcoeunit(j,20) < lcoemin
        jopt = j;
        lcoemin = lcoeunit(j,20);
    end
end
% 仅当 jopt ~= 0 时才写入 powers
if jopt ~= 0
    powers(mp(ii),1:20) = lcoeunit(j,1:20);
    ...
    powers(mp(ii),30) = sum(costs(idx(1):idx(j),11),1);
end
```

**当 jopt = 0 时**：`powers(mp(ii),:)` 保持全零（初始化为 `zeros(numpowerunit,30)`），col 20 = 0（不是 NaN）。

但在 E6_fast 中，排序后 NaN 会出现在最终 `optpowerunit_PV` 中：
```matlab
[~, IX] = sort(powers(:,20), 1);   % col 20 = 0 的电站排在 NaN 前面
optpowerunit(:,1:30) = powers(IX,1:30);
```

实际数据统计（Code_ssp126 PV）：
- 总电站：67,671
- LCOE = NaN：49,111 个（72.6%）
- 发电量 = 0：63,243 个（93.4%）
- 装机容量总和：2,289.7 TW（与 Code/ 完全相同）

---

## 4. E4_1 Bug 追溯链

### Bug 1：`optpowerunit_IX` 跨国污染

**触发条件**：某个国家在矿物筛选后没有任何电站（`optpowerunit` 为空）

**代码路径**：
```matlab
% line 203-206
for country = 1:1:192
    [id_m_pv,n] = find(powerunit_num_IX_PV_ori(:,1)==country);
    optpowerunit = [optpowerunit_PV(id_m_pv,:)];
    numpowerunit_pv(country,1) = size(optpowerunit,1);
    if ~isempty(optpowerunit)     % ← 空则跳过整个处理块
        ...
        optpowerunit_IX(i,1:40) = optpowerunit(i2,1:40);  % ← 写入数据
        ...
    end
    % ← 没有 else 分支来清空 optpowerunit_IX！
end
```

**问题**：当国家 N 的 `optpowerunit` 为空时，`optpowerunit_IX` **不会被清空**，保留国家 N-1 的数据。当国家 N+1 处理时：
- `size(optpowerunit_IX,1)` 仍然是 N-1 的电站数
- 后续 `unit_PV(bb,1) = i` 的映射会将 N-1 的数据错误分配给 N+1

**根因追溯**：

```
E4_1 line 203-206: 找当前国家的电站
    ↓
powerunit_num_IX_PV_ori 经矿物筛选后，某些国家被完全过滤掉
    ↓
index_mineral_pv（Code_ssp126 版本包含全部 67,671 个电站）
    ↓
但经 ismember 筛选 + 按国家拆分后，某些小国家可能无电站
    ↓
optpowerunit_IX 未清空 → 跨国污染
```

### Bug 2：粗搜索 `penemin` 为空

**触发条件**：某个国家的所有电站 LCOE = NaN 或容量 = 0

**代码路径**：
```matlab
% line 305: 计算渗透比例
optpowerunit_IX(:,36) = optpowerunit1(:,30) / optpowerunit1(end,30);
%                                   累计容量          总容量

% line 318: 粗搜索中查找渗透率阈值
idx = find(optpowerunit_IX(:,36) >= pene(1,1));
if isempty(idx), continue; end
```

**问题链条**：

```
1. E5: 某些国家的电站全部 electricity = 0
   → costs(:,3) = 0

2. E6: jopt = 0（无法找到最小 LCOE）
   → powers(:,30) = 0（装机容量未赋值）

3. E4_1 line 302-304: 累计容量
   optpowerunit1(i,30) = optpowerunit1(i-1,30) + optpowerunit_IX(i,30)
   → 全为 0

4. E4_1 line 305: 渗透率
   optpowerunit_IX(:,36) = 0 / 0 = NaN
   → 所有渗透率 = NaN

5. E4_1 line 318: 查找
   find(NaN >= 0.01) → 空
   → 所有 p1/p2/p3/p4 组合都 continue

6. E4_1 line 370: penemin 从未被赋值
   → penemin 仍为空 []

7. E4_1 line 379:
   peneminA = round(penemin(:,1)*100)
   → "Index in position 1 exceeds array bounds" 崩溃
```

**具体案例**：country 27（葡萄牙）和 country 28 的上游数据中，经 Relax_factor 调整后 LCOE 全为无效值，导致所有电站容量为 0。

### Bug 3：`unitmin` 为空导致 unit_PV 映射崩溃

**触发条件**：Bug 2 的 fallback 也失败（细搜索同样无有效配置）

**代码路径**：
```matlab
% line 505-516: 使用 unitmin 将电站映射到建设阶段 1-10
unit_PV(unit_PV <= unitmin(1,1) & unit_PV > 0) = 1;
unit_PV(unit_PV <= unitmin(2,1) & unit_PV > unitmin(1,1)) = 2;
...
unit_PV(unit_PV <= unitmin(10,1) & unit_PV > unitmin(9,1)) = 10;
```

**问题**：如果粗搜索和细搜索都未找到有效配置，`unitmin` 保持空 `[]`。访问 `unitmin(1,1)` 会报索引越界错误。

### Bug 4：`unit_PV_global` 未映射到 1-10

**触发条件**：`unitmin` 使用了上一国家的残留值（Bug 1 的副作用）

**代码路径**：
```matlab
% line 542-545
[m,n] = find(unit_PV ~= 0);
if ~isempty(m)
    unit_PV_global(m,1) = unit_PV(m,1);
end
```

**问题**：如果 `unitmin` 来自上一国家，`unit_PV` 的值可能不在 1-10 范围内（例如 11、15 等异常值），导致 `unit_PV_global` 存在非法值。

---

## 5. 根因汇总

```
                          ┌─────────────────────────────┐
                          │  Data/CP_PV_all.mat          │
                          │  (太阳能容量因子，全球栅格)     │
                          └──────────┬──────────────────┘
                                     │ 部分格点 = 0
                                     ▼
                    ┌────────────────────────────────────┐
                    │  E5: costs(:,3) = 0 (electricity)  │
                    │  costs(:,11) > 0 (capacity)        │
                    └──────────┬─────────────────────────┘
                               │
                               ▼
                    ┌────────────────────────────────────┐
                    │  E6: LCOE = (Relax_factor + costs) │
                    │       / electricity = Inf / NaN    │
                    │  → jopt = 0 → powers = 0          │
                    └──────────┬─────────────────────────┘
                               │
                    ┌──────────┴─────────────────────┐
                    │  auto_run_PV.m: 二分搜索        │
                    │  Relax_factor = -105.327        │
                    │  → 更多电站 LCOE 超出可行范围     │
                    └──────────┬─────────────────────┘
                               │
                               ▼
          ┌─────────────────────────────────────────────────┐
          │  E4_1 加载 optpowerunit_PV                       │
          │  某些国家所有电站: col1=0, col20=NaN, col30=0   │
          └────────┬────────────────┬───────────────────────┘
                   │                │
        ┌──────────▼──────┐  ┌─────▼───────────────┐
        │ Bug 1: 国家为空  │  │ Bug 2: 粗搜索失败    │
        │ → optpowerunit_ │  │ → penemin = []       │
        │   IX 残留上国   │  │ → 索引越界崩溃       │
        └────────┬────────┘  └─────┬───────────────┘
                 │                 │
                 ▼                 ▼
        ┌──────────────┐  ┌──────────────────────┐
        │ Bug 4:        │  │ Bug 3: 细搜索也失败   │
        │ unit_PV_global│  │ → unitmin = []       │
        │ 非法值 1-10   │  │ → 索引越界崩溃       │
        └──────────────┘  └──────────────────────┘
```

---

## 6. 问题数据统计

### 6.1 Code_ssp126 PV 数据

| 指标 | 数值 |
|---|---|
| 总电站数 | 67,671 |
| LCOE = NaN 的电站 | 49,111 (72.6%) |
| 发电量 = 0 的电站 | 63,243 (93.4%) |
| 装机容量总和 | 2,289.7 TW（与 Code/ 完全相同） |
| 发电量总和 | 1,219,004 TWh（Code/ 为 11,829,912 TWh） |

### 6.2 Code_ssp126 Onshore Wind 数据

| 指标 | 数值 |
|---|---|
| 总电站数 | 57,817 |
| LCOE = NaN | 23,391 (40.4%) |
| 发电量 = 0 | 52,680 (91.3%) |
| 装机容量总和 | 1,671.4 TW |

### 6.3 Code_ssp126 Offshore Wind 数据

| 指标 | 数值 |
|---|---|
| 总电站数 | 19,722 |
| NaN | 0 |
| 发电量总和 | 19,047,255 TWh |

---

## 7. 核心结论

**E4_1 的 bug 不是 E4_1 自身逻辑错误，而是缺少对上游数据异常的防御性处理。**

1. **上游数据特性**：Code_ssp* 通过二分搜索 Relax_factor 控制装机容量，导致大量电站的 LCOE 变为 NaN/Inf。这是设计行为，不是数据错误。

2. **E4_1 的假设**：原始 E4_1 代码假设每个国家至少有一些电站拥有有效的 LCOE 和容量。这个假设在 Code/ 中成立（Relax_factor = 0，所有电站都有有效 LCOE），但在 Code_ssp* 中不成立。

3. **需要修复的地方**：
   - 循环开始时清空 `optpowerunit_IX`、`unitmin`、`penemin` 等变量
   - 验证 `unit_PV_global` 值域在 1-10
   - 其他

4. **Code/ 不受影响**：因为 Code/ 的 E6 没有 Relax_factor，所有电站都有有效 LCOE，E4_1 的假设始终成立。这解释了为什么 bug 只在 Code_ssp* 中暴露。
