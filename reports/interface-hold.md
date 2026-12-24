# 首輪 OOC 介面 hold 檢查

第一輪在 10 ns 約束下完成兩版佈線。核心介面假設輸入 max/min＝+1.0/+0.2 ns、輸出 max/min＝+1.0/−0.2 ns。

| 陣列 | 佈線後 WNS | 佈線後 WHS | 最差 hold |
| --- | ---: | ---: | --- |
| 4×4 | +5.421 ns | −0.102 ns | busy、done |
| 8×8 | +4.654 ns | −0.102 ns | busy、done |

Vivado 警告外部時鐘緩衝器位置缺失，無法估計該 OOC 時鐘的全域延遲與偏斜。以 4×4 的 busy 為例，輸出路徑直接從暫存器送到核心邊界，工具報告快角 C→Q 為 0.084 ns，至邊界的資料繞線為 0 ns，時鐘到達暫存器為 0.014 ns。對照 0.200 ns 的最小輸出預算，hold slack 為 0.084＋0.014−0.200＝−0.102 ns。

第二輪以 `HD.CLK_SRC` 指定一個 K26 的合法 BUFGCE 位置，維持原來的 10 ns 和 I/O 時序預算。這個位置用來模擬未來包住核心的上層設計，實際整合後應以真正的時鐘網路與端點重驗。

第二輪 4×4 和 8×8 的 WNS 分別為 +3.994 與 +3.346 ns，WHS 分別為 −1.411 與 −1.687 ns。最差 hold 轉至 B 輸入和錯拍暫存器間。以 4×4 為例，Vivado 估計該暫存器時鐘於 1.528 ns 到達，外部資料仍以理想邊界時鐘為基準，於 0.200 ns 加上 0.019 ns 路徑延遲後到達。後續使用同一個 BUFG 與兩端實體暫存器分析同步路徑。

[首輪 4×4 時序](initial-4x4/routed_timing.rpt) · [首輪 8×8 時序](initial-8x8/routed_timing.rpt)

參考 [AMD UG905 的 OOC 時鐘來源約束](https://docs.amd.com/api/khub/documents/6AuxHARoy_bn8JC57bYlDwQ/content#page=16)。
