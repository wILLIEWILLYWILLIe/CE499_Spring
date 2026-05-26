# CE499 Spring — PLL 設計筆記

## 0. 環境設定

兩個 environment **不能同時 source**（會互相覆蓋導致 Virtuoso 開不起來）：

| 工具 | source 哪個 |
|------|-------------|
| Cadence Virtuoso（schematic / layout / ADE）| `source env.sh` |
| Genus（synthesis）| `source env_genus.sh` |

每個工具在**獨立的 terminal** 裡開。

### env.sh
```sh
source /vol/eecs391/GPDK045/cadence231.env
```

### env_genus.sh
```sh
source /vol/ece303/genus_tutorial/cadence.env
```

### Useful command whn quota exceed
```sh
quota -s
```

```sh
du -sh ~/* ~/.??* | sort -rh | head -15
```

---

## 1. 使用的 PDK / Library

- **Std cell library**: `gsclib045_all_v4.8`（45nm，VDD ≈ 1.0–1.1V）
  - 路徑：`/vol/eecs391/GPDK045/gsclib045_all_v4.8/gsclib045/`
  - timing lib：`timing/slow_vdd1v0_basicCells.lib`
- **Custom transistor / passive PDK**: `gpdk045_v_6_0`
  - 路徑：`/vol/eecs391/GPDK045/gpdk045_v_6_0/gpdk045/`
  - 用到的 cells：`pmos1v`, `nmos1v`, `resnsppoly`

---

## 2. PFD（Phase Frequency Detector）

### 三個版本

| 檔案 | 拓撲 | 狀態 |
|------|------|------|
| [sv/pfd.sv](sv/pfd.sv) | 行為描述（always_ff），合成 → `DFFRHQX1 × 2 + NAND2XL`| ❌ master-slave reset 問題，up/dn 卡在 HIGH |
| [sv/pfd_mod.sv](sv/pfd_mod.sv) | 結構描述：`DFFRHQX1 × 2 + NAND2XL + DLY4X1`（reset path 加 delay）| ✅ 可動 |
| [sv/pfd_nor.sv](sv/pfd_nor.sv) | NOR-based PFD：每個 FF 用 `3 INVX1 + AND2X1 + 2 NOR2X1` 組成 SR latch + edge detector | ✅ 目前使用版本 |

### Master-slave reset 問題（為什麼 pfd.sv 不能用）
- `DFFRHQX1` 是 master-slave DFF
- async reset 後 CK 仍然 HIGH → master 鎖住 D=1 → slave 立刻把 Q 拉回 1
- 兩種解法：
  1. 在 reset path 加 `DLY4X1`（pfd_mod.sv）讓 reset pulse 變寬
  2. 不要用 master-slave DFF，改用 NOR SR latch + edge detector（pfd_nor.sv）

### NOR-based PFD 原理（pfd_nor.sv）
```
ref_clk → [3 INVX1 delay chain] → ref_d3
ref_clk + ref_d3 → AND2X1 → up_set（150ps 窄脈衝，只在 ref rising edge 觸發）
up_set → set 一個 NOR SR latch → up = HIGH
當 dn 也 HIGH → NAND2XL+INVX1 產生 active-high rst → reset 兩個 latch
```
3-inv delay chain 自然產生 ~150ps，正好是 edge detector 需要的 pulse width。

### Synthesis（Genus）
```sh
cd ~/CE499_Spring/syn
source ../env_genus.sh
genus -f pfd_nor_syn.tcl
```
重點：用 `set_dont_touch` 保護 inverter delay chain，否則 Genus 會優化掉。

### 測試結果
- vref 比 vdiv 快 → up 寬脈衝、dn 窄 glitch ✓
- 反之 → dn 寬脈衝、up 窄 glitch ✓
- VDD = 1.1V（vpulse v2 = 1.1V，不要用 1.8V，會 overdrive std cell）

---

## 3. Charge Pump

