"""
全球逐时风电容量因子计算（ERA5-Land + 对数律外推）
=====================================================
对 ERA5-Land 全球格点（0.1°×0.1°, 1801×3600）逐小时计算风电容量因子。

策略：
  - 10m 风速 (u10, v10) 合成 → 对数律外推至轮毂高度 120m
  - 功率曲线向量化插值（np.interp），避免逐点循环
  - 按时间块（24h）分块处理，控制内存
  - 输出：CF (T × lat × lon) 的 NetCDF 文件

依赖：
    pip install xarray numpy scipy netCDF4 tqdm
"""

import argparse
import logging
import numpy as np
import xarray as xr
from pathlib import Path
from tqdm import tqdm
from windpowerlib import WindTurbine

# ── 日志配置 ──────────────────────────────────────────────────────────────────
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
)
logger = logging.getLogger(__name__)


# ─────────────────────────────────────────────────────────────────────────────
# 0. 风机参数（从 windpowerlib 数据库加载 GE 2.5-120，额定功率 2500 kW）
# ─────────────────────────────────────────────────────────────────────────────

TURBINE_TYPE = "GE120/2500"  # GE 2.5-120
HUB_HEIGHT = 120  # 轮毂高度 m
REF_HEIGHT = 10  # 测风高度 m
FARM_EFFICIENCY = 0.9  # 风电场效率
CUT_OUT = 20.0  # 切出风速 m/s


def _get_power_curve_arrays() -> tuple[np.ndarray, np.ndarray, float]:
    """从 windpowerlib 数据库加载风机功率曲线，返回 (风速, 功率kW, 额定功率kW)。"""
    turbine = WindTurbine(turbine_type=TURBINE_TYPE, hub_height=HUB_HEIGHT)
    pc = turbine.power_curve
    ws = pc["wind_speed"].values.astype(np.float32)
    pw_kw = pc["value"].values.astype(np.float32) / 1000.0  # W → kW
    rated_kw = float(turbine.nominal_power / 1000.0)  # W → kW

    # 将功率曲线延伸到切出风速（保持最大功率不变）
    max_ws = ws[-1]
    if max_ws < CUT_OUT:
        last_pw = pw_kw[-1]
        extra_ws = np.arange(max_ws + 0.5, CUT_OUT + 0.01, 0.5, dtype=np.float32)
        extra_pw = np.full_like(extra_ws, last_pw)
        ws = np.concatenate([ws, extra_ws])
        pw_kw = np.concatenate([pw_kw, extra_pw])

    return ws, pw_kw, rated_kw


# ─────────────────────────────────────────────────────────────────────────────
# 1. 数据读取
# ─────────────────────────────────────────────────────────────────────────────


def load_roughness(data_dir: str) -> xr.DataArray:
    """读取全球粗糙度数据 z0 (m)，0.1° 分辨率。"""
    path = Path(data_dir) / "roughness_z0_01deg.nc"
    ds = xr.open_dataset(path)
    return ds["z0"]


# ─────────────────────────────────────────────────────────────────────────────
# 2. 对数律风速外推
# ─────────────────────────────────────────────────────────────────────────────


def compute_log_law_ratio(z0: np.ndarray, hub_height: float, ref_height: float) -> np.ndarray:
    """
    预计算对数律外推系数 ratio = ln(hub_height / z0) / ln(ref_height / z0)。
    ws_hub = ws_ref × ratio

    参数
    ----
    z0          : 粗糙度长度 (m)，shape (lat, lon)
    hub_height  : 轮毂高度 (m)
    ref_height  : 测风高度 (m)
    """
    z0_safe = np.clip(z0, 1e-4, 10.0)
    ratio = np.log(hub_height / z0_safe) / np.log(ref_height / z0_safe)
    return ratio.astype(np.float32)


# ─────────────────────────────────────────────────────────────────────────────
# 3. 功率曲线插值
# ─────────────────────────────────────────────────────────────────────────────


def apply_power_curve(
    ws_hub: np.ndarray, ws_curve: np.ndarray, pw_curve: np.ndarray, rated_kw: float, efficiency: float
) -> np.ndarray:
    """
    向量化的功率曲线插值，返回容量因子 CF。

    参数
    ----
    ws_hub     : 轮毂高度风速 (m/s)，shape 任意
    ws_curve   : 功率曲线风速轴 (m/s)
    pw_curve   : 功率曲线功率轴 (kW)
    rated_kw   : 额定功率 (kW)
    efficiency : 风电场效率

    返回
    ----
    cf : 容量因子，shape 与 ws_hub 相同，值域 [0, 1]
    """
    # 在功率曲线范围外插值为 0
    pw_ext = np.concatenate([[0.0], pw_curve, [0.0]])
    ws_ext = np.concatenate([[0.0], ws_curve, [CUT_OUT + 0.01]])

    power = np.interp(ws_hub, ws_ext, pw_ext)  # kW
    cf = power / rated_kw * efficiency
    cf = np.clip(cf, 0.0, 1.0)
    return cf.astype(np.float32)


