"""
全球逐时光伏容量因子计算（基于 GSEE + ERA5-Land）
=====================================================
使用 GSEE 的物理模型（辐照几何 + c-Si 效率修正），
对 ERA5-Land 全球格点（0.1°×0.1°, 1801×3600）逐小时计算 PV 容量因子。

策略：
  - 按时间分块（time_chunk 小时）端到端流式处理，避免一次性载入全月数据
  - 每块独立完成：ssrd 差分 → GHI → 漫射分数 → 辐照几何 → 效率修正 → CF
  - 结果逐块追加写入 NetCDF（使用 netCDF4 的变量切片写入）
  - 并行维度保持在纬度方向，块内内存峰值约 2–3× chunk_size × 1801 × 3600 × 4 B

依赖：
    pip install gsee xarray numpy pandas scipy joblib tqdm netCDF4
"""

import gc
import logging
import math
import warnings
from pathlib import Path

import numpy as np
import pandas as pd
import xarray as xr
from joblib import Parallel, delayed
from tqdm import tqdm

# ── 日志配置 ──────────────────────────────────────────────────────────────────
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
)
logger = logging.getLogger(__name__)

# ── pandas 兼容补丁（gsee 0.2.x 使用了已弃用的 clip_lower/clip_upper） ──────
if not hasattr(pd.Series, "clip_lower"):
    pd.Series.clip_lower = lambda self, t: self.clip(lower=t)
if not hasattr(pd.Series, "clip_upper"):
    pd.Series.clip_upper = lambda self, t: self.clip(upper=t)

import gsee.trigon as trigon

# ── GSEE CSi 面板参数（来自 gsee/pv.py CSiPanel） ────────────────────────────
R_IRRADIANCE = 1.0   # 参考辐照度 kW/m²
R_TMOD       = 25.0  # 参考模组温度 °C
C_TEMP_AMB   = 1.0   # 环境温度系数
C_TEMP_IRRAD = 35.0  # 辐照→温升系数 °C / (kW/m²)

K1, K2, K3 = -0.017162, -0.040289, -0.004681
K4, K5, K6 =  0.000148,  0.000169,  0.000005

SYSTEM_LOSS = 0.10   # 系统损耗（逆变器 + 线损等）


# ─────────────────────────────────────────────────────────────────────────────
# 1. 辐照分解：GHI → 直接 + 漫射（Erbs 模型）
# ─────────────────────────────────────────────────────────────────────────────

def _erbs_diffuse_fraction(kt: np.ndarray) -> np.ndarray:
    """
    Erbs (1982) 经验模型：由晴空指数 kt 估算漫射分数 fd。
    适用于全球逐小时格点计算（纯 numpy，无循环）。
    """
    fd = np.where(
        kt <= 0.22,
        1.0 - 0.09 * kt,
        np.where(
            kt <= 0.80,
            (0.9511 - 0.1604 * kt + 4.388 * kt**2
             - 16.638 * kt**3 + 12.336 * kt**4),
            0.165,
        ),
    )
    fd = np.clip(fd, 0.0, 1.0)
    fd = np.where(kt <= 0.0, 1.0, fd)  # 夜间：全漫射（无意义但值为 0）
    return fd


def compute_diffuse_fraction(
    ghi: np.ndarray,       # (T, lat, lon), kW/m²
    times: pd.DatetimeIndex,
    lats: np.ndarray,      # (lat,)
) -> np.ndarray:
    """计算逐时漫射分数，使用大气层外辐照度（ETR）+ Erbs 模型。"""
    T, nlat, nlon = ghi.shape

    doy      = times.dayofyear.values.astype(float)
    hour_utc = times.hour.values.astype(float)

    B    = (2 * np.pi / 365) * (doy - 1)
    decl = (
        0.006918
        - 0.399912 * np.cos(B) + 0.070257 * np.sin(B)
        - 0.006758 * np.cos(2 * B) + 0.000907 * np.sin(2 * B)
        - 0.002697 * np.cos(3 * B) + 0.001480 * np.sin(3 * B)
    )

    Gsc = 1.367  # 太阳常数 kW/m²
    E0  = (
        1.000110 + 0.034221 * np.cos(B) + 0.001280 * np.sin(B)
        + 0.000719 * np.cos(2 * B) + 0.000077 * np.sin(2 * B)
    )
    Et    = Gsc * E0                          # (T,)
    omega = (hour_utc - 12) * np.radians(15) # (T,)

    lat_rad = np.radians(lats)                # (nlat,)
    cos_sza = (
        np.sin(decl[:, None]) * np.sin(lat_rad[None, :])
        + np.cos(decl[:, None]) * np.cos(lat_rad[None, :]) * np.cos(omega[:, None])
    )
    cos_sza = np.maximum(cos_sza, 0.0)

    etr = (Et[:, None] * cos_sza)[:, :, None]  # (T, lat, 1)

    with np.errstate(invalid="ignore", divide="ignore"):
        kt = np.where(etr > 0.001, ghi / etr, 0.0)
    kt = np.clip(kt, 0.0, 1.0)

    return _erbs_diffuse_fraction(kt)


