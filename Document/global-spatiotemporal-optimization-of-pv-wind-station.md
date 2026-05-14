# 计划：为 `Code_ssp*/` 添加松弛系数二分搜索机制

## 背景

中国区域场站选址代码（`china_pv_wind_matlab_lisibo/code_ssp245`）通过在 LCOE 公式中引入松弛系数 `Relax_factor`，再用二分搜索使其匹配目标装机量。现在需要将同一机制移植到全球场站选址代码的 SSP245 版本（`Code_ssp245/`）。

**目标装机量（硬编码）：**
- 光伏 PV：7982.29 GW = 7,982,290 MW
- 陆上风电 Onshore：4047.32 GW = 4,047,320 MW
- 海上风电 Offshore：404.05 GW = 404,050 MW
- 总风电：4451.37 GW（陆上约 90.92% + 海上约 9.08%）

**影响范围：仅场站选址阶段（1_PV_and_wind），MAC 阶段（2_MAC）不修改。**

**关键差异：**
- 中国代码将 LCOE 计算（s5）和排序优化（s6）拆成两个文件，在 `auto_run.m` 中循环调用
- 全球代码把 LCOE 计算和排序优化写在同一个文件里（PV/Onshore 是 E6，Offshore 是 E5）
- 全球代码按国家循环处理，中国代码按全国一次性处理

## 需修改的文件

### 1. 修改 LCOE 公式（3 个文件）

在每个优化文件的 LCOE 公式中加入 `Relax_factor`（全局变量），改为 `global Relax_factor`。

**文件 1：** `Code_ssp245/1_PV_and_wind_power_plant_optimization/PV_power_potential/E6_opt_energy_grids_PV_3_country.m`
- 第 213 行，当前公式：
  ```matlab
  lcoeunit(j,20) = sum(lcoeunit(j,11:19),2) / lcoeunit(j,1) / degrat1yr(coun,1) / 1000;
  ```
- 改为：
  ```matlab
  lcoeunit(j,20) = (Relax_factor + sum(lcoeunit(j,11:19),2)) / lcoeunit(j,1) / degrat1yr(coun,1) / 1000;
  ```
- 在文件开头（`tic` 之后）添加：`global Relax_factor;`

**文件 2：** `Code_ssp245/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/E6_opt_energy_grids_Onshorewind.m`
- 第 161 行，当前公式同上
- 同样改为 `(Relax_factor + sum(...)) / ...` 形式
- 添加 `global Relax_factor;`

**文件 3：** `Code_ssp245/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/E5_opt_energy_grids_offshorewind_1227_100GW_5.m`
- 第 122 行，当前公式：
  ```matlab
  lcoeunit(j1,8) = (lcoeunit(j1,6) + lcoeunit(j1,7)) / lcoeunit(j1,1) / degrat1yr(bb1(coun,1),1) / 1000;
  ```
- 改为：
  ```matlab
  lcoeunit(j1,8) = (Relax_factor + lcoeunit(j1,6) + lcoeunit(j1,7)) / lcoeunit(j1,1) / degrat1yr(bb1(coun,1),1) / 1000;
  ```
- 添加 `global Relax_factor;`

### 2. 修改保存路径（3 个文件）

将 E5/E6 中的保存路径从 `ANS_ssp245/` 改为 `ANS_ssp245/tmp/`（二分搜索过程中的临时目录）。排序输出部分（每个文件的后半段）也从 `ANS_ssp245/` 改为 `ANS_ssp245/tmp/`。

### 3. 创建二分搜索包装脚本（3 个新文件）

**文件 4：** `Code_ssp245/1_PV_and_wind_power_plant_optimization/PV_power_potential/auto_run_PV.m`

