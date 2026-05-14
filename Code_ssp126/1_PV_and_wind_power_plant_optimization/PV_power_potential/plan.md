# E6 加速改造执行计划：二分阶段只评估总装机，收敛后再完整保存

## 1. 改造目标

当前 `auto_run_PV.m` 在每一次二分迭代中都执行原始 `E6_opt_energy_grids_PV_3_country.m`。原始 E6 同时做了两类工作：

1. 计算每个 PV 场站在当前 `Relax_factor` 下的最优扩容层，并得到 `powers(:,30)` 装机容量；
2. 生成并保存完整结果，包括 `unitid_lcoe`、`unitid_lcoe_all`、`powers_PV_*.mat`、`optpowerunit_PV_*.mat`、`powerunit_IX_PV_*.mat`、`tranmission_lines_IX_*.mat` 等。

二分搜索阶段实际上只需要：

```matlab
total_installed_capa = sum(powers(:,30));
```

因此改造思路是：

- 二分搜索阶段：只计算 `total_installed_capa`，不保存文件，不生成 `unitid_lcoe` / `unitid_lcoe_all`；
- 二分收敛后：用最终 `Relax_factor` 再完整运行一次保存模式，生成与原始 E6 相同命名的输出文件到 `ANS_ssp126/tmp/`。

## 2. 新文件

新文件命名为：

```text
E6_opt_energy_grids_PV_3_country_fast.m
```

它是一个 MATLAB 函数，不再是 `run('xxx.m')` 风格脚本。

函数调用格式：

```matlab
[total_installed_capa, optpowerunit_PV, powers, CPPP111] = ...
    E6_opt_energy_grids_PV_3_country_fast(Relax_factor, save_output, BS_ANS);
```

参数说明：

| 参数 | 含义 |
|---|---|
| `Relax_factor` | 当前二分搜索使用的松弛系数 |
| `save_output` | `false` 表示只快速评估总装机；`true` 表示完整保存最终结果 |
| `BS_ANS` | `ANS_ssp126` 目录路径 |

返回值说明：

| 返回值 | 含义 |
|---|---|
| `total_installed_capa` | 当前 `Relax_factor` 下的总装机容量，单位 MW |
| `optpowerunit_PV` | 仅在 `save_output=true` 时返回完整排序结果；快速评估时为空 |
| `powers` | 每个场站的最优规模结果矩阵 |
| `CPPP111` | 每个场站最优点对应的累计装机容量 |

## 3. 相比原始 E6 的主要变化

### 3.1 二分阶段跳过大文件输出

原始 E6 每次都会保存：

```matlab
powers_PV_100GW_3_2_all2_5%_inilow.mat
CPPP111_PV_100GW_3_2_all2_5%_inilow.mat
unitid_lcoe_100GW_3_2_all2_5%_inilow.dat
unitid_lcoe_all_100GW_3_2_all2_5%_inilow.dat
optpowerunit_PV_100GW_3_2_all2_5%_inilow.mat
powerunit_IX_PV_100GW_3_2_all2_5%_inilow.mat
tranmission_lines_IX_100GW_3_2_all2_5%_inilow.mat
powerunit_num_IX_PV_100GW_3_2_all2_5%_inilow.mat
```

新版本中，只有当：

```matlab
save_output = true
```

时才会保存这些文件。二分搜索中的每一次调用都设置为：

```matlab
save_output = false
```

### 3.2 二分阶段不构造 `unitid_lcoe` 和 `unitid_lcoe_all`

原始 E6 每次都会初始化两个大矩阵：

```matlab
unitid_lcoe = zeros(21600,10800);
unitid_lcoe_all = zeros(21600,10800);
```

这两个矩阵只用于最终输出场站占用格点，不影响二分判断所需的总装机容量。

新版本只在最终保存模式中构造它们：

```matlab
E6_opt_energy_grids_PV_3_country_fast(Relax_factor, true, BS_ANS)
```

### 3.3 使用 `persistent` 缓存输入数据

二分过程中 `powerunit`、`costs`、折现因子、国家成本参数等不会随 `Relax_factor` 改变。新版本第一次调用时加载这些数据，后续二分迭代复用缓存。

注意：不要在二分循环内部执行 `clear all`、`clear functions` 或重新 `clear` 这个函数，否则缓存会失效。

### 3.4 预先建立 `costs` 的场站索引

原始 E6 在每个场站内反复执行：

```matlab
idx = find(costs(:,1)==mp(ii));
```

新版本在第一次加载时就把每个场站对应的 `costs` 行号预先存入 `cost_idx_cell{plant_id}`。之后每次二分只直接读取索引。

## 4. 如何修改 `auto_run_PV.m`

### 4.1 保留原有 E1-E5 控制逻辑

`run_E1_E5` 逻辑可以不改。注意：如果 E1 中存在 `clear global`，仍然要把 `BS_*` 和 `Relax_factor` 相关变量放在 E1-E5 之后。