# ─────────────────────────────────────────────────────────────────────────────
# 2. GSEE 辐照几何（按纬度带批量）
# ─────────────────────────────────────────────────────────────────────────────

def _gsee_angles_for_lat(lat: float, times_utc: pd.DatetimeIndex) -> pd.DataFrame:
    """调用 GSEE trigon.sun_angles 为单一纬度计算太阳角。"""
    coords    = (float(lat), 0.0)
    rise_set  = trigon.sun_rise_set_times(times_utc, coords)
    angles    = trigon.sun_angles(times_utc, coords, rise_set)
    return angles


def _aperture_irrad_vectorized(
    dir_horiz:  np.ndarray,   # (T, nlon), kW/m²
    diff_horiz: np.ndarray,   # (T, nlon), kW/m²
    angles:     pd.DataFrame, # (T,)
    tilt_rad:   float,
    azim_rad:   float,
) -> tuple[np.ndarray, np.ndarray]:
    """
    向量化版 GSEE trigon.aperture_irradiance（固定倾角）。
    返回 (plane_direct, plane_diffuse)，shape (T, nlon)，单位 kW/m²。
    """
    sun_zen  = angles["sun_zenith"].values   # (T,) rad
    sun_az   = angles["sun_azimuth"].values  # (T,) rad
    duration = angles["duration"].values     # (T,) min

    cos_zen = np.cos(sun_zen)

    # DNI
    with np.errstate(divide="ignore", invalid="ignore"):
        dni = np.where(
            cos_zen[:, None] > 1e-3,
            (dir_horiz * (duration[:, None] / 60.0)) / cos_zen[:, None],
            0.0,
        )

    # 入射角余弦
    sun_alt = np.pi / 2.0 - sun_zen
    cos_inc = (
        np.cos(sun_alt[:, None]) * np.cos(azim_rad - sun_az[:, None]) * np.sin(tilt_rad)
        + np.sin(sun_alt[:, None]) * np.cos(tilt_rad)
    )
    cos_inc = np.maximum(cos_inc, 0.0)

    plane_direct  = np.where(sun_alt[:, None] > 0, dni * cos_inc, 0.0)
    plane_direct  = np.maximum(plane_direct, 0.0)
    plane_diffuse = diff_horiz * (1.0 + np.cos(tilt_rad)) / 2.0

    return plane_direct, plane_diffuse


# ─────────────────────────────────────────────────────────────────────────────
# 3. GSEE c-Si 效率修正（向量化）
# ─────────────────────────────────────────────────────────────────────────────

def _csi_relative_efficiency(
    irradiance: np.ndarray,
    tamb:       np.ndarray,
) -> np.ndarray:
    """c-Si 面板相对效率修正（GSEE CSiPanel 向量化版）。"""
    G_ = irradiance / R_IRRADIANCE
    T_ = (C_TEMP_AMB * tamb + C_TEMP_IRRAD * irradiance) - R_TMOD

    with np.errstate(divide="ignore", invalid="ignore"):
        ln_G = np.where(G_ > 0, np.log(np.where(G_ > 0, G_, 1.0)), 0.0)

    eff = (
        1 + K1 * ln_G + K2 * ln_G**2
        + T_ * (K3 + K4 * ln_G)
        + K5 * T_ + K6 * T_**2
    )
    return np.maximum(eff, 0.0)


# ─────────────────────────────────────────────────────────────────────────────
# 4. 单纬度带处理（供并行调用）
# ─────────────────────────────────────────────────────────────────────────────

