说明

本代码集将参考论文《Globally Interconnected Solar-wind System Addresses Future Electricity Demands》的分析代码`ref_code`进行编写，包括：

- 全球风能与太阳能潜力评估
- ...



## 文件夹结构


├── data/               存放数据文件夹
├── Readme.md           说明文件
├── ref_code/           参考论文分析代码
├── S00_Preparation/           
    ├── S00E01_Roughness.py         计算全球粗糙度数据的代码
└── S01_GlobalPotential                         全球风能与太阳能潜力评估相关代码
    ├── S01E01_Simulate_Solar_CF_GSEE.py           使用 GSEE 模拟太阳能容量因子的代码
    └── S01E02_Simulate_Wind_CF_windpowerlib.py     使用 windpowerlib 模拟风电容量因子的代码

## 配置

1. git clone 本代码库到本地：

```bash
git clone git@gitee.com:nancyyyyy/global-PV-wind.git -b new
```

### uv 环境配置
创建 uv 虚拟环境并激活：

```bash
cd global-PV-wind
uv venv --python 3.12
source .venv/bin/activate
```

安装 Python 依赖：

```bash
# 1. 安装构建工具和兼容的 NumPy 1.x
uv pip install setuptools wheel cython "numpy<2.0"

# 2. 安装剩余依赖
uv pip install -r requirements.txt  --no-build-isolation gsee
```

.venv/lib/python3.10/site-packages/gsee/trigon.py

```python
rise_time, set_time = rise_set_times.loc[item.date()]
改为
rise_time, set_time = rise_set_times.loc[pd.Timestamp(item.date())]
```

### conda 环境配置
创建 conda 虚拟环境并激活：
```bash
conda create -n global-pv-wind python=3.12 -y
conda activate global-pv-wind
```

安装 Python 依赖：

```bash
pip install -r requirements.txt
```

## 数据说明

data/
├── lsm.nc
├── srtm_30m_global.tif
├── roughness_z0_01deg.nc
├── land_cover/C3S-LC-L4-LCCS-Map-300m-P1Y-2022-v2.1.1.nc
├── ERA5_land/
    ├── global
       ├── ssrd
       ├── t2m
       ├── tp
       ├── u10
       └── v10


PS: 有些数据的经度是-180~180，ERA5Land是0~360，使用时需要统一到ERA5Land的0~360



### **ERA5_Land**：
ERA5-Land 是 ECMWF（欧洲中期天气预报中心）提供的高分辨率陆地再分析数据集，包含全球陆地表面气象变量的小时级数据，分辨率为0.1°×0.1°。本研究使用 ERA5-Land 的以下变量：
  - `ssrd`：地面短波辐射（Surface Solar Radiation Downward）
  - `t2m`：2米高度的气温（Temperature at 2 meters）
  - `tp`：总降水量（Total Precipitation）
  - `u10`：10米高度的东向风速（U component of wind at 10 meters）
  - `v10`：10米高度的北向风速（V component of wind at 10 meters）

文件路径格式为 `data/ERA5_land/global/{var}/ssrd_YYYY_MM.nc`, 其中 `{var}` 是变量名，`YYYY` 和 `MM` 分别是年份和月份.
每个.nc文件包含一个月的逐小时全球网格数据，分辨率为0.1°，覆盖范围为全球陆地（1801×3600网格点）。
  
注意：
1. ssrd: 日内逐小时累积量 (J/m²)，表示从从00 UTC开始的总能量。需要将24h累积量转为逐小时通量 (W/m²)
```python
    data_[1] = data_[1] / 3600
    data_[h] = (data_[h] - data_[h-1]) / 3600
```

2. tp: 日内逐小时累积量 (m)，表示从00 UTC开始的总降水量。需要将24h累积量转为逐小时累积量，并转换为毫米每小时（mm/h）
```python
    data_[1] = data_[1] * 1000 
    data_[h] = (data_[h] - data_[h-1]) * 1000 
```

### lsm.nc

ECMWF提供的陆地覆盖数据，包含全球网格的陆地/海洋掩码（Land-Sea Mask, LSM）。该数据集分辨率为0.1°×0.1°，与ERA5-Land数据集的空间分辨率一致。
LSM值是指在一个网格单元中，陆地所占的比例

