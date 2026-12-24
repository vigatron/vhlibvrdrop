# rdrop_meta_idxs — Resource, Delay, and Fmax Statistics (XC6SLX9-2)

DUT: `src/rdrop_meta_idxs/rdrop_meta_idxs.v`  
FPGA: Xilinx Spartan-6 **XC6SLX9-2** (speed grade `-2`)  
Tools: Yosys 0.33, `synth_xilinx -family xc6s`, Yosys STA with a cell timing
model per DS162 (Table 39, maximum delays for `-2`).  
Status: implemented

## Reproduction

```bash
./scripts/stats/rdrop_meta_idxs.sh run
```

The script runs Yosys synthesis, built-in STA, STA with the XC6SLX9-2 timing model,
and critical path analysis. Artifacts are saved to:

* `build/stats/rdrop_meta_idxs_xc6s/` — Yosys logs, JSON/Verilog netlists, STA report;
* `logs/rdrop_meta_idxs_stats.log` — run log.

Clearing artifacts:

```bash
./scripts/stats/rdrop_meta_idxs.sh clean
```

## 1. Purpose

The module receives 4 bytes of `premeta` (32-bit bit mask, MSB-first) and, after
receiving `premeta_wr`, sequentially outputs the indices of set bits, one per cycle,
with the `meta_wr` strobe. The number of outputs equals `meta_size`
(popcount of `premeta`). Output order is MSB-first (value byte 0..31).

It is used during decoding of `rdrp_tbl.bin` tables: for each layer, `premeta` is
read first, then the `meta` bytes are read according to the indices of the set bits.

## 2. Interface and Signals

| Signal | Direction | Width | Description |
|--------|-----------|-------|-------------|
| `clk` | input | 1 | Clock |
| `rst` | input | 1 | Reset, active high |
| `premeta_wr` | input | 1 | `premeta` write strobe (1 cycle) |
| `premeta` | input | 32 | Meta bit mask (MSB-first) |
| `meta_size` | output | 5 | Total number of indices (popcount, 0..32; 32→0) |
| `meta_wr` | output | 1 | `meta_idx` valid strobe (1 cycle per index) |
| `meta_idx` | output | 8 | Current set bit index (0..31), valid when `meta_wr=1` |

**Total signals:** 7 | **Total port width:** 49 bits (inputs 35 bits, outputs 14 bits)

### Timing

| Event | Response |
|---------|---------|
| `premeta_wr` = 1 on cycle T | `premeta` latched on the end edge of cycle T |
| Cycle T+1 | `meta_size` valid (popcount) |
| Cycle T+2 … T+1+meta_size | `meta_wr` = 1, `meta_idx` = next index |
| After the last index | `meta_wr` = 0 until the next `premeta_wr` |
| `rst` = 1 | all internal registers reset, `meta_wr` = 0 |

Latency: 1 cycle from `premeta_wr` to the first `meta_wr`.

### Limitations

* `meta_size` is 5 bits: when `popcount(premeta) == 32`, the value wraps to 0 (5-bit overflow). In real examples, the maximum is 16 set bits.

## 3. Resources (Yosys Synthesis, XC6SLX9-2)

Synthesis: `synth_xilinx -family xc6s -top rdrop_meta_idxs`.

### Core (without I/O pad)

| Resource | Count |
|--------|-----------:|
| LUT1 | 4 |
| LUT2 | 86 |
| LUT3 | 18 |
| LUT4 | 26 |
| LUT5 | 18 |
| LUT6 | 42 |
| **Total LUT** | **194** |
| FDCE (FF) | 47 |
| CARRY4 | 4 |
| MUXF7 | 14 |
| MUXF8 | 7 |
| INV | 1 |
| BUFG | 1 |
| **Cells** | **268** |
| LC estimate | ~125 |

### With I/O pad

| Resource | Count |
|--------|-----------:|
| Total LUT | 194 |
| FDCE (FF) | 47 |
| CARRY4 | 4 |
| MUXF7 | 14 |
| MUXF8 | 7 |
| INV | 1 |
| BUFG | 1 |
| IBUF | 35 |
| OBUF | 14 |
| **Cells** | **317** |
| LC estimate | ~125 |

### Wires

| Parameter | Value |
|----------|----------|
| Wires | 158 |
| Wire bits | 581 |

Sequential output is significantly more compact than a parallel `meta_idx[255:0]` array.

## 4. Delays and Fmax

Calculated from the maximum cell delays of the XC6SLX9-2 (`-2`) without routing.

| Parameter | Delay | Estimate |
|----------|---------:|--------:|
| **Critical reg → reg path** | **4.360 ns** | **Fmax ≤ 229.4 MHz** |
| input → reg (`premeta` → `remaining`/`emitted_cnt` registers) | 3.530 ns | — |

### Critical Path (reg → reg, 4.360 ns)

