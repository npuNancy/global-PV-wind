#!/bin/bash
# 按顺序运行 2_MAC_of_PV_and_wind_power/2070/ 下所有 MATLAB 脚本
# 用法: bash run_all_2070.sh [MODE] &> run_all_2070.log
#   MODE: original (默认) | lutcost | dp
#   original: 运行原始 E4/E12 脚本
#   lutcost:  运行查表+成本预计算加速版
#   dp:       运行查表+成本预计算+动态规划加速版

set -e  # 遇到错误时退出

MODE="${1:-original}"

cd /data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/2_MAC_of_PV_and_wind_power/2070

# 根据模式选择 E4/E12 脚本后缀
case "$MODE" in
    original)
        SUFFIX=""
        ;;
    lutcost)
        SUFFIX="_lutcost"
        ;;
    dp)
        SUFFIX="_dp"
        ;;
    *)
        echo "错误: 未知模式 '$MODE'，请使用 original | lutcost | dp"
        exit 1
        ;;
esac

# 定义运行顺序
SCRIPTS=(
    E1_provincial_mineral_distribution.m
    E2_mineral_limitation_pro.m
    E3_Carbonsink_cou.m
    E4_1_labatu_notransstorage_region_pv_country_LRglobal${SUFFIX}.m
    E4_2_labatu_notransstorage_region_ons_country_LRglobal${SUFFIX}.m
    E4_3_labatu_notransstorage_region_off_country_LRglobal${SUFFIX}.m
    E5_1_labatu_notransstorage_region_pv_country_LRglobal.m
    E5_2_labatu_notransstorage_region_ons_country_LRglobal.m
    E5_3_labatu_notransstorage_region_off_country_LRglobal.m
    E6_1_unitmin_country_LRglobal-2.m
    E6_2_learnprice_region_county0811_all_nodiffuse.m
    E7_1_unitmin_country_LRglobal.m
    E7_2_learnprice_region_county0811_all_diffuse.m
    E8_1_trans_capacity_and_cost.m
    E8_2_trans_capacity_and_cost_mechanical.m
    E8_3_countryy_IX.m
    E9_1_marginalcost_0405_battery_UHV_STO_international.m
    E9_2_marginalcost_0405_mechanical_UHV_STO_international.m
    E9_3_compare_LCOE_UHV_STO_international.m
    E10_PUE.m
    E11_index_MAC-more-than-200.m
    E12_1_labatu_notransstorage_region_pv_country_LRglobal${SUFFIX}.m
    E12_2_labatu_notransstorage_region_ons_country_LRglobal${SUFFIX}.m
    E12_3_labatu_notransstorage_region_off_country_LRglobal${SUFFIX}.m
    E13_1_unitmin_country_LRglobal-2.m
    E13_2_learnprice_region_county0811_all_nodiffuse.m
    E14_1_unitmin_country_LRglobal.m
)

echo "========================================="
echo "Batch MATLAB run starting at $(date)"
echo "Mode: $MODE"
echo "Total scripts: ${#SCRIPTS[@]}"
echo "========================================="

# 打印当前目录
echo "Current directory: $(pwd)"

FAILED=()
for script in "${SCRIPTS[@]}"; do
    echo ""
    echo ">>> Starting: $script at $(date)"
    # matlab -batch "run('$script')"
    matlab -batch "eval(fileread('$script'))"
    exit_code=$?
    if [ $exit_code -eq 0 ]; then
        echo ">>> DONE: $script at $(date)"
    else
        echo ">>> FAILED (exit $exit_code): $script at $(date)"
        FAILED+=("$script")
    fi
done

echo ""
echo "========================================="
echo "All done at $(date)"
if [ ${#FAILED[@]} -gt 0 ]; then
    echo "Failed scripts (${#FAILED[@]}):"
    for f in "${FAILED[@]}"; do
        echo "  - $f"
    done
else
    echo "All scripts completed successfully!"
fi
echo "========================================="