def _process_lat_band(
    lat_val:   float,
    ghi_band:  np.ndarray,  # (T, nlon) kW/m²
    fd_band:   np.ndarray,  # (T, nlon) 漫射分数
    t2m_band:  np.ndarray,  # (T, nlon) °C
    times_utc: pd.DatetimeIndex,
    tilt_rad:  float,
    azim_rad:  float,
) -> np.ndarray:
    """计算单一纬度行的 CF，返回 (T, nlon)。"""
    angles     = _gsee_angles_for_lat(lat_val, times_utc)
    dir_horiz  = ghi_band * (1.0 - fd_band)
    diff_horiz = ghi_band * fd_band

    plane_dir, plane_diff = _aperture_irrad_vectorized(
        dir_horiz, diff_horiz, angles, tilt_rad, azim_rad
    )
    irrad = plane_dir + plane_diff

    eff = _csi_relative_efficiency(irrad, t2m_band)
    cf  = irrad * eff * (1.0 - SYSTEM_LOSS)
    cf  = np.clip(cf, 0.0, 1.0)
    return cf.astype(np.float32)


# ─────────────────────────────────────────────────────────────────────────────
# 5. 单时间块 CF 计算
# ─────────────────────────────────────────────────────────────────────────────

def compute_cf_for_chunk(
    ghi_np:    np.ndarray,        # (T, nlat, nlon) kW/m²
    t2m_np:    np.ndarray,        # (T, nlat, nlon) °C
    times:     pd.DatetimeIndex,  # 长度 T，UTC
    lats:      np.ndarray,        # (nlat,)
    n_jobs:    int = -1,
) -> np.ndarray:
    """
    对一个时间块内的所有格点计算 PV 容量因子。

    流程：
        1. Erbs 漫射分数（全块向量化）
        2. 按纬度并行：太阳角 + 辐照几何 + 效率修正
        3. 堆叠返回 (T, nlat, nlon) float32

    参数
    ----
    ghi_np  : 全球水平辐照度，kW/m²，shape (T, nlat, nlon)
    t2m_np  : 2 m 气温，°C，shape (T, nlat, nlon)
    times   : 对应的 UTC 时间索引，长度 T
    lats    : 纬度数组，shape (nlat,)
    n_jobs  : joblib 并行进程数，-1 = 全核

    返回
    ----
    cf_np : shape (T, nlat, nlon)，float32，值域 [0, 1]
    """
    nlat = len(lats)

    # ── 步骤 1：漫射分数（全块一次性向量化，内存友好） ───────────────────────
    fd_np = compute_diffuse_fraction(ghi_np, times, lats)  # (T, nlat, nlon)

    # ── 步骤 2：逐纬度并行计算 CF ────────────────────────────────────────────
    def _worker(i: int, lat: float) -> np.ndarray:
        tilt_deg = abs(float(lat))
        azim_deg = 180.0 if float(lat) >= 0 else 0.0
        return _process_lat_band(
            lat_val   = float(lat),
            ghi_band  = ghi_np[:, i, :],
            fd_band   = fd_np[:, i, :],
            t2m_band  = t2m_np[:, i, :],
            times_utc = times,
            tilt_rad  = math.radians(tilt_deg),
            azim_rad  = math.radians(azim_deg),
        )

    results = Parallel(n_jobs=n_jobs, prefer="threads")(
        delayed(_worker)(i, lat)
        for i, lat in enumerate(lats)
    )

    # ── 步骤 3：堆叠 (nlat,) × (T, nlon) → (T, nlat, nlon) ─────────────────
    cf_np = np.stack(results, axis=1).astype(np.float32)
    return cf_np


# ─────────────────────────────────────────────────────────────────────────────
# 6. ssrd 差分：将单个时间块的累积辐照转为逐小时通量
# ─────────────────────────────────────────────────────────────────────────────

def _ssrd_to_ghi_chunk(
    ssrd_chunk: np.ndarray,  # (T_chunk+1, nlat, nlon)，J/m²，含"前一步"
) -> np.ndarray:
    """
    将带"前向重叠"的 ssrd 块转为逐小时 GHI（kW/m²）。

    ssrd_chunk 应包含比目标时间步多一步的数据（index 0 为前一时刻），
    以便在块边界处也能做差分。

    返回 shape (T_chunk, nlat, nlon)，kW/m²。
    """
    ssrd_chunk = np.maximum(ssrd_chunk, 0.0)     # 负值修正
    inc = np.diff(ssrd_chunk, axis=0)            # (T_chunk, nlat, nlon)

    # 跨日 reset：差分为负 → 取当前累积值
    cur = ssrd_chunk[1:]
    inc = np.where(inc < 0, cur, inc)

    # 差分结果负值修正，转为 W/m²，再转为 kW/m²
    ghi = np.maximum(inc, 0.0) / 3_600_000.0    # J/m² → kW/m²
    return ghi.astype(np.float32)


# ─────────────────────────────────────────────────────────────────────────────
# 8. 主函数：分块端到端处理
# ─────────────────────────────────────────────────────────────────────────────

