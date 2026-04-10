]633;E;head -n 155 Readme.md;2e1eaa0b-4366-446c-af5b-84d960c69293]633;C# 说明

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