### 拓撲
- PMOS current mirror（PM2 reference → PM8/PM1 mirror，UP 透過 inverter 控制）
- NMOS current mirror（NM1 reference → NM2/NM3 mirror，DN 直接控制）
- 上下 mirror 之間用 bias 電阻設定 reference current

### Bias 電阻：用 `resnsppoly`
**為什麼不用 `idc`**：`analogLib` 的 `idc` 沒有 layout view，Generate from Source 會失敗。

**為什麼不用疊 PMOS**：VDD = 1.1V headroom 太緊（兩顆 Vth 各 ~0.5V，剩 0.1V margin）。

**`resnsppoly` 設定**：
| 參數 | 值 |
|------|-----|
| Cell | `resnsppoly`（P+ poly 無矽化物，600 Ω/□）|
| Segment Width | 500n |
| Segment Length | 4u |
| Calculated R | ~5.2 kΩ |
| 預期電流 | ~87 µA |

**三個 terminal 接法**：
- `PLUS` → VDD
- `MINUS` → NM1 drain/gate（NMOS mirror reference 節點）
- `B` → VDD（N-well bias，必須接最高電位以反偏 P+/N-well junction）

⚠️ 不要選 `ressppoly`（有矽化物，只有 15 Ω/□，做不出 kΩ 級電阻）。

### 測試結果
- vdiv 快 → dn 寬 → vc 一階一階下降（負回授會讓 VCO 變慢）✓
- 階梯狀放電 = 正確的 switched-current charge pump 行為
- ΔV ≈ I × t_dn / C，跟 100 µA + 1 pF 估算量級吻合

---

## 4. Library / Tech 設定 trick

- `my_PLL` library **必須 attach 到 `gpdk045` tech**，否則 layout 會看到 cellTmpl X-boxes
  - CIW → Tools → Technology File Manager → Attach
- Layout XL 顯示 std cell 內部：Display Options → Instance Drawing Mode 改成 **Full**（預設 BBox 看不到內容）
- BND-2005 unbound instances：Layout XL 裡 Ctrl+A 全選 → Del → Connectivity → Generate → All from Source 重新產生

---

## 5. VCO

### Sweep 結果（vc: 0 → 1.1V，step 0.1V）

| vc (V) | freq (GHz) | 備註 |
|--------|------------|------|
| 0.0    | 4.792      | 起始 |
| 0.3    | 4.793      | 還在飽和區 |
| 0.5    | 4.818      | Kvco 峰值點 |
| 0.7    | 4.834      | 開始飽和 |
| 1.1    | 4.836      | 上飽和 |

### ⚠️ tuning range 太窄
- 全擺幅只有 **~44 MHz**（4.792 → 4.836 GHz）
- 有效工作區只有 vc = **0.3 ~ 0.6V**
- 峰值 **Kvco ≈ 175 MHz/V @ vc=0.5V**，平均 ~40 MHz/V

### 目標頻率 vs 實測
- 目標：100 MHz × 48 = **4.8 GHz** → 對應 vc ≈ 0.45V ✓
- PVT 變動超過 ±22 MHz 就會出 lock range，要小心

### 後續可能要做的調整
- 加大 varactor / 改 LC tank 元件 → 提升 tuning range
- 或加 coarse tuning（capacitor bank）

---

## 6. Divider /48

### 架構（7 DFF + 1 AND）
- 第一級 DFF：div-2（Q̄ → D 自迴授）
- AND gate：偵測計數終點，產生 reset
- 後面 6 級 DFF：3-bit + 3-bit 拆解，48 = 16 × 3 或 24 × 2

### 需要驗證的事
- [ ] AND gate 兩個輸入接到哪兩個 DFF Q？決定計數終點是否真的是 48
- [ ] Reset 怎麼回灌？非同步或同步？
- [ ] Transient 跑：DIV_OUT 是不是每 **48 個 DIV_CLK 翻轉一次**
- [ ] 4.8 GHz 輸入下 TSPC DFF 能不能跟得上

