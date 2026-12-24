# Single-PE vs. 16-PE cycle benchmark at K = 64

Both configurations use the same A (4×64) and B (64×4), the same two-stage MAC, uninterrupted input, and a readout of at most one INT32 value per cycle. The Icarus Verilog 13.0 benchmark counts cycles from the first input handshake through the final output handshake, including both endpoints. All 16 results in each configuration matched the integer reference. See [the benchmark testbench](../sim/tb_benchmark.sv).

| Configuration | Work | Input cycles | Drain cycles | Readout cycles | Starts between outputs | Total cycles |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Single PE | 1,024 MACs | 1,024 | 16 | 16 | 15 | **1,071** |
| 16 PEs (4×4) | 1,024 MACs | 64 | 7 | 16 | 0 | **87** |

The measured speedup in cycles is 1,071 ÷ 87 = **12.31×**. The single PE uses the same controller with D = 1 and computes the 16 outputs in row-major order. Each output takes 64 input cycles, one drain cycle, and one readout cycle. A start cycle separates outputs. Each 4×4 input beat carries one column of A and one row of B, four INT8 values each. Forwarding among the PEs enables operand reuse. The single PE accepts two INT8 operands per input cycle and the 4×4 array accepts eight. Both configurations produce the same number of outputs at the same readout bandwidth. Timing covers the core interface and excludes off-chip transfers.

At 100 MHz, the measured RTL cycle counts correspond to 10.71 μs for one PE and 0.87 μs for the 4×4 array. The 4×4 array delivers about 2.35 effective GOPS at a theoretical peak of 3.20 GOPS, or about 73.6% utilization, counting each MAC as two operations. The 8×8 tile completes 4,096 MACs in 143 cycles at K = 64 without stalls. At 100 MHz this corresponds to 5.73 effective GOPS and about 44.8% utilization. Readout consumes 64 of those cycles because the larger tile produces more results.