### srtm_30m_global.tif
全球30米分辨率的数字高程模型（Digital Elevation Model, DEM），提供全球地形高程信息。


### land_cover/C3S-LC-L4-LCCS-Map-300m-P1Y-2022-v2.1.1.nc

该数据集提供了将地表划分为 22 个类别的全球地图，这些类别是使用联合国粮食及农业组织（UN FAO）土地覆盖分类系统（LCCS）定义的。
300m分辨率的全球土地覆盖数据，包含不同类型的土地覆盖分类信息

```python
import xarray as xr
file = "data/land_cover/C3S-LC-L4-LCCS-Map-300m-P1Y-2022-v2.1.1.nc"
ds_land_cover = xr.open_dataset(file)
da_land_cover = ds_land_cover['lccs_class'] # Frozen({'time': 1, 'lat': 64800, 'lon': 129600})
```

### roughness_z0_01deg.nc
全球粗糙度数据，分辨率为0.1°×0.1°，与ERA5-Land数据集的空间分辨率一致。该数据集提供了全球网格的粗糙度长度（Roughness Length, z0），用于风能资源评估中的风速调整。

## 代码说明


### 一、整体流程概览

本研究的方法论按以下`X`阶段流水线执行，各阶段依次依赖前序产出：

```
┌─────────────────────────┐
│ 阶段1: 全球资源潜力评估   │  S01_GlobalPotential/
│  光伏/风电容量因子模拟    │  → 全球发电潜力空间分布
│  年发电量计算            │
└────────────┬────────────┘
             │ 
             ▼
```

---


### 二、各部分详细说明

#### 2.0 数据准备（S00_Preparation/）

#### 文件：`S00E01_Roughness.py`

- **语言**：Python
- **功能**：将 C3S 300m 土地覆盖类别（LCCS）映射为地表粗糙度长度 `z0`，并聚合到 ERA5-Land 的 `0.1°` 网格。

**输入**：
- `data/land_cover/C3S-LC-L4-LCCS-Map-300m-P1Y-2022-v2.1.1.nc`（变量 `lccs_class`）
- `data/ERA5_land/global/ssrd/ssrd_2000_01.nc`（仅用于读取目标网格 `latitude/longitude`）

**核心处理**：
1. 使用内置 `LCCS_TO_Z0` 字典，将土地覆盖类别编码映射为粗糙度长度（单位 m）。
2. 对未匹配类别设置默认值 `z0=0.03 m`。
3. 采用对数空间聚合（几何平均）：先计算 `log(z0)` 后 `coarsen(...).mean()`，再 `exp(...)` 还原。
4. 以 `nearest` 插值对齐到 ERA5-Land 精确经纬度。

**输出**：
- `data/roughness_z0_01deg.nc`，变量名 `z0`，分辨率 `0.1°`（与 ERA5-Land 一致）。

**运行方式**：
```bash
python S00_Preparation/S00E01_Roughness.py
```

---

#### 2.1 全球资源潜力评估（GlobalPotential/）

##### 整体流程

```
ERA5气象数据 (小时级, 2000-2022)
         │
    ┌────┴────┐
    ▼         ▼
 光伏CF模拟   风电CF模拟          (Python)
 (GSEE模型)  (windpowerlib)
    │         │
    └────┬────┘
         ▼
  年发电潜力计算                    (Python)

         │
         ▼
  Wind_Solar_AnnualPotential_025.tif (TWh/年)
```


---

#### 文件 1：`S01E01_Simulate_Solar_CF_GSEE.py`

- **语言**：Python
- **功能**：基于 GSEE（Global Solar Energy Estimator）模型模拟全球逐时光伏容量因子（Capacity Factor, CF）

**输入**：
- `data/ERA5_land/global/ssrd/ssrd_YYYY_MM.nc`
- `data/ERA5_land/global/t2m/t2m_YYYY_MM.nc`

**核心参数与设定**：
- 组件类型：c-Si（按 GSEE 参数化效率模型）
- 倾角：`tilt = |latitude|`（每条纬线自适应）
- 方位角：北半球 `180°`（朝南），南半球 `0°`（朝北）
- 系统损耗：`SYSTEM_LOSS = 0.10`
- 并行方式：按纬度带并行（`joblib.Parallel`）