Chain: `remaining[1]` → MSB/popcount decoder combinational logic → D of register
`$auto$ff.cc:266:slice$3509` (part of the `remaining` register).

| Stage | Delay |
|------|---------:|
| FDCE TCKO (`remaining[1]`) | 0.640 ns |
| LUT6 `I1→O` | 0.380 ns |
| MUXF7 `I0→O` | 0.230 ns |
| MUXF8 `I0→O` | 0.040 ns |
| LUT6 `I0→O` | 0.380 ns |
| MUXF7 `I0→O` | 0.230 ns |
| MUXF8 `I1→O` | 0.040 ns |
| LUT6 `I0→O` | 0.380 ns |
| MUXF7 `I0→O` | 0.230 ns |
| MUXF8 `I0→O` | 0.040 ns |
| LUT6 `I0→O` | 0.380 ns |
| MUXF7 `I0→O` | 0.230 ns |
| MUXF8 `I0→O` | 0.040 ns |
| LUT4 `I3→O` | 0.380 ns |
| FDCE setup D | 0.740 ns |
| **Total** | **4.360 ns** |

### Second Longest reg → reg Path (3.280 ns)

`remaining[2]` → 4× LUT6 → LUT4 → FDCE setup D (3.280 ns, ~304.9 MHz).

### reg → output Paths

| Delay | From start register | Output |
|---------:|------------------------|-------|
| 0.640 ns | `size_reg[0]` | `meta_size` |
| 0.640 ns | `size_reg[1]` | `meta_size` |
| 0.640 ns | `size_reg[2]` | `meta_size` |

`meta_size` is fed directly from the `size_reg` FF — only TCKO (0.640 ns), with no combinational logic.

## 5. Methodology and Limitations

* Synthesis was performed with Yosys 0.33 using `-family xc6s`; STA used the JSON netlist of `rdrop_meta_idxs` and path analysis by `scripts/stats/sta_analyze_meta_idxs.py`.
* Yosys 0.33 built-in `sta` uses 7-series delays from `cells_sim.v` and has no timing arcs for `CARRY4`, `MUXF7`, `MUXF8`, so its result is not a valid Fmax estimate for XC6SLX9-2.
* `scripts/stats/xc6s_timing_cells.v` defines maximum delays for Spartan-6 `-2` cells per DS162: LUT/INV 0.38 ns, MUXF7 0.23 ns, MUXF8 0.04 ns, `CARRY4` (TOPCY/TAXCY/TBYP/TCIN), FDCE (TCKO 0.64 ns, setup D 0.74 ns, setup CE 0.59 ns, setup CLR 0.49 ns).
* Routing delays, place-and-route, clock skew, and clock uncertainty are not taken into account. The stated Fmax is an upper-bound estimate based on cell delays; the actual Fmax after routing in ISE will be lower.

## 6. Test Coverage

### 6.1 Base Testbench `tb_rdrop_meta_idxs` — 7 Cases

| # | premeta | meta_size | Indices (MSB-first) | Note |
|---|---------|-----------|---------------------|------------|
| 1 | `0x00000000` | 0 | — | empty mask |
| 2 | `0x80000000` | 1 | [0] | single bit, MSB |
| 3 | `0xF0000000` | 4 | [0,1,2,3] | 4 consecutive bits |
| 4 | `0x20000000` | 1 | [2] | bit #2 |
| 5 | `0x00000001` | 1 | [31] | LSB bit → index 31 |
| 6 | `0x80402010` | 4 | [0,9,18,27] | sparse MSB-first |
| 7 | `0xFFFFFFFF` | 0 | — | 5-bit overflow (32→0) |

All 7 cases pass without `$fatal`.

### 6.2 Testbenches with Real Data from `examples/` — 4 Sets, 24 Cases (Layers)

| Set | Layers | premeta per layer |
|-------|-------|------------------|
| `qwen3.5-0.8b-vec-1024` | 4 | `f0000000×2, 80000000, 20000000` |
| `qwen3.5-2b-vec-2048` | 8 | `ff000000×2, 5e000000, f1000000, 00000000×3, 80000000` |
| `qwen3.5-4b-vec-2560` | 4 | `ffc00000×2, cb400000, 08000000` |
| `qwen3.5-9b-vec-4096` | 8 | `ffff0000×2, 75530000, 80800000, 00000000, 10000000, 21020000, 01040000` |

All testbenches with real premeta pass without `$fatal`.

**Total test cases:** 7 (base) + 24 (real examples) = 31.

## 7. Acceptance Criteria

- All test cases pass without `$fatal`. ✅
- `meta_size == popcount(premeta)`, indices in MSB-first order. ✅
- Indices are output sequentially, one per cycle, while `meta_wr=1`. ✅
- Number of outputs == `meta_size`, with `meta_wr=0` after the last one. ✅
- Yosys synthesis: Cells=268 (core) / 317 (with I/O), LCs≈125, Fmax ≤ 229.4 MHz. ✅