### TSPC DFF（11-transistor）
- 5 PMOS + 6 NMOS
- 只用單一 clk，**不需要 clkbar** ✓
- 高速 / 小面積，適合 GHz 級 divider
- 注意：W=2u, L=180n — **這是 180nm 製程的尺寸**，不是 45nm！
  - 確認用的 PDK 是 `pmos1`/`nmos1`（180nm gpdk180?）還是 gpdk045 的 `pmos1v`/`nmos1v`
  - 如果整個 PLL 要在 45nm 跑，divider 也要改成 gpdk045 元件

---

## 7. Loop Filter 設計

### 設計公式（type-II 2nd-order PLL，passive lead-lag filter）

```
ωn = 2π × f_ref / 21          ← natural frequency 經驗值
ωu = 2.1 × ωn = ω_REF / 10    ← unity-gain bandwidth

C1 = (Ip × Kvco) / (2π × ωn² × N)

R1 = 2ζ × √(2πN / (Ip × Kvco × C1))

C2 = C1 / 10                  ← ripple filter
```

其中 K_VCO 用 **rad/s/V**（= 2π × K_VCO[Hz/V]）

### 拓撲（passive lead-lag，R1+C1 串聯）

```
   Charge Pump 輸出 = vc（直接接到 VCO 控制端）
        │
        ├──────────────┐
        │              │
       R1             C2
        │              │
       C1              │
        │              │
       GND            GND
```

- **R1 + C1 串聯** → 一條支路接地（提供 zero，給 phase margin）
- **C2 單獨** → 另一條支路接地（high-freq pole，濾 charge pump ripple）
- 兩支路在 charge pump 輸出節點並聯，該節點**就是** vc
- ⚠️ passive filter 中 CP 輸出 = VCO 輸入是同一節點，中間**沒有**串聯電阻

### 我的 PLL 參數 + 計算結果（更新：用鎖定點 Kvco）

**輸入：**
| 參數 | 值 |
|------|-----|
| f_out | 4.8 GHz |
| f_ref | 100 MHz |
| N | 48 |
| I_p | 100 µA |
| K_VCO | **230 MHz/V**（鎖定點 vc≈0.42V 的斜率，非峰值 314）|
| ζ | 1 |

**結果：**
| 元件 | 計算值 |
|------|--------|
| ωn | 2.992 × 10⁷ rad/s（≈ 4.76 MHz）|
| C1 | **0.53 pF** |
| C2 | **0.053 pF** |
| R1 | **125 kΩ** |

### 實作建議

**R1 = 125 kΩ：**
- 用 `resnsppoly`（600 Ω/□）需 ~208 squares → W=500n, L≈104 µm（太長）
- 改用更高阻值的 cell：`resnspdiff_2`、`resnsnpoly_2`
- 或 snake layout 折疊

**C1 = 0.53 pF：**
- 用 `mimcap`（MIM cap，密度 ~1-2 fF/µm²）→ 面積約 250-500 µm²
- 或 `nmoscap1v`（MOS cap，密度更高但 voltage-dependent）

**C2 = 0.053 pF：**
- 很小，用最小 `mimcap` 或讓 wire 寄生擔任

### VCO 鎖定點 Kvco 怎麼取

- VCO sweep：4.783 GHz (vc=0) → 4.857 GHz (vc=1.1)，tuning range **74 MHz**
- 4.8 GHz 落在 vc ≈ 0.42V → 這就是預期鎖定點
- 取 vc=0.4（191 MHz/V）與 vc=0.45（286 MHz/V）內插 → 鎖定點 **Kvco ≈ 230 MHz/V**
- loop filter 一定要用鎖定點斜率，不是峰值（峰值 314 @ vc=0.5）

---

## 8. Closed-loop PLL 整合（★ 已鎖定成功）

### 結果

