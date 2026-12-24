# 作品集證據索引

| 交付項目 | 對應證據 |
| --- | --- |
| RTL 與約束 | [PE／MAC](../rtl/pe.sv) · [陣列](../rtl/systolic_array.sv) · [同步時序外殼](../scripts/timing_harness.sv) · [時序腳本](../scripts/registered_timing.tcl) |
| 架構圖 | [PE](pe.svg) · [陣列](array.svg) · [繪圖程式](../scripts/draw_architecture.py) |
| Python 驗證 | [模型](../golden.py) · [4×4／8×8 驗證入口](../run.py) · [16×16 驗證入口](../run_g8.py) · [20 批結果與來源 SHA-256](../verification-g8-xsim.txt) |
| 模擬波形 | [VCD 與閱讀指南](waveforms.md) · [VCD 預覽程式](../scripts/plot_waveform.py) |
| 效能比較 | [效能圖](../reports/scaling-k64.png) · [原始 CSV](../reports/scaling-k64.csv) · [比較口徑](../reports/benchmark.md) |
| Vivado 報告 | [4×4／8×8](../reports/timing-and-utilization.md) · [16×16](../reports/g8-g9.md) · [200 MHz Routed Timing](../reports/registered-16x16-5ns/routed_timing.rpt) · [200 MHz Routed Utilization](../reports/registered-16x16-5ns/routed_utilization.rpt) |

本次作品集驗收涵蓋檔案、連結、圖表及與既有測試和 Vivado 報告的一致性。功能、週期與時序數字均沿用先前 G5–G9 已保存的驗證成果。依本次範圍，沒有執行新的乾淨目錄重跑或重現驗證。

供分享的 ZIP 將報告和日志中的主機名稱與本機絕對路徑替換為通用標記。數值、路徑端點、RTL、測試程式和波形內容保留。ZIP 根目錄的 `EVIDENCE-MANIFEST.tsv` 列出原始檔和封裝檔的 SHA-256，便於查核。

## 日後取回單一隨機案例

下例從主種子 20261223 取回 16×16 的案例 ID 42。請在專案根目錄執行，Icarus 的 `iverilog` 與 `vvp` 須在 PATH。預期出現 `PASS array cases=1 outputs=256`，且退出碼為 0。

```powershell
New-Item -ItemType Directory -Force build | Out-Null
python -c "from pathlib import Path; from array_vectors import write_cases; write_cases(Path('build/case42.txt'),1,16,start=42)"
iverilog -g2012 -s tb_array -Ptb_array.D=16 -o build/one-case.vvp rtl/pe.sv rtl/systolic_array.sv sim/tb_array.sv
vvp build/one-case.vvp +vectors=build/case42.txt
```

正式 16×16 紀錄包含每批 500 組的執行耗時、輸出格數、案例起始 ID 與測資雜湊。耗時依機器與並行度而變。
