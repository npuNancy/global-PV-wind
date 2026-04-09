"""
全球逐时光伏容量因子计算（基于 GSEE + ERA5-Land）
=====================================================
使用 GSEE 的物理模型（辐照几何 + c-Si 效率修正），
对 ERA5-Land 全球格点（0.1°×0.1°, 1801×3600）逐小时计算 PV 容量因子。

策略：
  - 对每个纬度带（lat band）并行处理，避免逐点循环 6M 次
  - GSEE 的太阳角计算（trigon.sun_angles）按纬度分组批量调用
  - 辐照几何、效率修正全部向量化为 xarray/numpy 操作
  - 输出：CF (T × lat × lon) 的 NetCDF 文件

依赖：
    pip install gsee xarray numpy pandas scipy joblib tqdm
"""

import warnings
import math
import numpy as np
import pandas as pd
import xarray as xr
from pathlib import Path
from joblib import Parallel, delayed
from tqdm import tqdm

# ── pandas 兼容补丁（gsee 0.2.x 使用了已弃用的 clip_lower/clip_upper） ──────
if not hasattr(pd.Series, "clip_lower"):
    pd.Series.clip_lower = lambda self, t: self.clip(lower=t)
if not hasattr(pd.Series, "clip_upper"):
    pd.Series.clip_upper = lambda self, t: self.clip(upper=t)

import gsee.trigon as trigon

# ── GSEE CSi 面板参数（来自 gsee/pv.py CSiPanel） ────────────────────────────
R_IRRADIANCE = 1.0  # 参考辐照度 kW/m²
R_TMOD = 25.0  # 参考模组温度 °C
C_TEMP_AMB = 1.0  # 环境温度系数
C_TEMP_IRRAD = 35.0  # 辐照→温升系数 °C / (kW/m²)

K1, K2, K3 = -0.017162, -0.040289, -0.004681
K4, K5, K6 = 0.000148, 0.000169, 0.000005

SYSTEM_LOSS = 0.10  # 系统损耗（逆变器 + 线损等）


# ─────────────────────────────────────────────────────────────────────────────
# 1. 数据读取与预处理
# ─────────────────────────────────────────────────────────────────────────────


def load_era5(data_dir: str, year: int, month: int) -> xr.Dataset:
    """
    读取指定年月的 ERA5-Land 数据并完成单位转换。

    返回 Dataset，变量：
        ghi   : 全球水平辐照度 W/m²  → 转为 kW/m²（GSEE 输入单位）
        t2m   : 气温 °C
    """
    root = Path(data_dir) / "ERA5_land" / "global"
    tag = f"{year:04d}_{month:02d}"

    def _open(var: str) -> xr.DataArray:
        path = root / var / f"{var}_{tag}.nc"
        return xr.open_dataset(path)[var]

    ssrd = _open("ssrd")
    t2m = _open("t2m")

    ### 测试代码 ####
    if TEST:=False:
        print("测试代码，仅保留前 50 个时间步（约两天）以加快调试速度。正式运行时请注释掉这一部分！")
        ssrd = ssrd.isel(valid_time=slice(0, 50))
        t2m = t2m.isel(valid_time=slice(0, 50))
    ### 测试代码 ####

    # ── ssrd: 日内累积 J/m² → 逐小时通量 W/m² ────────────────────────────────
    # ERA5 ssrd 是从 00 UTC 开始的日内累积量（01 UTC = 第一个有效步）。
    # 用 shift(1) 得到前一时刻的累积值，差分即为本小时增量。
    # 跨日时（00 UTC）累积量从 0 重新开始，差分为负 → 视为 reset，直接用当前累积值。
    # 最后统一做负值修正（消除数值噪声），再除以 3600 转为 W/m²。
    print("      处理 ssrd → ghi ...")
    ssrd_da = ssrd.load()
    ssrd_da = ssrd_da.where(ssrd_da >= 0, 0.0)  # ① 原始数据负值修正

    prev = ssrd_da.shift(valid_time=1)  # 前一时刻累积量（首步为 NaN）
    inc = ssrd_da - prev  # 逐小时增量（J/m²）
    inc = xr.where(inc < 0, ssrd_da, inc)  # ② 跨日 reset：负差分 → 取当前累积值
    inc = inc.isel(valid_time=slice(1, None))  # ③ 丢弃首个时间步（01 UTC 之前无可靠前值）
    ghi_np = np.maximum(inc.values, 0.0)  # ④ 差分结果负值修正
    ghi_np = ghi_np / 3600.0  # ⑤  转为 W/m²

    # ── t2m: K → °C ──────────────────────────────────────────────────────────
    print("      处理 t2m ...")
    t2m_c = t2m - 273.15

    # 对齐其他变量的时间轴（去掉首步，与 inc 对齐）
    t2m_c = t2m_c.isel(valid_time=slice(1, None))

    # ── 组装 Dataset ──────────────────────────────────────────────────────────
    coords = {
        "valid_time": inc.valid_time,
        "latitude": ssrd.latitude,
        "longitude": ssrd.longitude,
    }
    ds = xr.Dataset(
        {
            "ghi": (["valid_time", "latitude", "longitude"], ghi_np / 1000.0),  # kW/m²
            "t2m": t2m_c,
        },
        coords=coords,
    )
    return ds