**处理流程**：
1. 读取 `ssrd` 与 `t2m`；将 `t2m` 从 K 转为 ℃。
2. 将 `ssrd` 从“日内累积量（J/m²）”转换为“逐小时通量（W/m²）”，并进一步转为 `kW/m²`。
3. 基于大气层外辐照度计算晴空指数 `kt`，用 Erbs 模型分解得到漫射分数。
4. 调用 GSEE 太阳几何计算每个纬度带的太阳角，计算组件平面直射/漫射辐照。
5. 应用 c-Si 温度-辐照效率修正，得到逐小时 `CF`，并裁剪到 `[0, 1]`。
6. 输出月尺度全球逐小时 `CF` 的 NetCDF。

**输出**：
- `output/pv_cf_YYYY_MM.nc`
- 变量名：`pv_cf`
- 维度：`(valid_time, latitude, longitude)`

**运行方式**：
```bash
python S01_GlobalPotential/S01E01_Simulate_Solar_CF_GSEE.py --data_dir data --year 2000 --month 1 --output_dir output --n_jobs -1
```

**说明**：当前脚本中保留了“仅取前 50 个时间步”的调试代码块；正式全量运行前请先在脚本中注释或移除该测试片段。


---
#### 文件 2：`S01E02_Simulate_Wind_CF_windpowerlib.py`

- **语言**：Python
- **功能**：基于 windpowerlib 库模拟全球逐时风电容量因子


**输入**：
- ERA5_Land多年小时级气象数据（.nc文件）(0.1°, 1801×3600)
- 粗糙度

---


#### 文件 2：`S01E03_Calculate_Wind_Solar_Suitability.py`

适宜性评估

