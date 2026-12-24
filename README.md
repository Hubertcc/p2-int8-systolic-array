# INT8 Systolic Array Accelerator

可參數化的 SystemVerilog 矩陣乘法核心。A 往右、B 往下移動，每顆 PE 保留自己的 INT32 部分和。16×16 版本含 **256 顆 PE**，在 KV260 K26 的 Vivado 佈線後分析通過 **200 MHz**，並通過 **10,000 組**隨機矩陣測試。

*Output-stationary INT8 GEMM in SystemVerilog, with cycle-checked Python verification and Vivado post-route evidence for AMD Kria KV260.*

| Array | PE | 正式隨機測試 | 通過時脈 | Routed WNS / WHS | 核心 LUT / FF |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4×4 | 16 | 1,000 組 / 16,000 格 | 100 MHz | +6.162 / +0.038 ns | 1,674 / 1,052 |
| 8×8 | 64 | 1,000 組 / 64,000 格 | 100 MHz | +5.201 / +0.004 ns | 6,681 / 4,142 |
| 16×16 | 256 | 10,000 組 / 2,560,000 格 | 200 MHz | +0.259 / +0.015 ns | 26,527 / 16,497 |

三種尺寸的隨機測試皆零差異，實作各用 0 個 DSP 與 BRAM。時序與階層資源來自 Vivado 2026.2、K26 `xck26-sfvc784-2LV-c` 的共用 BUFG 與同步邊界暫存器模型。結果涵蓋 FPGA 內同步介面，上板和系統 I/O 時序另待整合驗證。

## 架構

![4×4 output-stationary array with skewed A and B lanes](docs/array.svg)

[陣列 RTL](rtl/systolic_array.sv) 計算 `A[D×K] × B[K×D]`，其中 D＝4、8、16，K＝1–256。每次輸入握手接收 A 的一欄、B 的一列。第 i 列與第 j 欄分別插入 i、j 拍延遲，同一個 k 的運算元才能在 PE(i,j) 相遇。lane 0 放在匯流排的最低 8 位。

![PE operand forwarding and two-stage signed accumulation](docs/pe.svg)

[PE 與 MAC RTL](rtl/pe.sv) 在第 n 沿鎖存 signed INT16 乘積，於第 n＋1 沿以符號延伸寫回 INT32 並拉高 commit。兩級 MAC 每拍可接收一對運算元。溢位採二補數回捲，PE 旗標鎖存到 clear。矩陣 K 的合法範圍內，從零起算的 INT8 dot product 不會溢位。

| 控制 | 契約 |
| --- | --- |
| 啟動 | 閒置時接受合法 start 與 k_len。rst 為同步高有效，能取消在途任務。 |
| 供料 | valid 與 ready_in 同拍為 1 時收一對向量。空拍不增加 k。 |
| 排空 | 最後一次輸入後等待 2D−1 拍，使右下角完成寫回。 |
| 輸出 | 依列優先順序逐拍送一個 INT32。ready_out 為低時保留該格，最後握手後 done 高一拍。 |

## 驗證與波形

[Python 整數參考模型](golden.py) 與加寬的 NumPy 交叉核對，[測資產生器](array_vectors.py) 使用固定主種子 20261223 與案例 ID。 [SystemVerilog 測試台](sim/tb_array.sv) 逐拍檢查每顆 PE 的 commit、輸出握手和完成時刻，另覆蓋合法 K 邊界、空拍、回壓與中途 reset。

![4×4 waveform showing input bubbles and output backpressure](docs/array4-waveform.png)

圖取自既有的 4×4、K＝5 波形，輸出端在 `valid_out=1`、`ready_out=0` 時等待。原始 VCD 可用 GTKWave 打開。 [單 PE](waves/pe.vcd) · [2×2 教學範例](waves/tile2.vcd) · [4×4](waves/array4.vcd) · [8×8](waves/array8.vcd) · [16×16](waves/array16.vcd)

[4×4／8×8 驗證紀錄](verification-g8-small.txt) · [16×16 正式回歸與測資雜湊](verification-g8-xsim.txt) · [波形閱讀方式](docs/waveforms.md)

## 效能與 Vivado 證據

![Peak and effective GOPS for the three array sizes at K equals 64](reports/scaling-k64.png)

在 K＝64、無停頓的 RTL 模擬中，4×4、8×8 和 16×16 分別使用 87、143、351 拍。16×16 以 200 MHz 換算為 **1.755 μs、18.67 有效 GOPS**，同時滿載的理論峰值為 **102.40 GOPS**。逐格讀出佔 256／351 拍。固定同一個 4×4 輸出、1,024 MAC 時，單 PE 用 1,071 拍，16 PE 用 87 拍，週期數相差 **12.31×**。這些數值使用核心介面的 RTL 握手，未計入片外傳輸。

[效能 CSV](reports/scaling-k64.csv) · [單 PE 比較口徑](reports/benchmark.md) · [4×4／8×8 時序和資源](reports/timing-and-utilization.md) · [16×16 時序和資源](reports/g8-g9.md)

[200 MHz Timing Summary](reports/registered-16x16-5ns/routed_timing.rpt) · [200 MHz Utilization](reports/registered-16x16-5ns/routed_utilization.rpt) · [最差 Setup Path](reports/registered-16x16-5ns/worst_setup_paths.rpt)

## 執行入口

以下是原驗證流程的入口，需安裝 Python、NumPy、Icarus Verilog 13.0、Vivado 2026.2 與 K26 器件支援。Icarus 可放在 PATH，或沿用 Windows 使用者目錄中的既有安裝。修改 `$VivadoBin` 為自己的安裝位置。

```powershell
$VivadoBin = 'D:\AMD\2026.2\Vivado\bin'
python run.py
python run_g8.py --xsim-bin "$VivadoBin"

foreach ($size in 4,8,16) {
    & "$VivadoBin\vivado.bat" -mode batch -source scripts/registered_timing.tcl -tclargs $size 10
}
& "$VivadoBin\vivado.bat" -mode batch -source scripts/registered_timing.tcl -tclargs 16 5
```

`run.py` 檢查 PE、2×2、4×4、8×8 及週期比較。`run_g8.py` 以 20 批驗證 16×16。測試產物寫到 `build/`，時序報告寫到 `reports/registered-*/`。圖表腳本從已保存的 CSV 與 VCD 運作。

[已收錄證據與作品集驗收範圍](docs/evidence.md)
