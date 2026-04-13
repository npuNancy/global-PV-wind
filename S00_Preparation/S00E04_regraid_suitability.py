"""
将风能/太阳能 LUCC 适宜性 .tif 插值到 ERA5-Land 网格并保存为 .nc

插值方法选择说明：
- 适宜性因子是连续比例值 (0~1)，选用 bilinear（双线性插值）
- 优点：平滑、无锯齿、不会像三次插值那样超出 [0,1] 范围
- 不选最近邻：会保留低分辨率 0.25° 的方块感
- 不选三次/bicubic：可能产生轻微负值，需要额外 clip

坐标系转换：
- .tif 经度范围：-180° ~ 180°
- ERA5 经度范围：0° ~ 360°
- 方案：将 .tif 数据的经度转换到 0~360，再插值
"""

import numpy as np
import xarray as xr
from scipy.interpolate import RegularGridInterpolator
import os

# ──────────────────────────────────────────
# 0. 路径配置
# ──────────────────────────────────────────
WIND_TIF = "ref_code/GlobalPotential/LUCC_Suitability_Add_Egrid_wind.tif"
SOLAR_TIF = "ref_code/GlobalPotential/LUCC_Suitability_Add_Egrid_solar.tif"
ERA5_TEMPLATE = "data/ERA5_land/global/ssrd/ssrd_2000_01.nc"
OUTPUT_DIR = "data/"
os.makedirs(OUTPUT_DIR, exist_ok=True)


# ──────────────────────────────────────────
# 1. 读取 ERA5 目标网格
# ──────────────────────────────────────────
def get_era5_grid(template_path: str):
    """读取 ERA5 的 latitude/longitude 网格坐标（0~360°）"""
    ds = xr.open_dataset(template_path)
    lat = ds["latitude"].values  # 降序：90 → -90，共 1801 点
    lon = ds["longitude"].values  # 升序：0 → 359.9，共 3600 点
    ds.close()
    print(f"ERA5 grid: lat {lat[0]:.2f}~{lat[-1]:.2f} ({len(lat)}), " f"lon {lon[0]:.2f}~{lon[-1]:.2f} ({len(lon)})")
    return lat, lon


# ──────────────────────────────────────────
# 2. 读取 .tif 并转换经度到 0~360
# ──────────────────────────────────────────
def load_tif_and_shift_lon(tif_path: str):
    """
    读取 .tif，去掉 band 维度，将经度从 -180~180 转换到 0~360。
    返回 (lat_1d, lon_1d_0to360, data_2d)，lat 降序，lon 升序。
    """
    ds = xr.open_dataset(tif_path, engine="rasterio")
    da = ds["band_data"].squeeze(drop=True)  # (y, x)

    # rasterio 读出来的坐标名是 y/x
    lat = da["y"].values  # 通常降序
    lon = da["x"].values  # -180 ~ 180

    # 保证 lat 降序
    if lat[0] < lat[-1]:
        da = da.isel(y=slice(None, None, -1))
        lat = lat[::-1]

    data = da.values.astype(np.float32)  # (nlat, nlon)
    data = np.where(np.isnan(data), 0.0, data)  # NaN → 0（无适宜性）

    # 经度转换：-180~0 → 180~360，然后重排为升序 0~360
    lon_360 = np.where(lon < 0, lon + 360.0, lon)
    sort_idx = np.argsort(lon_360)
    lon_360 = lon_360[sort_idx]
    data = data[:, sort_idx]

    print(
        f"  TIF: lat {lat[0]:.2f}~{lat[-1]:.2f} ({len(lat)}), "
        f"lon_360 {lon_360[0]:.2f}~{lon_360[-1]:.2f} ({len(lon_360)})"
    )
    return lat, lon_360, data