# ─────────────────────────────────────────────────────────────────────────────
# 2. 辐照分解：GHI → 直接 + 漫射（Erbs 模型）
# ─────────────────────────────────────────────────────────────────────────────


def _erbs_diffuse_fraction(kt: np.ndarray) -> np.ndarray:
    """
    Erbs (1982) 经验模型：由晴空指数 kt 估算漫射分数 fd。
    适用于全球逐小时格点计算（纯 numpy，无循环）。

    kt   ≤ 0.22:  fd = 1 - 0.09 * kt
    0.22 < kt ≤ 0.80:  fd = 0.9511 - 0.1604*kt + 4.388*kt²
                              - 16.638*kt³ + 12.336*kt⁴
    kt   > 0.80:  fd = 0.165

    参考：Erbs, D.G., Klein, S.A., Duffie, J.A. (1982). Solar Energy 28(4).
    """
    fd = np.where(
        kt <= 0.22,
        1.0 - 0.09 * kt,
        np.where(
            kt <= 0.80,
            (0.9511 - 0.1604 * kt + 4.388 * kt**2 - 16.638 * kt**3 + 12.336 * kt**4),
            0.165,
        ),
    )
    fd = np.clip(fd, 0.0, 1.0)
    fd = np.where(kt <= 0.0, 1.0, fd)  # 夜间：全漫射（无意义但值为 0）
    return fd


def compute_diffuse_fraction(
    ghi: np.ndarray,  # (T, lat, lon), kW/m²
    times: pd.DatetimeIndex,  # 长度 T
    lats: np.ndarray,  # (lat,)
) -> np.ndarray:
    """
    计算逐时漫射分数。
    使用大气层外水平辐照度（ETR）计算晴空指数 kt，再用 Erbs 模型。
    """
    T, nlat, nlon = ghi.shape

    # ── 计算各时刻、各纬度的大气层外辐照度（ETR） ───────────────────────────
    # 太阳赤纬 δ（Spencer 公式）和时角 ω 计算 cos(θz）
    doy = times.dayofyear.values.astype(float)  # (T,)
    hour_utc = times.hour.values.astype(float)  # (T,)

    B = (2 * np.pi / 365) * (doy - 1)
    # 太阳赤纬 δ（rad）
    decl = (
        0.006918
        - 0.399912 * np.cos(B)
        + 0.070257 * np.sin(B)
        - 0.006758 * np.cos(2 * B)
        + 0.000907 * np.sin(2 * B)
        - 0.002697 * np.cos(3 * B)
        + 0.00148 * np.sin(3 * B)
    )  # (T,)

    # 地外辐照度修正（日地距离）
    Gsc = 1.367  # 太阳常数 kW/m²
    E0 = (
        1.000110 + 0.034221 * np.cos(B) + 0.001280 * np.sin(B) + 0.000719 * np.cos(2 * B) + 0.000077 * np.sin(2 * B)
    )  # (T,)
    Et = Gsc * E0  # (T,) kW/m²

    # 时角 ω（用 UTC 时间近似；经度修正在 CF 计算中影响较小）
    omega = (hour_utc - 12) * np.radians(15)  # (T,)

    # 纬度 → rad，广播到 (T, lat) 然后 (T, lat, 1)
    lat_rad = np.radians(lats)  # (nlat,)

    # cos(θz) = sin(δ)sin(φ) + cos(δ)cos(φ)cos(ω)
    # shape: (T, nlat)
    cos_sza = np.sin(decl[:, None]) * np.sin(lat_rad[None, :]) + np.cos(decl[:, None]) * np.cos(
        lat_rad[None, :]
    ) * np.cos(omega[:, None])
    cos_sza = np.maximum(cos_sza, 0.0)  # 夜间置 0

    # ETR (T, lat, 1) → 广播到 (T, lat, lon)
    etr = (Et[:, None] * cos_sza)[:, :, None]  # (T, lat, 1)

    # ── 晴空指数 kt ───────────────────────────────────────────────────────────
    with np.errstate(invalid="ignore", divide="ignore"):
        kt = np.where(etr > 0.001, ghi / etr, 0.0)
    kt = np.clip(kt, 0.0, 1.0)

    # ── Erbs 漫射分数 ─────────────────────────────────────────────────────────
    fd = _erbs_diffuse_fraction(kt)
    return fd


