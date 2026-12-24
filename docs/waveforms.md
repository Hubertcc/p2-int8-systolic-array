# Waveform guide

Open the VCD files in GTKWave. The preview below comes from the saved [4×4 VCD](../waves/array4.vcd) and shows directed case `case_id=4` with K = 5. The first input is accepted on the first rising edge with both `valid` and `ready_in` high. The final high cycle of `any_commit` marks the last PE writeback. Output readout begins after that writeback.

![4×4 waveform preview](array4-waveform.png)

| Waveform | Suggested signals | What to look for |
| --- | --- | --- |
| [Single PE](../waves/pe.vcd) | `a`, `b`, `dut.u_mac.product`, `pending`, `commit`, `acc` | −128 × −128 writes 16,384 to the accumulator on the next rising edge. |
| [2×2](../waves/tile2.vcd) | `valid`, `ready_in`, `dut.c00` through `dut.c11`, `data_out`, `done` | For K = 3, the results are −44, 8, 83, 10. An input bubble still allows the in-flight k = 0 operands to reach the bottom-right PE. |
| [4×4](../waves/array4.vcd) | `case_id`, `valid`, `ready_in`, `dut.commit`, `valid_out`, `ready_out`, `data_out`, `done` | Zoom into the input bubbles and the periods where `valid_out` stays high while `ready_out` is low in case 4. |
| [8×8](../waves/array8.vcd) · [16×16](../waves/array16.vcd) | Same signals. Case `case_id=3` has K = 64. | The first input handshake through the final output handshake takes 143 and 351 cycles respectively, counting both endpoint cycles. |

An input or output transfers on a rising edge only when valid and ready are both high for that direction. After the final output handshake, the register update asserts `done` for one cycle.