```
## 总体流程

适宜性评估在500米分辨率下逐像元进行筛选，所有适宜像元的面积在每个0.25°×0.25°格网内汇总，得到该格网的总体适宜性因子（Supplementary Fig. S1）。随后将适宜性因子与模拟的容量因子（CF）相乘，确定全球发电潜力的空间分布。

---

## 一、可开发性（Exploitability）

**定义：** 指土地利用类型和地形坡度对安装光伏系统和风力涡轮机的限制条件。

### 1. 土地覆被类型（Land cover）

**数据来源：** 欧洲空间局气候变化倡议（ESA CCI）土地覆被产品，空间分辨率约500米。

**指标与阈值（Table S3 中的"Suitability factor of land cover"列）：**

对光伏（Solar PV）而言：
- 灌木地（Closed/Open Shrubland）、木本稀树草原（Woody savanna）、稀树草原（Savanna）、草地（Grassland）、雪地/冰川（Snow, ice）、沙漠（Deserts）：适宜性系数 **15%**（意味着15%的面积可用于安装光伏板）
- 森林（Forests）、湿地（Wetland）、农田（Croplands）、城市（Urban）、植被镶嵌（Vegetation mosaics）、水体（Water bodies）：适宜性系数 **0%**（完全排除）

对陆上风电（Onshore wind）而言：
- 所有灌木地、稀树草原类、草地、农田、植被镶嵌、沙漠：适宜性系数 **100%**
- 森林、湿地、城市、雪地、水体：适宜性系数 **0%**

对海上风电（Offshore wind）而言：
- 水体：适宜性系数 **100%**
- 所有陆地类型：适宜性系数 **0%**

### 2. 地形坡度（Slope）

**数据来源：** SRTM（航天飞机雷达地形测量任务）全球增强坡度数据库，分辨率约30米。

**指标与阈值：**
- 光伏：坡度 **< 5%**（地势较平坦，便于安装光伏支架且不影响太阳能收集效率）
- 陆上风电：坡度 **< 20%**（风机安装的施工可行性上限，过陡影响运输和基础建设）
- 海上风电：**不适用**（海面无坡度约束）

---

## 二、可达性（Accessibility）

**定义：** 考虑物理部署中的运输障碍，以及发电运行中由太阳辐照、气温和风速等气象条件决定的运行约束。

### 1. 距道路距离（Distance to roads）

**数据来源：** 全球道路清单项目（GRIP）数据库，涵盖高速公路、主干道、次干道、三级道路和地方道路，分辨率5'×5'。

**指标与阈值：**
- 光伏：距道路 **< 5 km**
- 陆上风电：距道路 **< 5 km**
- 海上风电：**不适用**（海上运输路径与道路无关）

这一约束的物理含义是：光伏板和风机的运输、安装、运维都依赖公路，距离过远意味着基础设施建设成本急剧上升，实际可行性极低。

### 2. 太阳辐照（Solar radiation）

**数据来源：** ERA5再分析数据集，分辨率0.25°，取2000–2022年均值。

**指标与阈值：**
- 光伏：日均有效日照时长 **> 4.2 小时/天**（即年均太阳辐照达到足够水平，低于此值光伏发电的经济效益极差）
- 陆上风电/海上风电：**不适用**

### 3. 地面气温（Surface air temperature）

**数据来源：** ERA5再分析数据集。

**指标与阈值：**
- 光伏：年均地面气温 **> 0°C**（极寒地区积雪覆盖频繁、冻融循环严重，会大幅降低光伏板效率并增加维护难度）
- 陆上/海上风电：**不适用**

### 4. 平均风速（Average wind speed）

**数据来源：** ERA5再分析数据集，100米高度风速，取2000–2022年均值。

**指标与阈值：**
- 海上风电：100米高度年均风速 **> 3 m/s**（低于此值风机无法有效发电）
- 光伏/陆上风电：**不适用**（陆上风电不单独设置风速下限，依赖容量因子来筛选发电效率）

### 5. 海拔（Altitude above sea level）

**数据来源：** SRTM地形数据。

**指标与阈值：**
- 陆上风电：海拔 **< 3,000 米**（超高海拔地区空气密度过低，风机出力显著下降；同时施工建设困难、电网接入代价极高）
- 光伏/海上风电：**不适用**

### 6. 近海水深（Water depth in the ocean）

**数据来源：** SRTM全球增强坡度数据库（含水深信息）。

**指标与阈值：**
- 海上风电：水深 **≤ 60 米**（固定式海上风机目前的技术经济可行水深上限；浮式风机技术尚未进入该研究考量范围）
- 光伏/陆上风电：**不适用**

---

## 三、可互联性（Interconnectability）

**定义：** 要求任何拟建电站必须距现有输电线路不超过10公里。近海风电的开发仅限于专属经济区（EEZ）范围内。

### 1. 距现有输电线路距离（Distance to existing electric transmission lines）

**数据来源：** Arderne et al.（2020）发布的全球矢量化输电线路数据集。

**指标与阈值：**
- 光伏、陆上风电、海上风电：距现有输电线路 **< 10 km**（三类均适用）

这是该论文最具创新性的筛选维度。其物理含义是：距输电线路超过10公里的场址，虽然可能拥有优质的风光资源，但若无新建专用送出线路，电力根本无法上网。该约束将理论技术潜力收窄为真正意义上的**可并网潜力**，避免了大量"看上去很美但实际无法接入电网"的资源被高估。

### 2. 领海与专属经济区范围（Territorial sea / EEZ mask）

**数据来源：** 弗兰德斯海洋研究所（VLIZ）海洋边界地理数据库（CC BY 4.0 license）。

**指标与阈值：**
- 海上风电：仅限于**专属经济区（EEZ）内**（超出EEZ范围属国际公海，无主权管辖，实际开发面临极大法律和政治障碍）

---
```
**三类指标体系的逻辑层次总结**

| 维度 | 回答的问题 | 核心约束 | 适用对象差异 |
|------|-----------|---------|------------|
| 可开发性 | 物理上能不能建？ | 土地类型 + 坡度 | 陆上风电限制最少；PV排除农田和城市 |
| 可达性 | 建得到、发得出吗？ | 道路距离 + 气候资源质量 + 地形约束 | 各类型约束侧重不同，互补配合 |
| 可互联性 | 发出来的电能上网吗？ | 距输电线 ≤ 10km + EEZ范围 | 三类完全统一，是最严格的"一票否决"约束 |

三类指标按**由宽到窄**逐步缩减可用范围：可开发性排除生态敏感和地形不适宜区，可达性进一步排除运输不可达和资源不足的区域，可互联性最后筛除距电网过远的孤立资源，三者交集才是论文定义的"可互联的风光潜力"。


**输入**：