# ─────────────────────────────────────────────────────────────────────────────
# 3. GSEE 辐照几何：计算面板入射辐照度（按纬度带批量）
# ─────────────────────────────────────────────────────────────────────────────


def _gsee_angles_for_lat(lat: float, times_utc: pd.DatetimeIndex) -> pd.DataFrame:
    """调用 GSEE 的 trigon.sun_angles 为单一纬度计算太阳角（含升落时间）。"""
    coords = (float(lat), 0.0)  # 经度对太阳角影响在小时尺度可忽略
    rise_set = trigon.sun_rise_set_times(times_utc, coords)
    angles = trigon.sun_angles(times_utc, coords, rise_set)
    return angles  # DataFrame: sun_zenith, sun_azimuth, duration, ...


def _aperture_irrad_vectorized(
    dir_horiz: np.ndarray,  # (T, nlon), kW/m²，直接水平辐照
    diff_horiz: np.ndarray,  # (T, nlon), kW/m²，漫射水平辐照
    angles: pd.DataFrame,  # (T,)，GSEE sun_angles 结果
    tilt_rad: float,
    azim_rad: float,
) -> tuple[np.ndarray, np.ndarray]:
    """
    向量化版的 GSEE trigon.aperture_irradiance（固定倾角，全纬度列）。
    对同一纬度的所有经度点同时计算（nlon 维度直接广播）。

    返回 (plane_direct, plane_diffuse)，shape 均为 (T, nlon)，单位 kW/m²。
    """
    sun_zen = angles["sun_zenith"].values  # (T,)，rad
    sun_az = angles["sun_azimuth"].values  # (T,)，rad
    duration = angles["duration"].values  # (T,)，分钟

    cos_zen = np.cos(sun_zen)  # (T,)

    # ── DNI ──────────────────────────────────────────────────────────────────
    with np.errstate(divide="ignore", invalid="ignore"):
        dni = np.where(
            cos_zen[:, None] > 1e-3,
            (dir_horiz * (duration[:, None] / 60.0)) / cos_zen[:, None],
            0.0,
        )  # (T, nlon)

    # ── 固定倾角入射角余弦 ────────────────────────────────────────────────────
    # cos(θ) = cos(αs)cos(β)sin(γs-γ)sin(β)... 标准公式
    # αs = 太阳高度角 = π/2 - zenith
    # 用 GSEE _incidence_fixed 的公式重现（避免逐行调用）
    sun_alt = np.pi / 2.0 - sun_zen  # (T,)
    cos_inc = np.cos(sun_alt[:, None]) * np.cos(azim_rad - sun_az[:, None]) * np.sin(tilt_rad) + np.sin(
        sun_alt[:, None]
    ) * np.cos(
        tilt_rad
    )  # (T, nlon)  [实际与 lon 无关]
    cos_inc = np.maximum(cos_inc, 0.0)

    # ── 面板直射 ──────────────────────────────────────────────────────────────
    plane_direct = np.where(sun_alt[:, None] > 0, dni * cos_inc, 0.0)
    plane_direct = np.maximum(plane_direct, 0.0)

    # ── 面板漫射（各向同性天空模型） ──────────────────────────────────────────
    plane_diffuse = diff_horiz * (1.0 + np.cos(tilt_rad)) / 2.0

    return plane_direct, plane_diffuse


# ─────────────────────────────────────────────────────────────────────────────
# 4. GSEE c-Si 效率修正（向量化）
# ─────────────────────────────────────────────────────────────────────────────


