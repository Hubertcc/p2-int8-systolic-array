# KV260 K26 100 MHz 時序與資源報告

Vivado 2026.2 build 6713330，器件 `xck26-sfvc784-2LV-c`，週期 10.000 ns。使用同一份 systolic_array RTL 分別設定 D＝4、8。結果來自該器件的實際 Vivado 綜合、佈局與繞線。時序範圍為 FPGA 內的核心與指定參考介面，板卡整合與實機量測另行驗收。

## 共用時鐘的同步介面驗收

同一個 BUFG 驅動上下游暫存器與核心，實際佈線後檢查發送暫存器至核心、核心內部及核心至接收暫存器。只有測試外殼最外層 I/O 到邊界暫存器的路徑排除，實際整合時需為系統邊界配置相應約束。兩版所有可繞線網路均完成繞線，路由錯誤、DRC 檢查結果及未約束內部端點皆為 0。TNS、THS 和失敗端點皆為 0。

| 陣列 | 佈線後 WNS | 佈線後 WHS | 核心 LUT／FF 綜合 → 佈線 | 含外殼 LUT／FF 佈線 | DSP／BRAM |
| --- | ---: | ---: | --- | --- | --- |
| 4×4 | **+6.162 ns** | **+0.038 ns** | 1,676／1,052 → 1,674／1,052 | 1,674／1,165 | 0／0 |
| 8×8 | **+5.201 ns** | **+0.004 ns** | 6,686／4,142 → 6,681／4,142 | 6,681／4,319 | 0／0 |

兩版最差 setup 均從 K 暫存器經啟動清除到 PE 的乘積暫存器，4×4 與 8×8 的繞線延遲分別為 2.890 ns、3.934 ns。8×8 最差 hold 位於同一 MAC 的相鄰累加位元，只餘 4 ps。擴到 16×16 或整合系統時需重新驗證。純核心模型中讀出多工器仍是 8×8 的主要 setup 路徑，可與同步介面的清除扇出一同觀察。

| 同步介面 | Timing | Utilization | 繞線 |
| --- | --- | --- | --- |
| 4×4 | [綜合](registered-4x4/synthesis_timing.rpt) · [佈線](registered-4x4/routed_timing.rpt) | [綜合](registered-4x4/synthesis_utilization.rpt) · [佈線](registered-4x4/routed_utilization.rpt) | [狀態](registered-4x4/route_status.rpt) · [DRC](registered-4x4/routed_drc.rpt) |
| 8×8 | [綜合](registered-8x8/synthesis_timing.rpt) · [佈線](registered-8x8/routed_timing.rpt) | [綜合](registered-8x8/synthesis_utilization.rpt) · [佈線](registered-8x8/routed_utilization.rpt) | [狀態](registered-8x8/route_status.rpt) · [DRC](registered-8x8/routed_drc.rpt) |

## 純核心 OOC

使用 `HD.CLK_SRC=BUFGCE_X0Y48` 模擬外部全域時鐘緩衝器。在核心邊界分別設定輸入 max/min +1.000/+0.200 ns、輸出 max/min +1.000/−0.200 ns。這組假設下兩版 WNS 均 ≥ 0，hold 受理想外部時鐘與核心內部時鐘插入延遲不同所限。保留完整報告供上層整合核對。

| 陣列 | 階段 | WNS ns | WHS ns | LUT | FF | DSP | BRAM |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 4×4 | 綜合 | 見原始時序 | 見原始時序 | 1,661 | 1,084 | 0 | 0 |
| 4×4 | 佈線 | +3.994 | −1.411 | 1,658 | 1,084 | 0 | 0 |
| 8×8 | 綜合 | 見原始時序 | 見原始時序 | 6,672 | 4,238 | 0 | 0 |
| 8×8 | 佈線 | +3.346 | −1.687 | 6,667 | 4,238 | 0 | 0 |

4×4 最差 setup 從 `k_len[7]` 經啟動清除邏輯到 PE 轉送暫存器的 reset，繞線約佔該資料路徑延遲的 93%。8×8 最差 setup 從 `read_index` 經多工器到 `data_out[1]`，繞線約佔 82%。兩版最差 hold 都由 B 輸入走到邊界錯拍暫存器。首輪未設定時鐘緩衝器位置的量測見 [介面 hold 診斷](interface-hold.md)。

| 純核心 | Timing | Utilization | 最差路徑 |
| --- | --- | --- | --- |
| 4×4 | [綜合](vivado-4x4/synthesis_timing.rpt) · [佈線](vivado-4x4/routed_timing.rpt) | [綜合](vivado-4x4/synthesis_utilization.rpt) · [佈線](vivado-4x4/routed_utilization.rpt) | [Setup](vivado-4x4/worst_setup_paths.rpt) · [Hold](vivado-4x4/worst_hold_paths.rpt) |
| 8×8 | [綜合](vivado-8x8/synthesis_timing.rpt) · [佈線](vivado-8x8/routed_timing.rpt) | [綜合](vivado-8x8/synthesis_utilization.rpt) · [佈線](vivado-8x8/routed_utilization.rpt) | [Setup](vivado-8x8/worst_setup_paths.rpt) · [Hold](vivado-8x8/worst_hold_paths.rpt) |

## 功能和效能

- 4×4 重新通過 1,000 組隨機任務、16,000 個輸出。
- 8×8 通過 1,000 組隨機任務、64,000 個輸出，另有 5 組定向驗證，含右下角、奇數 K 和輸出順序。主種子為 20261223。
- K＝64、同一個 4×4 輸出，單 PE 1,071 拍、16 PE 87 拍，相差 12.31×。供料與讀出假設見 [週期比較](benchmark.md)。

[回歸紀錄](../verification-g67.txt) · [8×8 波形](../waves/array8.vcd) · [重現方式](../README.md)

時序報告依 [AMD UG906 佈線後驗收方法](https://docs.amd.com/r/en-US/ug906-vivado-design-analysis/Verifying-Timing-Signoff) 檢查。
