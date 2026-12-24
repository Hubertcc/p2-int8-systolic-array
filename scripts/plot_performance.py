"""Plot peak versus cycle-derived throughput from a CSV of measured cases."""
import csv
import sys
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

source = Path(sys.argv[1])
with source.open(encoding="utf-8", newline="") as handle:
    rows = list(csv.DictReader(handle))

fig, (peak_axis, effective_axis) = plt.subplots(1, 2, figsize=(10, 3.6), sharey=True)
fig.patch.set_facecolor("#f5f8fb")
labels = [f'{r["array"]}  |  {r["clock_mhz"]} MHz' for r in rows]
for axis, key, title, color in [
    (peak_axis, "peak_gops", "Peak throughput", "#5a7597"),
    (effective_axis, "effective_gops", "Effective throughput", "#087f75"),
]:
    values = [float(r[key]) for r in rows]
    bars = axis.barh(labels, values, height=0.55, color=color)
    axis.set_facecolor("#f5f8fb")
    axis.set_xlim(0, max(values)*1.28)
    axis.set_title(title, loc="left", fontsize=12, fontweight="bold")
    axis.set_xlabel("GOPS")
    axis.grid(axis="x", color="#dee6ef")
    axis.set_axisbelow(True)
    axis.spines[["top","right","left","bottom"]].set_visible(False)
    axis.tick_params(length=0, labelcolor="#263847")
    axis.bar_label(bars, fmt="%.2f", padding=5, color="#263847")
peak_axis.invert_yaxis()
fig.suptitle("INT8 systolic array  |  K = 64", x=0.115, ha="left",
             fontsize=15, fontweight="bold")
fig.text(0.115, 0.025, "Effective rate uses RTL task cycles at the listed clock, including serial readout.",
         color="#40556b", fontsize=9)
fig.tight_layout(rect=[0.03,0.08,1,0.87])
fig.savefig(source.with_suffix(".png"), dpi=180, bbox_inches="tight")
