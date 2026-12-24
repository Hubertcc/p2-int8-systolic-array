# 波形閱讀指南

可用 GTKWave 開啟 VCD。預覽圖直接擷取已保存的 [4×4 VCD](../waves/array4.vcd)，範圍為測試台 `case_id=4` 的 K＝5 定向案例。第一筆輸入出現在 `valid` 與 `ready_in` 首次同為 1 的上升沿。`any_commit` 的最後一個高週期標出陣列最後一次寫回，之後才開始送出結果。

![4×4 waveform preview](array4-waveform.png)

| 波形 | 建議訊號 | 觀察重點 |
| --- | --- | --- |
| [單 PE](../waves/pe.vcd) | `a`、`b`、`dut.u_mac.product`、`pending`、`commit`、`acc` | −128×−128 在下一個上升沿寫入 16,384。 |
| [2×2](../waves/tile2.vcd) | `valid`、`ready_in`、`dut.c00` 至 `dut.c11`、`data_out`、`done` | K＝3 結果依序為 −44、8、83、10。有空拍時右下角仍接收已在途的 k＝0。 |
| [4×4](../waves/array4.vcd) | `case_id`、`valid`、`ready_in`、`dut.commit`、`valid_out`、`ready_out`、`data_out`、`done` | 放大 case 4 的 input bubble，及 valid_out 高但 ready_out 低的區段。 |
| [8×8](../waves/array8.vcd) · [16×16](../waves/array16.vcd) | 同上，`case_id=3` 是 K＝64 | 第一個輸入握手到最後輸出握手，含首尾分別為 143 與 351 拍。 |

輸入或輸出只能在該方向的 valid 與 ready 同時有效的上升沿成交。最後一筆輸出成交後，done 在暫存器更新時升高，維持一拍。