def compute_global_pv_cf(
    data_dir:   str,
    year:       int,
    month:      int,
    output_dir: str = "output",
    time_chunk: int = 24,
    n_jobs:     int = -1,
) -> xr.DataArray:
    """
    计算指定年月的全球逐时 PV 容量因子（时间分块流式处理）。

    每块计算完毕后追加到 cf_all 列表，全部完成后拼接为完整数组写出 NetCDF。

    参数
    ----
    data_dir    : ERA5-Land 数据根目录（包含 ERA5_land/global/...）
    year, month : 目标年月
    output_dir  : 输出 NetCDF 保存目录
    time_chunk  : 每块处理的时间步数（默认 24，即一天）
                  计算峰值约 3 × time_chunk × 1801 × 3600 × 4 B ≈ time_chunk × 0.078 GB
                  建议：内存 16 GB → chunk=12；32 GB → chunk=24；64 GB → chunk=48
    n_jobs      : joblib 并行进程数（-1=全核）

    返回
    ----
    cf_da : xr.DataArray，shape (valid_time, latitude, longitude)，值域 [0, 1]
    """
    root = Path(data_dir) / "ERA5_land" / "global"
    tag  = f"{year:04d}_{month:02d}"

    logger.info(f"[1/4] 打开 ERA5-Land 数据（lazy）：{year}-{month:02d} ...")
    ssrd_ds = xr.open_dataset(root / "ssrd" / f"ssrd_{tag}.nc")
    t2m_ds  = xr.open_dataset(root / "t2m"  / f"t2m_{tag}.nc")

    ssrd_da = ssrd_ds["ssrd"]  # (T, lat, lon)
    t2m_da  = t2m_ds["t2m"]   # (T, lat, lon)

    lats = ssrd_da.latitude.values   # (nlat,)
    lons = ssrd_da.longitude.values  # (nlon,)

    # 完整时间轴（去掉第 0 步，因为差分后第 0 步没有有效前值）
    all_times_raw = pd.DatetimeIndex(ssrd_da.valid_time.values).tz_localize("UTC")
    all_times     = all_times_raw[1:]   # 去首步
    T_total       = len(all_times)      # 有效时间步总数
    T_raw         = len(all_times_raw)  # 原始时间步总数（含首步）

    n_chunks = math.ceil(T_total / time_chunk)
    logger.info(f"      原始时间步: {T_raw}，有效时间步: {T_total}")
    logger.info(f"      维度: lat={len(lats)}, lon={len(lons)}")
    logger.info(f"      分块大小: {time_chunk} 步/块，共 {n_chunks} 块")

    # ── 逐块计算，结果追加到 cf_all ──────────────────────────────────────────
    logger.info("[2/4] 逐块计算 CF ...")
    cf_all   = []   # list of (T_chunk, nlat, nlon) float32 arrays
    processed = 0   # 已处理的有效时间步数

    for chunk_idx in tqdm(range(n_chunks), desc="  时间块", unit="块"):

        # 在原始时间轴上的范围：
        #   有效步 [processed, processed+chunk_size) 对应原始步
        #   [processed, processed+chunk_size+1)（多读一步作为差分的"前值"）
        raw_start    = processed
        raw_end      = min(processed + time_chunk + 1, T_raw)
        actual_chunk = raw_end - raw_start - 1  # 本块实际有效步数

        # ── 加载本块原始数据（ssrd 含前值，t2m 不含） ────────────────────────
        ssrd_raw = ssrd_da.isel(valid_time=slice(raw_start, raw_end)).values
        # shape: (actual_chunk+1, nlat, nlon)
        t2m_raw  = t2m_da.isel(valid_time=slice(raw_start + 1, raw_end)).values
        # shape: (actual_chunk, nlat, nlon)

        # ── ssrd 差分 → GHI (kW/m²) ──────────────────────────────────────────
        ghi_np = _ssrd_to_ghi_chunk(ssrd_raw)   # (actual_chunk, nlat, nlon)
        del ssrd_raw
        gc.collect()

        # ── t2m: K → °C ──────────────────────────────────────────────────────
        t2m_np = (t2m_raw - 273.15).astype(np.float32)
        del t2m_raw
        gc.collect()

        # ── 本块时间索引 ──────────────────────────────────────────────────────
        times_chunk = all_times[processed : processed + actual_chunk]

        # ── 计算 CF，追加到 cf_all ────────────────────────────────────────────
        cf_chunk = compute_cf_for_chunk(
            ghi_np = ghi_np,
            t2m_np = t2m_np,
            times  = times_chunk,
            lats   = lats,
            n_jobs = n_jobs,
        )
        del ghi_np, t2m_np
        gc.collect()

        cf_all.append(cf_chunk)   # 保留在内存，等待最终拼接
        processed += actual_chunk

    ssrd_ds.close()
    t2m_ds.close()

    # ── 拼接所有块 → (T_total, nlat, nlon) ───────────────────────────────────
    logger.info("[3/4] 拼接并封装为 xarray ...")
    cf_np = np.concatenate(cf_all, axis=0).astype(np.float32)  # (T_total, nlat, nlon)
    del cf_all
    gc.collect()

    cf_da = xr.DataArray(
        cf_np,
        dims   = ["valid_time", "latitude", "longitude"],
        coords = {
            "valid_time": all_times.tz_localize(None),  # 去掉 tz，xarray 不支持 tz-aware
            "latitude":   lats,
            "longitude":  lons,
        },
        name   = "pv_cf",
        attrs  = {
            "long_name":   "PV capacity factor (hourly)",
            "units":       "1",
            "description": (
                "Hourly PV capacity factor computed with GSEE (c-Si panel, "
                "optimal tilt = |lat|, system_loss=0.10, Erbs diffuse model)"
            ),
            "source": "ERA5-Land",
            "year":   year,
            "month":  month,
        },
    )

    # ── 写出 NetCDF ───────────────────────────────────────────────────────────
    logger.info("[4/4] 写出 NetCDF ...")
    out_path = Path(output_dir)
    out_path.mkdir(parents=True, exist_ok=True)
    nc_file  = out_path / f"pv_cf_{year:04d}_{month:02d}.nc"

    encoding = {"pv_cf": {"dtype": "float32", "zlib": True, "complevel": 4}}
    cf_da.to_dataset().to_netcdf(nc_file, encoding=encoding)
    logger.info(f"      已保存：{nc_file}")

    return cf_da


