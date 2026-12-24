# Portfolio evidence index

| Deliverable | Evidence |
| --- | --- |
| RTL and constraints | [PE and MAC](../rtl/pe.sv) · [Array](../rtl/systolic_array.sv) · [Synchronous timing harness](../scripts/timing_harness.sv) · [Timing script](../scripts/registered_timing.tcl) |
| Architecture diagrams | [PE](pe.svg) · [Array](array.svg) · [Drawing script](../scripts/draw_architecture.py) |
| Python verification | [Reference model](../golden.py) · [4×4 and 8×8 entry point](../run.py) · [16×16 entry point](../run_g8.py) · [20-batch results and source SHA-256 hashes](../verification-g8-xsim.txt) |
| Simulation waveforms | [VCDs and viewing guide](waveforms.md) · [VCD preview script](../scripts/plot_waveform.py) |
| Performance comparison | [Chart](../reports/scaling-k64.png) · [Source CSV](../reports/scaling-k64.csv) · [Benchmark methodology](../reports/benchmark.md) |
| Vivado reports | [4×4 and 8×8](../reports/timing-and-utilization.md) · [16×16](../reports/g8-g9.md) · [200 MHz routed timing](../reports/registered-16x16-5ns/routed_timing.rpt) · [200 MHz routed utilization](../reports/registered-16x16-5ns/routed_utilization.rpt) |

The portfolio review checked file completeness, links, figures, and consistency with the saved simulation and Vivado results. Functional checks, cycle counts, and timing values come from the recorded G5–G9 runs. The portfolio review did not include a new clean-directory rerun.

Published reports and logs use generic placeholders for local host names and absolute paths. Timing values, endpoint names, RTL, test programs, and waveform data are preserved. [The evidence manifest](../EVIDENCE-MANIFEST.tsv) records the source bundle hashes, current published hashes, and metadata redaction status. The English documentation revision updates the published hashes for translated files.

## Retrieve a single random case

This example retrieves 16×16 case ID 42 from master seed 20261223. Run it from the repository root with Icarus `iverilog` and `vvp` on PATH. The expected result includes `PASS array cases=1 outputs=256` and exit code 0.

```powershell
New-Item -ItemType Directory -Force build | Out-Null
python -c "from pathlib import Path; from array_vectors import write_cases; write_cases(Path('build/case42.txt'),1,16,start=42)"
iverilog -g2012 -s tb_array -Ptb_array.D=16 -o build/one-case.vvp rtl/pe.sv rtl/systolic_array.sv sim/tb_array.sv
vvp build/one-case.vvp +vectors=build/case42.txt
```

The full 16×16 log records runtime, output count, starting case ID, and vector hash for each 500-case batch. Runtime varies with the host and the level of parallelism.