```matlab
% auto_run_PV.m — PV 场站选址 + 松弛系数二分搜索
global Relax_factor;
target_capa = 7982290;  % 7982.29 GW in MW

% 创建临时目录
ANS = '/data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/PV_power_potential/ANS_ssp245';
if ~exist(fullfile(ANS, 'tmp'), 'dir'), mkdir(fullfile(ANS, 'tmp')); end

% 步骤 1-5 只运行一次（不受 Relax_factor 影响）
run('E1_powerunit_PV_county2.m');
run('E2_powerunit_pv_all_county.m');
run('E3_transmission.m');
run('E4_num_plant.m');
run('E5_powercost.m');

% 二分搜索
min_thres = -1000;
max_thres = 1000;
capa_gap = 1e8;

while (capa_gap > 1000) && (max_thres - min_thres > 0.001)
    Relax_factor = (min_thres + max_thres) / 2;
    run('E6_opt_energy_grids_PV_3_country.m');
    load(fullfile(ANS, 'tmp', 'optpowerunit_PV_100GW_3_2_all2_5%_inilow.mat'));
    total_installed_capa = sum(optpowerunit_PV(:,30));
    if total_installed_capa > target_capa
        max_thres = Relax_factor;
    else
        min_thres = Relax_factor;
    end
    capa_gap = abs(total_installed_capa - target_capa);
    fprintf('Total: %.0f MW, GAP: %.0f, Relax: %.4f\n', total_installed_capa, capa_gap, Relax_factor);
end

% 收敛后，将 tmp/ 内容复制到 ANS_ssp245/
% （用 copyfile 或系统命令）
```

**文件 5：** `Code_ssp245/1_PV_and_wind_power_plant_optimization/Onshore_wind_power_potential/auto_run_ons.m`
- 结构同上，target_capa = 4047320 MW（4047.32 GW）
- 前置步骤为 E1-E5，搜索中运行 E6

**文件 6：** `Code_ssp245/1_PV_and_wind_power_plant_optimization/Offshore_wind_power_potential/auto_run_off.m`
- 结构同上，target_capa = 404050 MW（404.05 GW）
- 前置步骤为 E1-E4，搜索中运行 E5

### 4. 关于"tmp 机制"的细节

当前 E6/E5 的 save 路径直接写到 `ANS_ssp245/`。需要在二分搜索期间改为 `ANS_ssp245/tmp/`，收敛后把 tmp/ 中的文件移回 `ANS_ssp245/`。

两种实现方式：
- **方案 A（推荐）**：在 E6/E5 中将所有 save 路径改为 `ANS_ssp245/tmp/`，收敛后由 auto_run 脚本用 `copyfile` 把 tmp/ 内容复制到 `ANS_ssp245/`
- **方案 B**：在 E6/E5 中用变量控制保存目录，auto_run 设置变量

选方案 A：直接改 save 路径到 tmp/，在 auto_run 最后 `copyfile`。

### 5. E6 文件排序部分的处理

E6 文件分为两段：
- **前半段**（LCOE 计算循环）— 需要在每次二分搜索中运行
- **后半段**（排序 + save optpowerunit）— 也在每次搜索中运行（因为排序结果取决于 LCOE）

整个 E6 文件都在搜索循环中运行，不需要拆分。

## 执行顺序

```
1. 修改 E6 (PV) — 添加 global Relax_factor + 修改 LCOE 公式 + save 路径改 tmp/
2. 修改 E6 (Onshore) — 同上
3. 修改 E5 (Offshore) — 同上
4. 创建 auto_run_PV.m
5. 创建 auto_run_ons.m
6. 创建 auto_run_off.m
```

## MATLAB 运行方式

建议进入 `auto_run_*.m` 所在的目录后, 使用 `matlab -batch` 运行，避免交互式界面：
```bash
matlab -batch "eval(fileread('auto_run_PV.m'))"
matlab -batch "eval(fileread('auto_run_ons.m'))"
matlab -batch "eval(fileread('auto_run_off.m'))"
```

## 验证

1. 检查修改后的 LCOE 公式是否正确（Relax_factor=0 时应退化为原公式）
2. 运行 auto_run_PV.m，确认二分搜索收敛，总装机量 ≈ 7,982,290 MW
3. 运行 auto_run_ons.m，确认总装机量 ≈ 4,047,320 MW
4. 运行 auto_run_off.m，确认总装机量 ≈ 404,050 MW
3. 确认 `ANS_ssp245/` 中的最终输出文件完整（optpowerunit_PV、powerunit_IX_PV 等）
4. 确认 `tmp/` 中的临时文件不影响下游 MAC 代码读取
