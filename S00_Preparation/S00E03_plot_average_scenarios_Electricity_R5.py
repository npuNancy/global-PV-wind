"""
IPCC AR6 电力需求预测 — 分组堆叠柱状图
每个年份3组（SSP1/SSP2/SSP5），每组按R5五区域堆叠
"""

import pandas as pd
import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
import numpy as np

# ── 1. 读取数据 ──────────────────────────────────────────────────────────────
df = pd.read_csv("output/ar6_Electricity_R5_averaged.csv")

years = ["2010", "2020", "2030", "2040", "2050", "2060", "2070", "2080", "2090", "2100"]
scenarios = ["SSP1", "SSP2", "SSP5"]

# R5 区域定义（简化显示名称）
region_map = {
    "OECD90 and EU (and EU candidate) countries": "OECD90+EU",
    "Countries from the Reforming Economies of the Former Soviet Union": "REF",
    "Asian countries except Japan": "ASIA",
    "Countries of the Middle East and Africa": "MAF",
    "Latin American countries": "LAM",
}
regions = list(region_map.keys())
region_labels = list(region_map.values())

# ── 2. 配色方案（每个区域一种颜色）────────────────────────────────────────
region_colors = {
    "OECD90+EU": "#2166AC",  # 深蓝
    "REF": "#74ADD1",  # 浅蓝
    "ASIA": "#D73027",  # 红
    "MAF": "#F46D43",  # 橙
    "LAM": "#4DAC26",  # 绿
}

# SSP 组间距设置
n_years = len(years)
n_ssp = len(scenarios)
bar_width = 0.22  # 单柱宽度
group_gap = 0.08  # SSP组内间距
year_gap = 1.0  # 年份组间距（x轴单位）

# 每个年份组内，3个SSP的x偏移
ssp_offsets = np.array([-1, 0, 1]) * (bar_width + group_gap / 2)

# x 轴：每个年份的基准位置
x_base = np.arange(n_years) * year_gap

# ── 3. 绘图 ──────────────────────────────────────────────────────────────────
fig, ax = plt.subplots(figsize=(18, 7))
fig.patch.set_facecolor("#F8F9FA")
ax.set_facecolor("#F8F9FA")

# SSP 各柱子的底部累积值（用于堆叠）
bottoms = {ssp: np.zeros(n_years) for ssp in scenarios}

# 逐区域堆叠绘制
for region in regions:
    label = region_map[region]
    color = region_colors[label]

    for si, ssp in enumerate(scenarios):
        # 取该Region+SSP组合的各年数值
        row = df[(df["Region"] == region) & (df["ScenarioGroup"] == ssp)]
        values = row[years].values.flatten() if len(row) > 0 else np.zeros(n_years)

        x_pos = x_base + ssp_offsets[si]

        ax.bar(
            x_pos,
            values,
            width=bar_width,
            bottom=bottoms[ssp],
            color=color,
            edgecolor="white",
            linewidth=0.4,
            zorder=3,
        )
        bottoms[ssp] += values

# ── 4. SSP 标签（每组柱下方）────────────────────────────────────────────────
ssp_colors = {"SSP1": "#555", "SSP2": "#555", "SSP5": "#555"}
for si, ssp in enumerate(scenarios):
    for xi, xb in enumerate(x_base):
        ax.text(
            xb + ssp_offsets[si],
            -4,
            ssp,
            ha="center",
            va="top",
            fontsize=6.5,
            color="#444",
            rotation=90,
        )

# ── 5. 坐标轴与网格 ───────────────────────────────────────────────────────
ax.set_xticks(x_base)
ax.set_xticklabels(years, fontsize=11)
ax.set_xlim(x_base[0] - 0.55, x_base[-1] + 0.55)
ax.set_xlabel("Year", fontsize=12, labelpad=8)

ax.set_ylabel("Secondary Energy | Electricity (EJ/yr)", fontsize=12, labelpad=8)
ax.set_ylim(-18, 500)

ax.yaxis.grid(True, linestyle="--", linewidth=0.6, alpha=0.7, zorder=0)
ax.set_axisbelow(True)
ax.spines[["top", "right"]].set_visible(False)

# ── 6. 双图例：区域 + SSP ────────────────────────────────────────────────
# 区域图例
region_patches = [mpatches.Patch(color=region_colors[lbl], label=lbl) for lbl in region_labels]
legend1 = ax.legend(
    handles=region_patches,
    title="R5 Region",
    title_fontsize=10,
    fontsize=9,
    loc="upper left",
    framealpha=0.85,
    edgecolor="#ccc",
)
ax.add_artist(legend1)

# SSP 图例（用不同深浅灰色方块示意分组）
ssp_demo_colors = {"SSP1": "#AAAAAA", "SSP2": "#777777", "SSP5": "#444444"}
ssp_patches = [mpatches.Patch(facecolor=ssp_demo_colors[s], edgecolor="#999", label=s) for s in scenarios]
ax.legend(
    handles=ssp_patches,
    title="Scenario",
    title_fontsize=10,
    fontsize=9,
    loc="upper center",
    framealpha=0.85,
    edgecolor="#ccc",
    ncol=3,
)

# ── 7. 标题 ──────────────────────────────────────────────────────────────────
ax.set_title(
    "Global Electricity Demand by R5 Region and Scenario\n" "IPCC AR6 Scenario Database (Multi-Model Mean)",
    fontsize=13,
    fontweight="bold",
    pad=14,
)

plt.tight_layout()
out_path = "output/ar6_electricity_grouped_stacked.png"
plt.savefig(out_path, dpi=150, bbox_inches="tight")
print(f"图像已保存至：{out_path}")
plt.close()
