# INT8 Systolic Array Accelerator

A parameterized, output-stationary matrix multiplication core in SystemVerilog. A operands move east, B operands move south, and each processing element (PE) holds a signed INT32 partial sum. The 16×16 configuration uses **256 PEs**, met **200 MHz** in Vivado post-route analysis for AMD Kria KV260, and passed **10,000 randomized matrix tests**.

| Array | PEs | Random tests / outputs checked | Clock | Routed WNS / WHS | Core LUTs / FFs |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4×4 | 16 | 1,000 / 16,000 | 100 MHz | +6.162 / +0.038 ns | 1,674 / 1,052 |
| 8×8 | 64 | 1,000 / 64,000 | 100 MHz | +5.201 / +0.004 ns | 6,681 / 4,142 |
| 16×16 | 256 | 10,000 / 2,560,000 | 200 MHz | +0.259 / +0.015 ns | 26,527 / 16,497 |

All three configurations passed without a mismatch and used zero DSPs and BRAMs. Timing and hierarchical utilization come from Vivado 2026.2 on the K26 device (`xck26-sfvc784-2LV-c`), with a shared BUFG and synchronous boundary registers. The results cover the synchronous interface inside the FPGA. Board integration and system I/O timing require separate validation.

## Architecture

![4×4 output-stationary array with skewed A and B lanes](docs/array.svg)

The [array RTL](rtl/systolic_array.sv) computes `A[D×K] × B[K×D]` for D = 4, 8, or 16 and K = 1–256. Each input handshake accepts one column of A and one row of B. Row i and column j delay their operands by i and j cycles respectively, so operands with the same k meet at PE(i,j). Lane 0 occupies the least significant eight bits of each input bus.

![PE operand forwarding and two-stage signed accumulation](docs/pe.svg)

The [PE and MAC RTL](rtl/pe.sv) latches a signed INT16 product at edge n. At edge n + 1 it sign-extends the product, writes the INT32 accumulator, and asserts `commit`. The two-stage MAC can accept one operand pair per cycle. Accumulator overflow wraps in two's complement and sets a sticky PE flag until clear. A zero-initialized INT8 dot product cannot overflow INT32 within the supported K range.

| Phase | Interface contract |
| --- | --- |
| Start | While idle, accept `start` with a legal `k_len`. The active-high synchronous `rst` aborts an in-flight task. |
| Feed | Accept one vector pair when `valid` and `ready_in` are high on the same edge. Input bubbles do not increment k. |
| Drain | Wait 2D − 1 cycles after the final input so the bottom-right PE can finish writing back. |
| Readout | Send one INT32 value per accepted cycle in row-major order. Hold the current value during backpressure. Assert `done` for one cycle after the last handshake. |

## Verification and waveforms

The [Python integer reference](golden.py) is cross-checked against widened NumPy arithmetic. The [vector generator](array_vectors.py) uses a fixed master seed of 20261223 and a case ID. The [SystemVerilog testbench](sim/tb_array.sv) checks PE commits cycle by cycle, output handshakes, and completion timing. Directed cases cover K boundaries, input bubbles, backpressure, and reset during a task.

![4×4 waveform showing input bubbles and output backpressure](docs/array4-waveform.png)

This preview comes from the stored 4×4, K = 5 waveform. The output holds when `valid_out=1` and `ready_out=0`. Open the original VCDs in GTKWave. [Single PE](waves/pe.vcd) · [2×2 example](waves/tile2.vcd) · [4×4](waves/array4.vcd) · [8×8](waves/array8.vcd) · [16×16](waves/array16.vcd)

[4×4 and 8×8 regression log](verification-g8-small.txt) · [16×16 regression and vector hashes](verification-g8-xsim.txt) · [Waveform guide](docs/waveforms.md)

## Performance and Vivado results

![Peak and effective GOPS for three array sizes at K = 64](reports/scaling-k64.png)

With K = 64 and no stalls, RTL simulation measured 87, 143, and 351 cycles for 4×4, 8×8, and 16×16. At 200 MHz, the 16×16 result corresponds to **1.755 μs** and **18.67 effective GOPS**, with a theoretical peak of **102.40 GOPS**. Serial readout accounts for 256 of the 351 cycles. For the same 4×4 output and 1,024 MACs, a single PE used 1,071 cycles and the 16-PE array used 87 cycles, a **12.31× cycle reduction**. These figures use RTL handshakes at the core boundary and exclude off-chip transfers.

[Performance CSV](reports/scaling-k64.csv) · [Single-PE comparison methodology](reports/benchmark.md) · [4×4 and 8×8 timing and resources](reports/timing-and-utilization.md) · [16×16 timing and resources](reports/g8-g9.md)

[200 MHz timing summary](reports/registered-16x16-5ns/routed_timing.rpt) · [200 MHz utilization](reports/registered-16x16-5ns/routed_utilization.rpt) · [Worst setup path](reports/registered-16x16-5ns/worst_setup_paths.rpt)

## Run the project

Install Python, NumPy, Icarus Verilog 13.0, Vivado 2026.2, and K26 device support. Put Icarus on PATH or use the existing Windows user-directory installation handled by the scripts. Set `$VivadoBin` to your installation path.

```powershell
$VivadoBin = 'D:\AMD\2026.2\Vivado\bin'
python run.py
python run_g8.py --xsim-bin "$VivadoBin"

foreach ($size in 4,8,16) {
    & "$VivadoBin\vivado.bat" -mode batch -source scripts/registered_timing.tcl -tclargs $size 10
}
& "$VivadoBin\vivado.bat" -mode batch -source scripts/registered_timing.tcl -tclargs 16 5
```

`run.py` checks the PE, 2×2, 4×4, 8×8, and cycle benchmark. `run_g8.py` runs the 16×16 regression in 20 batches. Test outputs go to `build/`. Vivado reports go to `reports/registered-*/`. Plotting scripts read the saved CSV and VCD files.

[Evidence index and review scope](docs/evidence.md)