# ─────────────────────────────────────────────────────────────────────────────
# 4. 主函数
# ─────────────────────────────────────────────────────────────────────────────


def prepare_static(data_dir: str):
    """加载粗糙度 & 构建功率曲线（只需执行一次）。"""
    logger.info("[准备] 加载粗糙度 & 构建功率曲线 ...")
    z0_da = load_roughness(data_dir)
    z0_np = z0_da.values  # (lat, lon)
    log_ratio = compute_log_law_ratio(z0_np, HUB_HEIGHT, REF_HEIGHT)  # (lat, lon)
    ws_curve, pw_curve, rated_kw = _get_power_curve_arrays()
    return log_ratio, ws_curve, pw_curve, rated_kw


def compute_global_wind_cf(
    data_dir: str,
    year: int,
    month: int,
    output_dir: str = "output",
    chunk_hours: int = 24,
    *,
    log_ratio: np.ndarray,
    ws_curve: np.ndarray,
    pw_curve: np.ndarray,
    rated_kw: float,
) -> xr.DataArray:
    """
    计算指定年月的全球逐时风电容量因子。

    参数
    ----
    data_dir       : 数据根目录
    year, month    : 目标年月
    output_dir     : 输出目录
    chunk_hours    : 每次处理的时间步数（控制内存）
    log_ratio      : 预计算的对数律外推系数 (lat, lon)
    ws_curve       : 功率曲线风速轴
    pw_curve       : 功率曲线功率轴
    rated_kw       : 额定功率 (kW)
    """
    hub_height = HUB_HEIGHT
    tag = f"{year:04d}_{month:02d}"

    root = Path(data_dir) / "ERA5_land" / "global"

    # ── 1. 打开 u10 / v10 数据集（惰性加载） ────────────────────────────────
    logger.info(f"[1/4] 打开 ERA5-Land 风速数据：{tag} ...")
    ds_u10 = xr.open_dataset(root / "u10" / f"u10_{tag}.nc")
    ds_v10 = xr.open_dataset(root / "v10" / f"v10_{tag}.nc")

    n_time = ds_u10.sizes["valid_time"]
    n_lat = ds_u10.sizes["latitude"]
    n_lon = ds_u10.sizes["longitude"]
    logger.info(f"      维度：T={n_time}, lat={n_lat}, lon={n_lon}")

    ### 测试代码 ####
    if TEST := False:
        logger.warning("⚠ 测试代码，仅保留前 50 个时间步以加快调试速度。正式运行时请注释掉这一部分！")
        ds_u10 = ds_u10.isel(valid_time=slice(0, 50))
        ds_v10 = ds_v10.isel(valid_time=slice(0, 50))
        n_time = 50
    ### 测试代码 ####

    # ── 2. 获取坐标信息 ────────────────────────────────────────────────────
    logger.info("[2/4] 获取坐标信息 ...")
    times = ds_u10.valid_time
    lats = ds_u10.latitude
    lons = ds_u10.longitude

    # ── 3. 按时间块计算 CF ──────────────────────────────────────────────────
    logger.info(f"[3/4] 按时间块（{chunk_hours}h/块）计算风电 CF ...")
    cf_all = np.empty((n_time, n_lat, n_lon), dtype=np.float32)

    for start in tqdm(range(0, n_time, chunk_hours), desc="  时间块"):
        end = min(start + chunk_hours, n_time)

        u10_chunk = ds_u10["u10"].isel(valid_time=slice(start, end)).values
        v10_chunk = ds_v10["v10"].isel(valid_time=slice(start, end)).values

        # 合成 10m 风速
        ws10 = np.sqrt(u10_chunk**2 + v10_chunk**2)  # (T_chunk, lat, lon)

        # 对数律外推到轮毂高度
        ws_hub = ws10 * log_ratio[np.newaxis, :, :]  # (T_chunk, lat, lon)

        # 功率曲线 → CF
        cf_chunk = apply_power_curve(
            ws_hub,
            ws_curve,
            pw_curve,
            rated_kw,
            FARM_EFFICIENCY,
        )

        cf_all[start:end] = cf_chunk

    ds_u10.close()
    ds_v10.close()

    # ── 4. 封装为 xarray 并写出 NetCDF ──────────────────────────────────────
    logger.info("[4/4] 封装为 xarray 并写出 NetCDF ...")
    cf_da = xr.DataArray(
        cf_all,
        dims=["valid_time", "latitude", "longitude"],
        coords={
            "valid_time": times,
            "latitude": lats,
            "longitude": lons,
        },
        name="wind_cf",
        attrs={
            "long_name": "Wind capacity factor (hourly)",
            "units": "1",
            "description": (
                f"Hourly wind CF computed with log-law extrapolation "
                f"(turbine={TURBINE_TYPE}, hub={hub_height}m, "
                f"eff={FARM_EFFICIENCY})"
            ),
            "source": "ERA5-Land",
            "year": year,
            "month": month,
        },
    )

    out_path = Path(output_dir)
    out_path.mkdir(parents=True, exist_ok=True)
    nc_file = out_path / f"wind_cf_{year:04d}_{month:02d}.nc"

    try:
        # encoding = {"wind_cf": {"dtype": "float32", "zlib": True, "complevel": 4}}
        cf_da.to_dataset().to_netcdf(nc_file, engine="netCDF4")
    except Exception:
        encoding = {"wind_cf": {"dtype": "float32"}}
        cf_da.to_dataset().to_netcdf(nc_file, encoding=encoding)
    logger.info(f"      已保存：{nc_file}")

    return cf_da


