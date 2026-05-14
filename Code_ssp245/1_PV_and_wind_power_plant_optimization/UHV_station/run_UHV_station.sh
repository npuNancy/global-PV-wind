#!/bin/bash
# 按顺序运行 Code_ssp245/1_PV_and_wind_power_plant_optimization/UHV_station 下所有 MATLAB 脚本
# 用法: bash run_UHV_station.sh &> UHV_station.log 

set -e  # 遇到错误时退出

cd /data4/yanxiaokai/project_energy_climate/global-PV-wind/Code_ssp245/1_PV_and_wind_power_plant_optimization/UHV_station

# 定义运行顺序
SCRIPTS=(
    S0E1_UHV_station0722.m
    S0E2_position_substation_2_CN0723.m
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
    matlab -batch "run('$script')"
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
