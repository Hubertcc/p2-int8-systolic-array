"""Preview the stored 4x4 VCD's K=5 case with input and output stalls."""
from pathlib import Path
import re

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

root = Path(__file__).resolve().parents[1]
signals = ("case_id", "clk", "valid", "ready_in", "any_commit", "valid_out", "ready_out", "done")
events = {name: [] for name in signals}
codes, scope = {}, []
time = 0
with (root/"waves/array4.vcd").open(encoding="ascii") as stream:
    for line in stream:
        words = line.split()
        if not words:
            continue
        if words[0] == "$scope":
            scope.append(words[2])
        elif words[0] == "$upscope":
            scope.pop()
        elif words[0] == "$var" and len(scope) == 1 and words[4] in events:
            codes[words[3]] = words[4]
        elif words[0] == "$var" and scope == ["tb_array", "dut"] and words[4] == "commit":
            codes[words[3]] = "any_commit"
        elif line.startswith("#"):
            time = int(line[1:])
        elif line[0] in "01xXzZb":
            parts = (line[1:].split() if line[0] == "b" else
                     (line[0], line[1:].strip()))
            if len(parts) == 2 and parts[1] in codes and re.fullmatch("[01]+",parts[0]):
                name = codes[parts[1]]
                value = int(parts[0],2)
                events[name].append((time,int(value != 0) if name == "any_commit" else value))

begin = next(t for t,v in events["case_id"] if v==4)
end = next(t for t,v in events["done"] if t>begin and v==1)+10000
fig, axes = plt.subplots(len(signals)-1,1,figsize=(11,5.2),sharex=True)
fig.patch.set_facecolor("#f3f7fc")
for axis,name in zip(axes,signals[1:]):
    prior = [v for t,v in events[name] if t<=begin][-1]
    series = [(begin-5000,prior)] + [(t,v) for t,v in events[name] if begin<t<=end]
    series.append((end,series[-1][1]))
    axis.set_facecolor("#f3f7fc")
    axis.step([(t-begin)/1000 for t,v in series], [v for t,v in series],
              where="post",lw=1.55,color="#2859a4" if name in ("clk","valid","ready_in") else "#087d73")
    axis.set_ylim(-.22,1.22)
    axis.set_yticks([])
    axis.set_ylabel(name,rotation=0,ha="right",va="center",labelpad=12,family="monospace")
    axis.spines[:].set_visible(False)
    axis.grid(axis="x",color="#dce5ee",lw=.7)
axes[-1].set_xlabel("Time from start of stored case 4 (ns)")
fig.suptitle("4×4 array | K = 5 with input bubbles and output backpressure",x=.15,ha="left",
             fontsize=14,fontweight="bold")
fig.tight_layout(rect=(0,0,1,.92))
fig.savefig(root/"docs/array4-waveform.png",dpi=160,bbox_inches="tight")
