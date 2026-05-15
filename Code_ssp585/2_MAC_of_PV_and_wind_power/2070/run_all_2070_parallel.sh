#!/bin/bash
# 并行运行 2_MAC_of_PV_and_wind_power/2070/ 下所有 MATLAB 脚本
# 并行点：E4_1/E4_2/E4_3, E5_1/E5_2/E5_3, E12_1/E12_2/E12_3
# 用法: bash run_all_2070_parallel.sh [MODE] &> run_all_2070_parallel.log
#   MODE: original (默认) | lutcost | dp
#   original: 运行原始 E4/E12 脚本
#   lutcost:  运行查表+成本预计算加速版
#   dp:       运行查表+成本预计算+动态规划加速版

MODE="${1:-original}"

cd /data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp585/2_MAC_of_PV_and_wind_power/2070

SCRIPT_DIR=$(pwd)
LOG_DIR="${SCRIPT_DIR}/parallel_logs"
mkdir -p "$LOG_DIR"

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

FAILED=()

# 运行单个 MATLAB 脚本，带日志
run_matlab() {
    local script="$1"
    local logfile="$2"
    echo ">>> Starting: $script at $(date)" | tee -a "$logfile"
    matlab -batch "eval(fileread('${SCRIPT_DIR}/${script}'))" >> "$logfile" 2>&1
    local exit_code=$?
    if [ $exit_code -eq 0 ]; then
        echo ">>> DONE: $script at $(date)" | tee -a "$logfile"
    else
        echo ">>> FAILED (exit $exit_code): $script at $(date)" | tee -a "$logfile"
    fi
    return $exit_code
}

# 并行运行一组 MATLAB 脚本，等待全部完成后检查结果
# 用法: run_parallel "组名" 脚本1 脚本2 脚本3 ...
run_parallel() {
    local group_name="$1"
    shift
    local scripts=("$@")
    local pids=()

    echo ""
    echo "=== [PARALLEL] Starting group: $group_name at $(date) ==="

    for script in "${scripts[@]}"; do
        local logfile="${LOG_DIR}/${script%.m}.log"
        > "$logfile"  # 清空日志文件
        run_matlab "$script" "$logfile" &
        pids+=($!)
    done

    # 等待所有后台进程
    for i in "${!pids[@]}"; do
        wait "${pids[$i]}" || FAILED+=("${scripts[$i]}")
    done

    echo "=== [PARALLEL] Finished group: $group_name at $(date) ==="
}

echo "========================================="
echo "Parallel MATLAB run starting at $(date)"
echo "Mode: $MODE"
echo "Working directory: $SCRIPT_DIR"
echo "========================================="

# ---- 阶段 1: 顺序执行 E1-E3 ----
echo ""
echo "--- Phase 1: Sequential E1-E3 ---"
for script in \
    E1_provincial_mineral_distribution.m \
    E2_mineral_limitation_pro.m \
    E3_Carbonsink_cou.m; do
    logfile="${LOG_DIR}/${script%.m}.log"
    > "$logfile"
    run_matlab "$script" "$logfile" || FAILED+=("$script")
done

# ---- 阶段 2: 并行执行 E4_1/E4_2/E4_3 ----
run_parallel "E4" \
    E4_1_labatu_notransstorage_region_pv_country_LRglobal${SUFFIX}.m \
    E4_2_labatu_notransstorage_region_ons_country_LRglobal${SUFFIX}.m \
    E4_3_labatu_notransstorage_region_off_country_LRglobal${SUFFIX}.m

# ---- 阶段 3: 并行执行 E5_1/E5_2/E5_3 ----
# E5_* 也无交叉依赖，各 E5_i 只依赖对应的 E4_i 输出
run_parallel "E5" \
    E5_1_labatu_notransstorage_region_pv_country_LRglobal.m \
    E5_2_labatu_notransstorage_region_ons_country_LRglobal.m \
    E5_3_labatu_notransstorage_region_off_country_LRglobal.m

# ---- 阶段 4: 顺序执行 E6-E9 ----
echo ""
echo "--- Phase 4: Sequential E6-E9 ---"
for script in \
    E6_1_unitmin_country_LRglobal-2.m \
    E6_2_learnprice_region_county0811_all_nodiffuse.m \
    E7_1_unitmin_country_LRglobal.m \
    E7_2_learnprice_region_county0811_all_diffuse.m \
    E8_1_trans_capacity_and_cost.m \
    E8_2_trans_capacity_and_cost_mechanical.m \
    E8_3_countryy_IX.m \
    E9_1_marginalcost_0405_battery_UHV_STO_international.m \
    E9_2_marginalcost_0405_mechanical_UHV_STO_international.m \
    E9_3_compare_LCOE_UHV_STO_international.m; do
    logfile="${LOG_DIR}/${script%.m}.log"
    > "$logfile"
    run_matlab "$script" "$logfile" || FAILED+=("$script")
done

# ---- 阶段 5: 顺序执行 E10-E11 ----
echo ""
echo "--- Phase 5: Sequential E10-E11 ---"
for script in \
    E10_PUE.m \
    E11_index_MAC-more-than-200.m; do
    logfile="${LOG_DIR}/${script%.m}.log"
    > "$logfile"
    run_matlab "$script" "$logfile" || FAILED+=("$script")
done

# ---- 阶段 6: 并行执行 E12_1/E12_2/E12_3 ----
run_parallel "E12" \
    E12_1_labatu_notransstorage_region_pv_country_LRglobal${SUFFIX}.m \
    E12_2_labatu_notransstorage_region_ons_country_LRglobal${SUFFIX}.m \
    E12_3_labatu_notransstorage_region_off_country_LRglobal${SUFFIX}.m

# ---- 阶段 7: 顺序执行 E13-E14 ----
echo ""
echo "--- Phase 7: Sequential E13-E14 ---"
for script in \
    E13_1_unitmin_country_LRglobal-2.m \
    E13_2_learnprice_region_county0811_all_nodiffuse.m \
    E14_1_unitmin_country_LRglobal.m; do
    logfile="${LOG_DIR}/${script%.m}.log"
    > "$logfile"
    run_matlab "$script" "$logfile" || FAILED+=("$script")
done

echo ""
echo "========================================="
echo "All done at $(date)"
echo "Mode: $MODE"
if [ ${#FAILED[@]} -gt 0 ]; then
    echo "Failed scripts (${#FAILED[@]}):"
    for f in "${FAILED[@]}"; do
        echo "  - $f (log: ${LOG_DIR}/${f%.m}.log)"
    fi
else
    echo "All scripts completed successfully!"
fi
echo "========================================="