# ─────────────────────────────────────────────────────────────────────────────
# 9. 入口
# ─────────────────────────────────────────────────────────────────────────────

if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description="全球逐时 PV 容量因子计算（GSEE + ERA5-Land）")
    parser.add_argument("--data_dir",   default="data",   help="ERA5 数据根目录")
    parser.add_argument("--years",      default="2015-2024", help="年段 YYYY-YYYY，包含两端")
    parser.add_argument("--months",     default="",       help="逗号分隔月份（默认全年 1-12）")
    parser.add_argument("--output_dir", default="output", help="输出目录")
    parser.add_argument("--time_chunk", type=int, default=24,
                        help="每块时间步数（默认 24；内存 16 GB 建议 12，64 GB 建议 48）")
    parser.add_argument("--n_jobs",     type=int, default=-1, help="并行核数（-1=全核）")
    args = parser.parse_args()

    # 解析年月范围
    y0, y1 = map(int, args.years.split("-"))
    month_list = (
        [int(m) for m in args.months.split(",")]
        if args.months.strip()
        else list(range(1, 13))
    )
    year_months = [(y, m) for y in range(y0, y1 + 1) for m in month_list]
    logger.info(f"共 {len(year_months)} 个年月待处理：{y0}-{y1}，月份 {month_list}")
    logger.info(f"time_chunk={args.time_chunk}，每块峰值内存 ≈ {args.time_chunk * 0.078:.1f} GB\n")

    for i, (year, month) in enumerate(year_months, 1):
        logger.info(f"\n{'='*60}")
        logger.info(f"[{i}/{len(year_months)}] 处理 {year}-{month:02d}")
        logger.info(f"{'='*60}")

        """检查指定年月的 CF 文件是否已完成。"""
        # 「文件存在」不代表「文件完整」
        nc_file = Path(args.output_dir) / f"pv_cf_{year:04d}_{month:02d}.nc"
        if nc_file.exists():
            logger.info(f"✓ 已存在：{nc_file}，跳过计算。")
            continue

        cf = compute_global_pv_cf(
            data_dir   = args.data_dir,
            year       = year,
            month      = month,
            output_dir = args.output_dir,
            time_chunk = args.time_chunk,
            n_jobs     = args.n_jobs,
        )

        # print(f"\n✓ 完成！统计信息：")
        # print(f"  全局平均 CF  : {float(cf.mean()):.4f}")
        # print(f"  全局最大 CF  : {float(cf.max()):.4f}")
        # print(f"  白昼时段占比 : {float((cf > 0).mean()):.2%}")