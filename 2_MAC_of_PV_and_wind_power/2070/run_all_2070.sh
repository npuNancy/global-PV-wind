#!/bin/bash
# 按顺序运行 2_MAC_of_PV_and_wind_power/2070/ 下所有 MATLAB 脚本
# 用法: bash run_all_2070.sh &> run_all_2070.log 

set -e  # 遇到错误时退出

cd /data4/yanxiaokai/project_energy_climate/global-PV-wind/2_MAC_of_PV_and_wind_power/2070

# 定义运行顺序
SCRIPTS=(
    # E1_provincial_mineral_distribution.m
    # E2_mineral_limitation_pro.m
    # E3_Carbonsink_cou.m
    # E4_1_labatu_notransstorage_region_pv_country_LRglobal.m
    # E4_2_labatu_notransstorage_region_ons_country_LRglobal.m
    # E4_3_labatu_notransstorage_region_off_country_LRglobal.m
    # E5_1_labatu_notransstorage_region_pv_country_LRglobal.m
    # E5_2_labatu_notransstorage_region_ons_country_LRglobal.m
    # E5_3_labatu_notransstorage_region_off_country_LRglobal.m
    # E6_1_unitmin_country_LRglobal-2.m
    # E6_2_learnprice_region_county0811_all_nodiffuse.m
    # E7_1_unitmin_country_LRglobal.m
    # E7_2_learnprice_region_county0811_all_diffuse.m
    # E8_1_trans_capacity_and_cost.m
    # E8_2_trans_capacity_and_cost_mechanical.m
    # E8_3_countryy_IX.m
    # E9_1_marginalcost_0405_battery_UHV_STO_international.m
    # E9_2_marginalcost_0405_mechanical_UHV_STO_international.m
    # E9_3_compare_LCOE_UHV_STO_international.m
    # E10_PUE.m
    # E11_index_MAC-more-than-200.m
    # E12_1_labatu_notransstorage_region_pv_country_LRglobal.m
    # E12_2_labatu_notransstorage_region_ons_country_LRglobal.m
    # E12_3_labatu_notransstorage_region_off_country_LRglobal.m
    # E13_1_unitmin_country_LRglobal-2.m
    # E13_2_learnprice_region_county0811_all_nodiffuse.m
    # E14_1_unitmin_country_LRglobal.m
    # E14_2_learnprice_region_county0811_all_diffuse.m
    E15_1_trans_capacity_and_cost.m
    E15_2_trans_capacity_and_cost_mechanical.m
    E16_countryy_IX.m
    E17_1_marginalcost_0405_battery_UHV_STO_international.m
    E17_2_marginalcost_0405_mechanical_UHV_STO_international.m
    E18_compare_LCOE_UHV_STO_international.m
    E19_1_marginalcost_0405_battery_UHV_STO_international.m
    E19_2_marginalcost_0405_mechanical_UHV_STO_international.m
    E20_1_etrans_1000_2_nodomUHV0822.m
    E20_2_etrans_1000_2_nodomUHVsto0822.m
    E20_3_etrans_1000_2_nointerUHV.m
    E20_4_etrans_1000_2_nointerUHV0822.m
    E20_5_etrans_1000_2_nointerUHVsto0822.m
    'E20_6_etrans_1000_2_nosto0822_没有国际运输附带的sto.m'
    E20_7_etrans_1000_2_nosto0822.m
    E20_8_etrans_1000_2_noUHV0822.m
    E20_9_etrans_1000_2_noUHVsto0822.m
    E20_10_etrans_1000_2_去掉部分洲之间的UHV.m
    E20_11_etrans_1000_2.m
    E21_1_MAC_no替换电厂_nodomUHV_nosto.m
    E21_2_MAC_no替换电厂_nodomUHV.m
    E21_3_MAC_no替换电厂_nointerUHV_noSto_noUHV.m
    E21_4_MAC_no替换电厂_nointerUHV_noSto.m
    E21_5_MAC_no替换电厂_nointerUHV_noUHV.m
    E21_6_MAC_no替换电厂_nointerUHV.m
    E21_7_MAC_no替换电厂_nosto.m
    E21_8_MAC_no替换电厂.m
    E22_compare_LCOE.m
    E23_MAC2060_UHV_STO_international_withUHVcost_sameEPEF_2070.m
    E24_1__etrans_lant_clearsomeUHV.m
    E24_2__etrans_lant.m
    E24_3_etrans_lant2.m
    E24_4_etrans_lant-nodomUHV.m
    E24_5__etrans_lant-nodomUHV_nosto.m
    E24_6__etrans_lant-nodomUHVinterUHV.m
    E24_7__etrans_lant-nosto.m
    E25_mineral_limit.m
    E26_1_learnprice_region_county0811_all_diffuse.m
    E26_2_learnprice_region_county0811_all_nodiffuse.m
    E27_1_MAC_no替换电厂_nointerUHV_noSto_noUHV.m
    E27_2_MAC_no替换电厂_nointerUHV_noSto.m
    E27_3_MAC_no替换电厂_nointerUHV.m
    E27_4_MAC_no替换电厂_nodomUHV_nosto.m
    E27_5_MAC_no替换电厂_nodomUHV.m
    E27_6_MAC_no替换电厂_nointerUHV_noUHV.m
    E27_7_MAC_no替换电厂_nosto.m
    E27_8_MAC_no替换电厂.m
    E28_compare_LCOE.m
    E29_1_MAC2060_UHV_STO_international_withUHVcost_sameEPEF_2020to40.m
    E29_2_MAC2060_UHV_STO_international_withUHVcost_sameEPEF_2045.m
    E29_3_MAC2060_UHV_STO_international_withUHVcost_sameEPEF_2050.m
    E29_4_MAC2060_UHV_STO_international_withUHVcost_sameEPEF_2055.m
    E29_5_MAC2060_UHV_STO_international_withUHVcost_sameEPEF_2060.m
    E29_6_MAC2060_UHV_STO_international_withUHVcost_sameEPEF_2065.m
    E29_7_MAC2060_UHV_STO_international_withUHVcost_sameEPEF_2070.m
    E30_mineral_limit_xz.m
    E31_etrans_lant_xz2.m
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