# ─────────────────────────────────────────────────────────────────────────────
# 5. 入口
# ─────────────────────────────────────────────────────────────────────────────

if __name__ == "__main__":

    parser = argparse.ArgumentParser(description="全球逐时风电容量因子计算（ERA5-Land + 对数律外推）")
    parser.add_argument("--data_dir", default="data", help="数据根目录")
    parser.add_argument("--years", default="2015-2024", help="年段 YYYY-YYYY，包含两端")
    parser.add_argument("--months", default="", help="可选：逗号分隔月份（默认全年 1-12）")
    parser.add_argument("--output_dir", default="output/CFs_of_wind", help="输出目录")
    parser.add_argument("--chunk_hours", type=int, default=72, help="每次处理的小时数（控制内存）")
    args = parser.parse_args()

    # ── 解析年月范围 ──────────────────────────────────────────────────────
    y0, y1 = map(int, args.years.split("-"))
    if args.months.strip():
        month_list = [int(m) for m in args.months.split(",")]
    else:
        month_list = list(range(1, 13))

    year_months = [(y, m) for y in range(y0, y1 + 1) for m in month_list]
    logger.info(f"共 {len(year_months)} 个年月待处理：{y0}-{y1}，月份 {month_list}")

    # ── 加载粗糙度 & 构建功率曲线（只需一次） ──────────────────────────────
    log_ratio, ws_curve, pw_curve, rated_kw = prepare_static(args.data_dir)

    # ── 逐年月计算 ────────────────────────────────────────────────────────
    for i, (year, month) in enumerate(year_months, 1):
        logger.info(f"\n{'='*60}")
        logger.info(f"[{i}/{len(year_months)}] 处理 {year}-{month:02d}")
        logger.info(f"{'='*60}")

        """检查指定年月的 CF 文件是否已完成。"""
        # 「文件存在」不代表「文件完整」
        nc_file = Path(args.output_dir) / f"wind_cf_{year:04d}_{month:02d}.nc"
        if nc_file.exists():
            logger.info(f"✓ 已存在：{nc_file}，跳过计算。")
            continue

        cf = compute_global_wind_cf(
            data_dir=args.data_dir,
            year=year,
            month=month,
            output_dir=args.output_dir,
            chunk_hours=args.chunk_hours,
            log_ratio=log_ratio,
            ws_curve=ws_curve,
            pw_curve=pw_curve,
            rated_kw=rated_kw,
        )

        cf_land = cf.values[cf.values > 0]
        if len(cf_land) > 0:
            logger.info(f"  整体平均 CF : {float(cf.mean()):.4f}")
            logger.info(f"  有风时段平均 CF : {float(cf_land.mean()):.4f}")
            logger.info(f"  全局最大 CF     : {float(cf.max()):.4f}")
            logger.info(f"  有风时段占比     : {float((cf > 0).mean()):.2%}")

    logger.info("\n✓ 全部完成！")

"""
# 处理 2015-2024 全部月份
python S01_GlobalPotential/S01E02_Simulate_Wind_CF_windpowerlib.py --years 2015-2024

# 仅处理 1 月和 7 月
python S01_GlobalPotential/S01E02_Simulate_Wind_CF_windpowerlib.py --years 2015-2024 --months 1,7
"""
