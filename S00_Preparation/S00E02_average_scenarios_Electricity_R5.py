"""
IPCC AR6 情景数据库电力数据处理脚本
功能：对相同Region、相同Scenario组（按split('-')[0]分组）的不同Model预测结果取平均值
"""

import pandas as pd
import numpy as np

# ── 1. 读取数据 ──────────────────────────────────────────────────────────────
df = pd.read_csv("/mnt/user-data/uploads/ar6_Electricity_R5.csv", skipfooter=1, engine="python")  # 跳过最后一行版权声明

print("原始数据形状：", df.shape)
print("列名：", df.columns.tolist())
print("\n各Region的值：")
print(df["Region"].unique())
print("\n各Scenario的值：")
print(df["Scenario"].unique())

# ── 2. 定义年份列（忽略2005年）──────────────────────────────────────────────
year_cols = ["2010", "2020", "2030", "2040", "2050", "2060", "2070", "2080", "2090", "2100"]

# 将年份列转换为数值型（空字符串/非数值 → NaN）
df[year_cols] = df[year_cols].apply(pd.to_numeric, errors="coerce")

# ── 3. 提取Scenario组（取'-'之前的部分）────────────────────────────────────
# 例如：SSP2-45 → SSP2，SSP2-Baseline → SSP2，SSP1-26 → SSP1
df["ScenarioGroup"] = df["Scenario"].str.split("-").str[0]

print("\n各ScenarioGroup的值：")
print(df["ScenarioGroup"].unique())

# ── 4. 按 Region + ScenarioGroup + Variable + Unit 分组，对年份列取均值 ─────
# 注意：不同Model对同一(Region, ScenarioGroup, Variable)的预测结果在此被平均
group_keys = ["Region", "ScenarioGroup", "Variable", "Unit"]

df_avg = (
    df.groupby(group_keys, sort=False)[year_cols].mean().reset_index()  # 对每组内所有Model的数值取均值（自动忽略NaN）
)

# ── 5. 统计每组参与平均的Model数量，方便核验 ─────────────────────────────
df_count = df.groupby(group_keys)["Model"].count().reset_index().rename(columns={"Model": "ModelCount"})

df_avg = df_avg.merge(df_count, on=group_keys, how="left")

print("\n平均后数据形状：", df_avg.shape)
print("\n各组参与平均的Model数量统计：")
print(df_avg[["Region", "ScenarioGroup", "ModelCount"]].drop_duplicates().to_string(index=False))

# ── 6. 重新排列列顺序，输出结果 ──────────────────────────────────────────────
output_cols = ["Region", "ScenarioGroup", "Variable", "Unit", "ModelCount"] + year_cols
df_avg = df_avg[output_cols]

# ── 7. 保存结果 ──────────────────────────────────────────────────────────────
output_path = "/mnt/user-data/outputs/ar6_Electricity_R5_averaged.csv"
df_avg.to_csv(output_path, index=False, float_format="%.6f")

print(f"\n✅ 结果已保存至：{output_path}")
print("\n结果预览（前10行）：")
print(df_avg.head(10).to_string(index=False))