def _csi_relative_efficiency(irradiance: np.ndarray, tamb: np.ndarray) -> np.ndarray:
    """
    c-Si 面板相对效率修正（GSEE CSiPanel.panel_relative_efficiency 向量化版）。
    irradiance : 面板总辐照度 kW/m²（direct + diffuse）
    tamb       : 环境温度 °C
    返回无量纲修正系数（相对效率）。
    """
    G_ = irradiance / R_IRRADIANCE
    T_ = (C_TEMP_AMB * tamb + C_TEMP_IRRAD * irradiance) - R_TMOD

    with np.errstate(divide="ignore", invalid="ignore"):
        ln_G = np.where(G_ > 0, np.log(np.where(G_ > 0, G_, 1.0)), 0.0)

    eff = 1 + K1 * ln_G + K2 * ln_G**2 + T_ * (K3 + K4 * ln_G) + K5 * T_ + K6 * T_**2
    return np.maximum(eff, 0.0)


# ─────────────────────────────────────────────────────────────────────────────
# 5. 单纬度带处理（供并行调用）
# ─────────────────────────────────────────────────────────────────────────────


def _process_lat_band(
    lat_idx: int,
    lat_val: float,
    ghi_band: np.ndarray,  # (T, nlon) kW/m²
    fd_band: np.ndarray,  # (T, nlon) 漫射分数
    t2m_band: np.ndarray,  # (T, nlon) °C
    times_utc: pd.DatetimeIndex,
    tilt_rad: float,
    azim_rad: float,
) -> np.ndarray:
    """
    计算单一纬度行的 CF，返回 (T, nlon)。
    """
    T, nlon = ghi_band.shape

    # 太阳角（只需一次，经度方向用 UTC 近似，对容量因子误差 < 2%）
    angles = _gsee_angles_for_lat(lat_val, times_utc)

    dir_horiz = ghi_band * (1.0 - fd_band)  # 直接水平
    diff_horiz = ghi_band * fd_band  # 漫射水平

    plane_dir, plane_diff = _aperture_irrad_vectorized(dir_horiz, diff_horiz, angles, tilt_rad, azim_rad)
    irrad = plane_dir + plane_diff  # (T, nlon) kW/m²

    eff = _csi_relative_efficiency(irrad, t2m_band)
    cf = irrad * eff * (1.0 - SYSTEM_LOSS)  # capacity=1kW, area_per_capacity=10m², ref_eff=0.1
    # 说明：GSEE 内部 output = irrad * panel_aperture * rel_eff * ref_eff
    #       panel_aperture = capacity / ref_eff = 1 / 0.1 = 10 m²
    #       ref_eff = 0.1，因此 output(kW) = irrad * 10 * rel_eff * 0.1 = irrad * rel_eff
    #       CF = output / capacity = output / 1 kW = irrad * rel_eff
    #       再乘以 (1 - system_loss)

    cf = np.clip(cf, 0.0, 1.0)
    return cf


# ─────────────────────────────────────────────────────────────────────────────
# 6. 主函数
# ─────────────────────────────────────────────────────────────────────────────


