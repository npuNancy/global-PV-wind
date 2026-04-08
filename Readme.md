# 说明

本代码集将参考论文《Globally Interconnected Solar-wind System Addresses Future Electricity Demands》的分析代码`ref_code`进行编写，包括：

- 全球风能与太阳能潜力评估
- ...



## 文件夹结构

`ref_code`: 

├── data/               存放数据文件夹
├── Readme.md           说明文件
├── ref_code/           参考论文分析代码
└── S01_GlobalPotential             全球风能与太阳能潜力评估相关代码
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

**输入**：ERA5_Land多年小时级气象数据（.nc文件）(0.1°, )，包含：

**核心参数**：倾角 `tilt = 0.35396×lat + 16.84775`（纬度自适应），方位角 `azim = 180`，固定支架 `tracking = 0`，额定容量 `capacity = 1000`。

**处理流程**：


**输出**：按时刻存储的HDF5文件 `PV_GSEE_Tilt_YYYYMMDDHH.h5`，包含变量 `PV`（720×1440，即0.25°分辨率全球网格的CF值）。

**依赖库**：numpy, pandas, xarray, h5py, gsee, multiprocessing, joblib, scipy

---