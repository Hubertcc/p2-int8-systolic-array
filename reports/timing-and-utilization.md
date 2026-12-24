# KV260 K26 timing and utilization at 100 MHz

Vivado 2026.2 build 6713330 targeted the `xck26-sfvc784-2LV-c` device with a 10.000 ns clock. Both configurations use the same systolic array RTL, with D = 4 and D = 8. These are synthesis, placement, and routing results for the target device. Timing covers the core and the specified reference interface inside the FPGA. Board-level integration and hardware measurements are separate steps.

## Synchronous interface with a shared clock

One BUFG drives the launch registers, the core, and the capture registers. Post-route checks cover launch-to-core, internal core, and core-to-capture paths. The only exclusions are paths between the outer test-harness ports and their boundary registers. The integrated system requires its own boundary constraints. Both designs had zero unrouted routable nets, routing errors, reported DRC violations, and unconstrained internal endpoints. TNS, THS, and failing endpoint counts were zero.

| Array | Routed WNS | Routed WHS | Core LUTs / FFs, synthesis → route | Routed LUTs / FFs with harness | DSP / BRAM |
| --- | ---: | ---: | --- | --- | --- |
| 4×4 | **+6.162 ns** | **+0.038 ns** | 1,676 / 1,052 → 1,674 / 1,052 | 1,674 / 1,165 | 0 / 0 |
| 8×8 | **+5.201 ns** | **+0.004 ns** | 6,686 / 4,142 → 6,681 / 4,142 | 6,681 / 4,319 | 0 / 0 |

In both configurations the worst setup path runs from the K register through the start/clear logic to a PE product register. Its routing delay is 2.890 ns for 4×4 and 3.934 ns for 8×8. The worst 8×8 hold path lies between adjacent accumulator bits in the same MAC, with 4 ps of slack. Recheck hold when scaling to 16×16 or integrating into the system. The readout multiplexer remains a significant 8×8 setup path in the core-only experiment. The synchronous harness also highlights clear-signal fanout.

| Synchronous interface | Timing | Utilization | Routing |
| --- | --- | --- | --- |
| 4×4 | [Synthesis](registered-4x4/synthesis_timing.rpt) · [Routed](registered-4x4/routed_timing.rpt) | [Synthesis](registered-4x4/synthesis_utilization.rpt) · [Routed](registered-4x4/routed_utilization.rpt) | [Status](registered-4x4/route_status.rpt) · [DRC](registered-4x4/routed_drc.rpt) |
| 8×8 | [Synthesis](registered-8x8/synthesis_timing.rpt) · [Routed](registered-8x8/routed_timing.rpt) | [Synthesis](registered-8x8/synthesis_utilization.rpt) · [Routed](registered-8x8/routed_utilization.rpt) | [Status](registered-8x8/route_status.rpt) · [DRC](registered-8x8/routed_drc.rpt) |

## Core-only out-of-context results

The core-only experiment set `HD.CLK_SRC=BUFGCE_X0Y48` to model an external global clock buffer. It used core port input max/min delays of +1.000/+0.200 ns and output max/min delays of +1.000/−0.200 ns. WNS is nonnegative in both configurations under these assumptions. Hold is limited by the difference between the ideal external clock and clock insertion delay inside the core. The reports are retained for use during integration.

| Array | Stage | WNS (ns) | WHS (ns) | LUTs | FFs | DSPs | BRAMs |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 4×4 | Synthesis | See report | See report | 1,661 | 1,084 | 0 | 0 |
| 4×4 | Routed | +3.994 | −1.411 | 1,658 | 1,084 | 0 | 0 |
| 8×8 | Synthesis | See report | See report | 6,672 | 4,238 | 0 | 0 |
| 8×8 | Routed | +3.346 | −1.687 | 6,667 | 4,238 | 0 | 0 |

The worst 4×4 setup path runs from `k_len[7]` through the start/clear logic to the reset of a PE forwarding register. Routing accounts for about 93% of its data-path delay. The worst 8×8 setup path runs from `read_index` through the multiplexer to `data_out[1]`. Routing accounts for about 82%. In both configurations the worst hold path runs from a B input to a boundary skew register. See the [interface hold analysis](interface-hold.md) for the first run without a clock buffer location.

| Core only | Timing | Utilization | Worst paths |
| --- | --- | --- | --- |
| 4×4 | [Synthesis](vivado-4x4/synthesis_timing.rpt) · [Routed](vivado-4x4/routed_timing.rpt) | [Synthesis](vivado-4x4/synthesis_utilization.rpt) · [Routed](vivado-4x4/routed_utilization.rpt) | [Setup](vivado-4x4/worst_setup_paths.rpt) · [Hold](vivado-4x4/worst_hold_paths.rpt) |
| 8×8 | [Synthesis](vivado-8x8/synthesis_timing.rpt) · [Routed](vivado-8x8/routed_timing.rpt) | [Synthesis](vivado-8x8/synthesis_utilization.rpt) · [Routed](vivado-8x8/routed_utilization.rpt) | [Setup](vivado-8x8/worst_setup_paths.rpt) · [Hold](vivado-8x8/worst_hold_paths.rpt) |

## Functional and performance checks

- The 4×4 regression passed 1,000 random cases and checked 16,000 output values.
- The 8×8 regression passed 1,000 random cases and checked 64,000 output values. Five additional directed cases covered the farthest corner, odd K, and output ordering. The master seed was 20261223.
- With K = 64 and the same 4×4 output, one PE took 1,071 cycles and 16 PEs took 87 cycles, a ratio of 12.31×. See [the cycle benchmark](benchmark.md) for the input and readout assumptions.

[Regression log](../verification-g67.txt) · [8×8 waveform](../waves/array8.vcd) · [Run instructions](../README.md)

The timing reports were reviewed using [AMD UG906 post-route signoff guidance](https://docs.amd.com/r/en-US/ug906-vivado-design-analysis/Verifying-Timing-Signoff).