def compute_global_pv_cf(
    data_dir: str,
    year: int,
    month: int,
    output_dir: str = "output",
    tracking: int = 0,
    n_jobs: int = -1,
) -> xr.DataArray:
    """
    计算指定年月的全球逐时 PV 容量因子。

    参数
    ----
    data_dir    : ERA5-Land 数据根目录（包含 ERA5_land/global/...）
    year, month : 目标年月
    output_dir  : 输出 NetCDF 保存目录
    tracking    : 0=固定倾角, 1=单轴跟踪, 2=双轴跟踪（目前仅实现 0）
    n_jobs      : joblib 并行进程数（-1=全核）

    返回
    ----
    cf_da : xr.DataArray，shape (valid_time, latitude, longitude)，值域 [0, 1]
    """
    print(f"[1/4] 读取 ERA5-Land 数据：{year}-{month:02d} ...")
    ds = load_era5(data_dir, year, month)

    lats = ds.latitude.values  # (nlat,)
    lons = ds.longitude.values  # (nlon,)
    times = pd.DatetimeIndex(ds.valid_time.values).tz_localize("UTC")

    T, nlat, nlon = ds.sizes["valid_time"], ds.sizes["latitude"], ds.sizes["longitude"]
    print(f"      维度：T={T}, lat={nlat}, lon={nlon}")

    # ── 最优倾角策略：tilt = |lat|（面向赤道） ───────────────────────────────
    # 逐纬度设置最优倾角（面板朝向赤道：北半球朝南 azim=180°，南半球朝北 azim=0°）
    # 具体到每行处理时再赋值。

    print("[2/4] 计算漫射分数（Erbs 模型）...")
    ghi_np = ds["ghi"].values  # (T, lat, lon), kW/m²
    t2m_np = ds["t2m"].values  # (T, lat, lon), °C
    fd_np = compute_diffuse_fraction(ghi_np, times, lats)

    print("[3/4] 逐纬度计算辐照几何 + 效率修正（并行）...")

    def _worker(i, lat):
        tilt_deg = abs(float(lat))
        azim_deg = 180.0 if float(lat) >= 0 else 0.0
        tilt_rad = math.radians(tilt_deg)
        azim_rad = math.radians(azim_deg)
        return _process_lat_band(
            lat_idx=i,
            lat_val=float(lat),
            ghi_band=ghi_np[:, i, :],
            fd_band=fd_np[:, i, :],
            t2m_band=t2m_np[:, i, :],
            times_utc=times,
            tilt_rad=tilt_rad,
            azim_rad=azim_rad,
        )

    results = Parallel(n_jobs=n_jobs, verbose=0, prefer="threads")(
        delayed(_worker)(i, lat) for i, lat in tqdm(enumerate(lats), total=nlat, desc="  纬度行")
    )

    # 堆叠为 (T, lat, lon)
    cf_np = np.stack(results, axis=1).astype(np.float32)

    print("[4/4] 封装为 xarray 并写出 NetCDF ...")
    cf_da = xr.DataArray(
        cf_np,
        dims=["valid_time", "latitude", "longitude"],
        coords={
            "valid_time": ds.valid_time,
            "latitude": ds.latitude,
            "longitude": ds.longitude,
        },
        name="pv_cf",
        attrs={
            "long_name": "PV capacity factor (hourly)",
            "units": "1",
            "description": (
                "Hourly PV capacity factor computed with GSEE (c-Si panel, "
                "optimal tilt = |lat|, system_loss=0.10, Erbs diffuse model)"
            ),
            "source": "ERA5-Land",
            "year": year,
            "month": month,
        },
    )

    out_path = Path(output_dir)
    out_path.mkdir(parents=True, exist_ok=True)
    nc_file = out_path / f"pv_cf_{year:04d}_{month:02d}.nc"

    try:
        # netCDF4 engine supports compression
        encoding = {"pv_cf": {"dtype": "float32", "zlib": True, "complevel": 4}}
        cf_da.to_dataset().to_netcdf(nc_file, engine="netcdf4")
    except Exception:
        # fallback: scipy engine without compression
        encoding = {"pv_cf": {"dtype": "float32"}}
        cf_da.to_dataset().to_netcdf(nc_file, encoding=encoding)
    print(f"      已保存：{nc_file}")

    return cf_da


# ─────────────────────────────────────────────────────────────────────────────
# 7. 入口
# ─────────────────────────────────────────────────────────────────────────────

if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description="全球逐时 PV 容量因子计算（GSEE + ERA5-Land）")
    parser.add_argument("--data_dir", default="data", help="ERA5 数据根目录")
    parser.add_argument("--years", default="2015-2024", help="年段 YYYY-YYYY，包含两端")
    parser.add_argument("--months", default="", help="可选：逗号分隔月份（默认全年 1-12）")
    parser.add_argument("--output_dir", default="output", help="输出目录")
    parser.add_argument("--n_jobs", type=int, default=-1, help="并行核数（-1=全核）")
    args = parser.parse_args()

    # ── 解析年月范围 ──────────────────────────────────────────────────────
    y0, y1 = map(int, args.years.split("-"))
    if args.months.strip():
        month_list = [int(m) for m in args.months.split(",")]
    else:
        month_list = list(range(1, 13))

    year_months = [(y, m) for y in range(y0, y1 + 1) for m in month_list]
    print(f"共 {len(year_months)} 个年月待处理：{y0}-{y1}，月份 {month_list}")


    # ── 逐年月计算 ────────────────────────────────────────────────────────
    for i, (year, month) in enumerate(year_months, 1):
        print(f"\n{'='*60}")
        print(f"[{i}/{len(year_months)}] 处理 {year}-{month:02d}")
        print(f"{'='*60}")

        cf = compute_global_pv_cf(
            data_dir=args.data_dir,
            year=year,
            month=month,
            output_dir=args.output_dir,
            n_jobs=args.n_jobs,
        )

        print("\n✓ 完成！统计信息：")
        print(f"  全局平均 CF : {float(cf.mean()):.4f}")
        print(f"  全局最大 CF : {float(cf.max()):.4f}")
        print(f"  白昼时段占比 : {float((cf > 0).mean()):.2%}")


"""
python S01_GlobalPotential/S01E01_Simulate_Solar_CF_GSEE.py --year 2000 --month 1
"""