# ──────────────────────────────────────────
# 3. Bilinear 插值到目标网格
# ──────────────────────────────────────────
def bilinear_regrid(src_lat, src_lon, src_data, tgt_lat, tgt_lon):
    """
    双线性插值：将 src_data(src_lat, src_lon) 插值到 (tgt_lat, tgt_lon)。

    RegularGridInterpolator 要求输入坐标单调递增，
    因此先将 lat 翻转为升序，插值后无需再翻转（结果直接对应 tgt_lat）。
    """
    # 翻转为升序 lat
    src_lat_asc = src_lat[::-1]
    src_data_asc = src_data[::-1, :]  # 对应翻转行

    interp = RegularGridInterpolator(
        (src_lat_asc, src_lon),
        src_data_asc,
        method="linear",  # bilinear
        bounds_error=False,
        fill_value=0.0,  # 边界外填 0（无适宜性）
    )

    # 构造插值查询点网格，注意 tgt_lat 本身是降序
    lon_grid, lat_grid = np.meshgrid(tgt_lon, tgt_lat)  # (nlat_tgt, nlon_tgt)
    query_pts = np.stack([lat_grid.ravel(), lon_grid.ravel()], axis=-1)

    result = interp(query_pts).reshape(len(tgt_lat), len(tgt_lon))
    result = np.clip(result, 0.0, 1.0).astype(np.float32)  # 强制 [0,1]
    return result


# ──────────────────────────────────────────
# 4. 保存为 NetCDF
# ──────────────────────────────────────────
def save_nc(data, lat, lon, var_name, description, output_path):
    da = xr.DataArray(
        data,
        dims=["latitude", "longitude"],
        coords={"latitude": lat, "longitude": lon},
        name=var_name,
        attrs={
            "long_name": description,
            "units": "1",
            "valid_range": [0.0, 1.0],
            "regrid_method": "bilinear",
            "source": "LUCC_Suitability_Add_Egrid",
        },
    )
    ds = da.to_dataset()
    ds["latitude"].attrs = {"units": "degrees_north", "long_name": "latitude"}
    ds["longitude"].attrs = {"units": "degrees_east", "long_name": "longitude"}
    ds.attrs = {
        "description": f"LUCC suitability ({var_name}) regridded to ERA5-Land 0.1° grid",
        "created_by": "regrid_suitability_to_era5.py",
    }
    encoding = {var_name: {"zlib": True, "complevel": 4, "dtype": "float32"}}
    ds.to_netcdf(output_path, encoding=encoding)
    print(f"  ✓ 已保存：{output_path}  shape={data.shape}")


# ──────────────────────────────────────────
# 主流程
# ──────────────────────────────────────────
def main():
    print("=" * 55)
    print("Step 1: 读取 ERA5 目标网格")
    era5_lat, era5_lon = get_era5_grid(ERA5_TEMPLATE)

    tasks = [
        (WIND_TIF, "suitability_wind", "Wind turbine deployment suitability factor"),
        (SOLAR_TIF, "suitability_solar", "Solar PV deployment suitability factor"),
    ]

    for tif_path, var_name, description in tasks:
        print(f"\n{'=' * 55}")
        print(f"Step 2: 读取 {var_name} TIF ...")
        src_lat, src_lon, src_data = load_tif_and_shift_lon(tif_path)

        print(f"Step 3: Bilinear 插值到 ERA5 网格 ...")
        result = bilinear_regrid(src_lat, src_lon, src_data, era5_lat, era5_lon)
        print(
            f"  插值结果：shape={result.shape}, "
            f"min={result.min():.4f}, max={result.max():.4f}, "
            f"mean={result.mean():.4f}"
        )

        out_path = os.path.join(OUTPUT_DIR, f"{var_name}_era5land.nc")
        print(f"Step 4: 保存 NetCDF ...")
        save_nc(result, era5_lat, era5_lon, var_name, description, out_path)

    print(f"\n{'=' * 55}")
    print("全部完成！")


if __name__ == "__main__":
    main()

"""
python S00_Preparation/S00E04_regraid_suitability.py
"""