- **PLL 成功鎖定**：vout = 4.8 GHz、vf = 100 MHz（÷48 後）
- vc 穩定在 ~0.42V → 與 VCO sweep（4.8 GHz ↔ vc≈0.42V）吻合，互相驗證 ✓
- Lock time ≈ 3 µs（從波形量，vc 進入終值 ±2% 並穩定）
- vc 啟動時 overshoot 到 ~600mV 再回落到 ~420mV（~43% overshoot）

### ⚠️ 量測陷阱

`frequency()` 預設對整段 transient 取平均，會把 acquisition 慢啟動段算進去
→ 顯示 4.795 GHz / 99.9 MHz（假象）

**正確量法**：只量鎖定後那段
```
frequency(clip(VT("/vout") 4u 5u))   → 4.8 GHz
frequency(clip(VT("/vf")   4u 5u))   → 100 MHz
```

### 觀念整理

- **vc = VCO 控制電壓 = 累積的相位誤差**（C1 積分 charge pump 電流而成）
- 鎖定後 vc holds 固定值，該值剛好讓 VCO = 目標頻率
- type-II PLL 鎖定後**穩態頻率誤差 = 0**，vout = N × vref 精準

### Lock time 公式

```
線性 settling（只適用相位 ring-down 段）：
   t_settle ≈ −ln(δ) / (ζ·ωn) ≈ 130 ns  (δ=2%)

但總 lock time = 頻率追趕(pull-in, ~2.5µs, 主導) + 相位 settling(~130ns)
→ 頻率追趕是非線性，沒有閉式公式，從波形量
```

### 後續要觀察/量測（characterization）

- [ ] Lock time（游標量，~3µs）
- [ ] 鎖定後 up/dn 應為**等寬窄 glitch**（證明無 static phase error）
- [ ] vc ripple 大小（→ reference spur 指標）
- [ ] 輸出 jitter
- [ ] Overshoot 43% 偏大，報告可註明「若改善 → 加大 R1 / ζ」

---

## 9. 目前進度

- [x] PFD（NOR-based 版本）schematic + simulation
- [x] PFD synthesis（Genus → gsclib045）
- [x] PFD layout（attached to gpdk045 tech）
- [x] Charge Pump schematic（用 resnsppoly 取代 idc）
- [x] PFD + CP 串接 simulation：vc 對 phase difference 正確反應
- [x] VCO schematic + sweep（4.783~4.857 GHz, R2=16K, buffer=INVXL）
- [x] VCO 調整：4.8 GHz 落在 vc≈0.42V，鎖定點 Kvco≈230 MHz/V，勘用
- [x] Divider /48 schematic（TSPC DFF × 7 + AND）
- [x] Loop Filter 元件值計算（C1=0.53p, C2=0.053p, R1=125k）
- [x] Loop Filter schematic（R1+C1 串聯，C2 並聯）
- [x] **Closed-loop PLL 整合 → 鎖定成功（4.8 GHz / 100 MHz）**
- [ ] PLL characterization（lock time / up-dn glitch / ripple / jitter）
- [ ] Divider transient verification（DIV_OUT 是否真的 ÷48）
- [ ] Charge Pump layout（看課程要求再決定）
- [ ] 確認課程 deliverable 是否需要 layout

---

## 10. 重要檔案

```
~/CE499_Spring/
├── env.sh                  ← Virtuoso 環境
├── env_genus.sh            ← Genus 環境
├── note.md                 ← 本檔
├── sv/
│   ├── pfd.sv              ← 行為描述（不要用）
│   ├── pfd_mod.sv          ← 結構 + DLY4X1
│   ├── pfd_nor.sv          ← ★ 目前使用
│   └── tb_pfd.sv           ← testbench（force/release 解 X-state，vpulse 1.1V）
├── syn/
│   ├── pfd_nor_syn.tcl     ← ★ 目前使用的 Genus 腳本
│   ├── pfd.sdc             ← 1 GHz constraint
│   ├── outputs/            ← Netlist + SDC
│   └── reports/            ← Gates / Area / Timing
└── my_PLL/                 ← Virtuoso library（attached to gpdk045）
```
