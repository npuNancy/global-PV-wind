#!/bin/bash
# 按顺序运行 2_MAC_of_PV_and_wind_power/2070/ 下所有 MATLAB 脚本
# 用法: bash run_all_2070.sh &> run_all_2070.log 

set -e  # 遇到错误时退出

cd /data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/2_MAC_of_PV_and_wind_power/2070

# 定义运行顺序
SCRIPTS=(
    E1_provincial_mineral_distribution.m
    E2_mineral_limitation_pro.m
    E3_Carbonsink_cou.m
    E4_1_labatu_notransstorage_region_pv_country_LRglobal.m
    E4_2_labatu_notransstorage_region_ons_country_LRglobal.m
    E4_3_labatu_notransstorage_region_off_country_LRglobal.m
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
    E12_1_labatu_notransstorage_region_pv_country_LRglobal.m
    E12_2_labatu_notransstorage_region_ons_country_LRglobal.m
    E12_3_labatu_notransstorage_region_off_country_LRglobal.m
    E13_1_unitmin_country_LRglobal-2.m
    E13_2_learnprice_region_county0811_all_nodiffuse.m
    E14_1_unitmin_country_LRglobal.m
)

echo "========================================="
echo "Batch MATLAB run starting at $(date)"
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
