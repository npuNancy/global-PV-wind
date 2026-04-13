"""
S00E01: 将 C3S 全球土地覆盖数据 (300m) 转换为地表粗糙度长度 z0,
         并聚合至 ERA5Land 分辨率 (0.1°).

输入: data/land_cover/C3S-LC-L4-LCCS-Map-300m-P1Y-2022-v2.1.1.nc
输出: data/roughness_z0_01deg.nc
"""

import numpy as np
import xarray as xr

# ------------------------------------------------------------------
# 1. LCCS 土地覆盖类别 → 地表粗糙度长度 z0 (m)
#    参考: WMO No.8, European Wind Atlas, Silva et al. (2007)
# ------------------------------------------------------------------
LCCS_TO_Z0 = {
    # --- 水体 & 冰雪 ---
    210: 0.0002,  # Water bodies
    220: 0.001,  # Permanent snow and ice
    # --- 裸地 ---
    200: 0.05,  # Bare areas
    201: 0.02,  # Consolidated bare areas
    202: 0.05,  # Unconsolidated bare areas
    # --- 稀疏植被 ---
    140: 0.01,  # Lichens and mosses
    150: 0.02,  # Sparse vegetation (<15%)
    153: 0.03,  # Sparse shrub (<15%)
    # --- 草地 ---
    130: 0.03,  # Grassland
    # --- 农田 ---
    10: 0.05,  # Cropland, rainfed
    11: 0.03,  # Cropland, herbaceous cover
    12: 0.10,  # Cropland, tree or shrub cover
    20: 0.05,  # Cropland, irrigated
    # --- 混合农田/植被 ---
    30: 0.08,  # Mosaic cropland (>50%) / natural vegetation
    40: 0.15,  # Mosaic natural vegetation (>50%) / cropland
    110: 0.06,  # Mosaic herbaceous (>50%) / tree-shrub
    # --- 灌木 ---
    120: 0.20,  # Shrubland
    121: 0.25,  # Evergreen shrubland
    122: 0.20,  # Deciduous shrubland
    # --- 混合乔木/灌木 ---
    100: 0.30,  # Mosaic tree-shrub (>50%) / herbaceous
    # --- 湿地/淹水区 ---
    160: 0.50,  # Flooded forest, fresh/brackish water
    170: 0.50,  # Flooded forest, saline water
    180: 0.05,  # Flooded shrub / herbaceous
    # --- 森林 (密闭 >40%) ---
    50: 1.00,  # Broadleaved evergreen, closed-open
    60: 1.00,  # Broadleaved deciduous, closed-open
    61: 1.20,  # Broadleaved deciduous, closed (>40%)
    70: 1.00,  # Needleleaved evergreen, closed-open
    71: 1.20,  # Needleleaved evergreen, closed (>40%)
    80: 0.90,  # Needleleaved deciduous, closed-open
    81: 1.00,  # Needleleaved deciduous, closed (>40%)
    90: 1.00,  # Mixed leaf type forest
    # --- 森林 (开放 15-40%) ---
    62: 0.80,  # Broadleaved deciduous, open
    72: 0.80,  # Needleleaved evergreen, open
    # --- 城市 ---
    190: 1.00,  # Urban areas
}


def map_lccs_to_z0(da_lccs):
    """将 LCCS 类别 DataArray 映射为 z0 粗糙度长度."""
    z0_default = 0.03  # 未匹配类别的默认值 (草地)
    result = xr.full_like(da_lccs, fill_value=np.nan, dtype=np.float32)
    for cls_val, z0_val in LCCS_TO_Z0.items():
        result = xr.where(da_lccs == cls_val, np.float32(z0_val), result)
    # 未匹配类别使用默认值
    result = xr.where(np.isnan(result) & ~np.isnan(da_lccs), np.float32(z0_default), result)
    return result


def aggregate_z0(da_z0, ds_template):
    """
    将高分辨率 z0 聚合到 ERA5Land 网格.
    对 z0 取几何平均 (对数空间取平均), 再插值到模板精确坐标.
    """
    lat_tgt = ds_template.latitude.values
    lon_tgt = ds_template.longitude.values

    src_res = float(np.abs(da_z0.lat[1] - da_z0.lat[0]))
    tgt_res = float(np.abs(lat_tgt[1] - lat_tgt[0]))
    factor = max(1, int(round(tgt_res / src_res)))
    print(f"  源分辨率: {src_res:.5f}°, 目标分辨率: {tgt_res:.2f}°, " f"聚合因子: {factor}x{factor}")

    # 对数空间聚合 (几何平均)
    log_z0 = np.log(np.maximum(da_z0, 1e-10))
    log_z0_coarse = log_z0.coarsen(lat=factor, lon=factor, boundary="trim").mean()
    z0_coarse = np.exp(log_z0_coarse)

    # 插值到 ERA5Land 精确网格并重命名坐标
    z0_regrid = z0_coarse.interp(lat=lat_tgt, lon=lon_tgt, method="nearest")
    z0_regrid = z0_regrid.rename({"lat": "latitude", "lon": "longitude"})
    return z0_regrid


def main():
    src = "data/land_cover/C3S-LC-L4-LCCS-Map-300m-P1Y-2022-v2.1.1.nc"
    era5_template = "data/ERA5_land/global/ssrd/ssrd_2000_01.nc"
    dst = "data/roughness_z0_01deg.nc"

    print("0. 读取 ERA5Land 网格模板 ...")
    ds_template = xr.open_dataset(era5_template)

    print("1. 读取土地覆盖数据 ...")
    ds = xr.open_dataset(src)
    da_lccs = ds["lccs_class"].isel(time=0).drop_vars("time", errors="ignore")

    # 经度 lon 范围 [-180, 180] 调整为 [0, 360]
    if da_lccs.lon.min() < 0:
        da_lccs = da_lccs.assign_coords(lon=((da_lccs.lon + 360) % 360)).sortby("lon")

    print("2. 映射 LCCS → z0 ...")
    da_z0 = map_lccs_to_z0(da_lccs)
    da_z0.attrs = {
        "long_name": "surface roughness length",
        "units": "m",
        "source": "C3S-LC-L4-LCCS-Map-300m-P1Y-2022, mapped via LCCS class table",
    }

    print("3. 聚合至 ERA5Land 网格 ...")
    da_z0_01 = aggregate_z0(da_z0, ds_template)
    da_z0_01.name = "z0"

    print("4. 写出结果 ...")
    # da_z0_01.to_netcdf(dst, encoding={"z0": {"zlib": True, "complevel": 4, "dtype": "float32"}})
    da_z0_01.to_netcdf(dst)
    print(f"完成! 输出: {dst}")
    print(f"  形状: {da_z0_01.shape}")
    print(f"  z0 范围: {float(da_z0_01.min()):.4f} ~ {float(da_z0_01.max()):.4f} m")


if __name__ == "__main__":
    main()

"""

python S00_Preparation/S00E01_Roughness.py
"""