### 4.2 替换二分循环中的 E6 调用

把原来的：

```matlab
run('E6_opt_energy_grids_PV_3_country.m');

total_installed_capa = sum(optpowerunit_PV(:,30));
```

替换为：

```matlab
total_installed_capa = E6_opt_energy_grids_PV_3_country_fast(Relax_factor, false, BS_ANS);
```

也就是说，二分阶段不再依赖 `optpowerunit_PV`，只直接返回总装机容量。

### 4.3 二分收敛后增加一次完整保存调用

在二分循环结束后，复制 `tmp/` 文件之前，增加：

```matlab
fprintf('=== Running final E6 save with converged Relax_factor ===\n');
[total_installed_capa, optpowerunit_PV] = E6_opt_energy_grids_PV_3_country_fast(Relax_factor, true, BS_ANS);
fprintf('Final total capacity after save: %.0f MW (%.2f GW)\n', total_installed_capa, total_installed_capa/1000);
```

这样 `ANS_ssp126/tmp/` 中会生成和原始 E6 对应的最终结果文件。然后继续执行你原来的：

```matlab
% 收敛后，将 tmp/ 内容复制到 ANS_ssp126/
```

即可。

## 5. 修改后的二分核心片段示例

```matlab
while (BS_GAP > 1000) && (BS_MAX - BS_MIN > 0.001)
    BS_ITER = BS_ITER + 1;
    Relax_factor = (BS_MIN + BS_MAX) / 2;
    fprintf('Iter %d: Relax_factor = %.6f\n', BS_ITER, Relax_factor);

    % 快速评估：只返回总装机，不保存文件，不构造 unitid_lcoe
    total_installed_capa = E6_opt_energy_grids_PV_3_country_fast(Relax_factor, false, BS_ANS);

    if total_installed_capa > BS_TARGET
        BS_MAX = Relax_factor;
    else
        BS_MIN = Relax_factor;
    end

    BS_GAP = abs(total_installed_capa - BS_TARGET);
    fprintf('  Total: %.0f MW, GAP: %.0f MW\n', total_installed_capa, BS_GAP);
end

fprintf('=== Binary search converged after %d iterations ===\n', BS_ITER);
fprintf('Final Relax_factor: %.6f\n', Relax_factor);

% 最终保存：只用收敛后的 Relax_factor 完整生成 tmp/ 结果
fprintf('=== Running final E6 save with converged Relax_factor ===\n');
[total_installed_capa, optpowerunit_PV] = E6_opt_energy_grids_PV_3_country_fast(Relax_factor, true, BS_ANS);
fprintf('Final total capacity: %.0f MW (%.2f GW)\n', total_installed_capa, total_installed_capa/1000);
```

## 6. 建议的完整使用步骤

### Step 1：备份原文件

```bash
cp E6_opt_energy_grids_PV_3_country.m E6_opt_energy_grids_PV_3_country.m.bak
```

### Step 2：把新文件放到同一目录

把 `E6_opt_energy_grids_PV_3_country_fast.m` 放在 `auto_run_PV.m` 同一目录，或确保 MATLAB path 能找到它。

### Step 3：修改 `auto_run_PV.m`

按第 4 节替换二分循环中的 E6 调用，并在二分收敛后增加最终保存调用。

### Step 4：测试一次快速评估

在 MATLAB 中先测试一个固定值：

```matlab
BS_ANS = '/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp126/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp126';
Relax_factor = 0;
total_installed_capa = E6_opt_energy_grids_PV_3_country_fast(Relax_factor, false, BS_ANS);
fprintf('Total = %.0f MW\n', total_installed_capa);
```

如果这个能跑通，再运行完整二分。

### Step 5：完整运行

```bash
matlab -batch auto_run_PV &> auto_run_PV.log
```

## 7. 校验建议

建议先用一个固定 `Relax_factor` 对比原始 E6 和新 E6 的结果：

1. 用原始 E6 跑一次，记录：

```matlab
sum(optpowerunit_PV(:,30))
```

2. 用新 E6 快速模式跑同一个 `Relax_factor`：

```matlab
total_installed_capa = E6_opt_energy_grids_PV_3_country_fast(Relax_factor, false, BS_ANS);
```

3. 二者应基本一致。

如果有很小差异，优先检查 `costunits01_2_all2.dat` 中同一场站的行是否按扩张层连续排列。新版本按 `costs(:,1)` 建立场站索引，并对该场站行号排序后累计；这对应代码意图，也更稳健。

## 8. 预期加速来源

加速主要来自三点：

1. 二分阶段不写 `.mat` / `.dat` 大文件；
2. 二分阶段不生成两个 `21600 × 10800` 的大矩阵；
3. 二分阶段复用输入数据和 `costs` 行索引。

最终保存模式仍然会比较慢，因为它需要生成完整的 `unitid_lcoe` / `unitid_lcoe_all` 和所有结果文件。但它只执行一次，而不是每次二分都执行。
