# rdrop_reso_chain — Resource, Delay, and Fmax Statistics (XC6SLX9-2)

DUT: `src/rdrop_reso/rdrop_reso.v`, `src/rdrop_reso_chain/rdrop_reso_chain.v`  
FPGA: Xilinx Spartan-6 **XC6SLX9-2** (speed grade `-2`)  
Tools: Yosys 0.33, `synth_xilinx -family xc6s`, Yosys STA with a cell timing
model per DS162 (Table 39, maximum delays for `-2`).  
Status: implemented

## Reproduction

```bash
./scripts/stats/rdrop_reso_chain.sh run
```

The script runs Yosys synthesis, built-in STA, STA with the XC6SLX9-2 timing model,
and critical path analysis. Artifacts are saved to:

* `build/stats/rdrop_reso_chain_xc6s/yosys_synth_iopad.log` — with I/O pad;
* `build/stats/rdrop_reso_chain_xc6s/yosys_synth_noiopad.log` — core without I/O;
* `build/stats/rdrop_reso_chain_xc6s/yosys_sta_raw.log` — built-in Yosys STA;
* `build/stats/rdrop_reso_chain_xc6s/yosys_sta_ds162.log` — STA with the XC6SLX9-2 timing model;
* `build/stats/rdrop_reso_chain_xc6s/rdrop_reso_chain_xc6s.json` — flattened netlist;
* `build/stats/rdrop_reso_chain_xc6s/rdrop_reso_chain_xc6s.v` — Verilog netlist;
* `build/stats/rdrop_reso_chain_xc6s/sta_analyze.txt` — critical path report;
* `logs/rdrop_reso_chain_stats.log` — run log.

Clearing artifacts:

```bash
./scripts/stats/rdrop_reso_chain.sh clean
```

## 1. Purpose

`rdrop_reso` — a single pipelined byte Apply transformation layer:

```text
reso_out = (reso_byte >= reso_layn) ? (reso_byte + reso_vadd) : reso_byte
```

`rdrop_reso_chain` — a sequential chain of x8 `rdrop_reso` in layer order
`7 -> 6 -> ... -> 0`. `reso_out` is registered and held when `reso_en = 0`;
`rst` is active high, synchronous.

## 2. Resources (Yosys Synthesis, XC6SLX9-2)

Synthesis: `synth_xilinx -family xc6s -top rdrop_reso_chain`.

### Core (without I/O pad)

| Resource | Count |
|--------|-----------:|
| LUT2 | 72 |
| LUT4 | 32 |
| LUT5 | 32 |
| LUT6 | 16 |
| **Total LUT** | **152** |
| FDRE (FF) | 288 |
| CARRY4 | 16 |
| BUFG | 1 |
| **Cells** | **457** |
| LC estimate | ~100 |

### Single rdrop_reso Instance (without I/O)

| Resource | Count |
|--------|-----------:|
| LUT2 | 9 |
| LUT4 | 4 |
| LUT5 | 4 |
| LUT6 | 2 |
| FDRE (FF) | 8 |
| CARRY4 | 2 |
| **Cells** | **29** |
| LC estimate | 13 |

### With I/O pad

| Resource | Count |
|--------|-----------:|
| Total LUT | 152 |
| FDRE (FF) | 288 |
| CARRY4 | 16 |
| BUFG | 1 |
| IBUF | 75 |
| OBUF | 8 |
| **Cells** | **540** |
| LC estimate | ~100 |

### Wires

| Parameter | Core | With I/O |
|----------|-----:|------:|
| Wires | 209 | 222 |
| Wire bits | 964 | 1055 |

## 3. Delays and Fmax

Calculated from the maximum cell delays of the XC6SLX9-2 (`-2`) without routing.

| Parameter | Delay | Estimate |
|----------|---------:|--------:|
| **Critical reg → reg path** | **2.940 ns** | **Fmax ≤ 340.1 MHz** |
| input → reg (`reso_vadd0[0]` → register D of layer 0) | 2.300 ns | — |
| reg → output (`reso_out[0..7]`) | 0.640 ns | — |

All 7 inter-stage paths (`out_lay7` → `u_lay6`, ..., `out_lay1` → `u_lay0`)
have the same delay of 2.940 ns.

### Critical Path

Chain: `vadd_d[6][0]` (layer 0 vadd delay line) → LUT2 → CARRY4 →
CARRY4 → LUT4 → D of the `u_lay0` output register.

| Stage | Delay |
|------|---------:|
| FDRE TCKO (`vadd_d[6][0]`) | 0.640 ns |
| LUT2 `I0 → O` | 0.380 ns |
| CARRY4 `S[0] → CO[3]` | 0.340 ns |
| CARRY4 `CI/CYINIT → O[1]` | 0.460 ns |
| LUT4 `I3 → O` | 0.380 ns |
| FDRE setup D | 0.740 ns |
| **Total** | **2.940 ns** |

`reso_out` is driven directly from the layer 0 output register (`FDRE`),
so the reg → output path contains only TCKO (0.640 ns).

Per-stage `reso_vadd` delay lines add 28 bytes = 224 FF (64 → 288 FF total)
so that each stage uses the `upval` of the same cell as the byte it processes.

## 4. Methodology and Limitations

* Synthesis was performed with Yosys 0.33 using `-family xc6s`; STA used the
  flattened JSON netlist of `rdrop_reso_chain` and path analysis by
  `scripts/stats/sta_analyze_reso_chain.py`.
* Yosys 0.33 built-in `sta` uses 7-series delays from `cells_sim.v` and has no
  timing arcs for `CARRY4`, `MUXF7`, `MUXF8`, so its result
  (1.513 ns for `rdrop_reso_chain`) is not a valid Fmax estimate for XC6SLX9-2.
* `scripts/stats/xc6s_timing_cells.v` defines maximum delays for Spartan-6 `-2`
  cells per DS162: LUT/INV 0.38 ns, MUXF7 0.23 ns, MUXF8 0.04 ns,
  `CARRY4` (TOPCY/TAXCY/TBYP/TCIN), FDCE/FDRE (TCKO 0.64 ns, setup D 0.74 ns,
  setup CE 0.59 ns, setup R/CLR 0.49 ns).
* Routing delays, place-and-route, clock skew, and clock uncertainty are not
  taken into account. The stated Fmax is an upper-bound estimate based on cell
  delays; the actual Fmax after routing in ISE will be lower.

## 5. Test Coverage

### 5.1 Base Testbenches

| Testbench | Checks |
|---|---|
| `tb_rdrop_reso` | reset, 320 boundary cases across layers 0..15 (`byte < lay`, `==`, `>`, `vadd = 0/1/3C/FF`), 8-bit overflow, hold when `reso_en = 0`, reset priority |
| `tb_rdrop_reso_chain` | layer order 7→0, latency 8 cycles, 4-layer configuration via `vadd = 0`, identity when all `vadd = 0`, hold when `reso_en = 0`, reset |

### 5.2 Testbenches on Real Data (`examples/`)

| Set | Layers | Cells | Bytes | Result |
|-------|------:|------:|-----:|---|
| `qwen3.5-0.8b-vec-1024` | 4 | 32 | 1024 | matches `rdrp_src.bin` |
| `qwen3.5-2b-vec-2048` | 8 | 64 | 2048 | matches `rdrp_src.bin` |
| `qwen3.5-4b-vec-2560` | 4 | 80 | 2560 | matches `rdrp_src.bin` |
| `qwen3.5-9b-vec-4096` | 8 | 128 | 4096 | matches `rdrp_src.bin` |

### 5.3 GTKWave Sessions

Sessions for the `rdrop_reso_chain` real-data testbenches are located in
`visual/rdrop_reso_chain/`:

* `tb_rdrop_reso_chain_qwen35_08b_1024.gtkw`
* `tb_rdrop_reso_chain_qwen35_2b_2048.gtkw`
* `tb_rdrop_reso_chain_qwen35_4b_2560.gtkw`
* `tb_rdrop_reso_chain_qwen35_9b_4096.gtkw`

Generation:

```bash
./scripts/gen_visual.sh rdrop_reso_chain
```

Opening: `./scripts/gtkwave.sh <tb_name>` or
`./scripts/rdrop_reso_chain/run_test_rdrop_reso_chain_<example>.sh wave`
(for example, `run_test_rdrop_reso_chain_qwen35_08b_1024.sh`).

Signal order: `clk`, `rst`, inputs, `reso_out` output, then internal stage outputs
`out_lay7..out_lay1`. Inputs are highlighted in yellow, the `reso_out` output in
purple, and `clk`/`rst` and internal signals use the default color.

## 6. Acceptance Criteria

- All base and real-data testbenches pass without `$fatal`.
- Layer formula, overflow, hold, and reset are verified.
- The 8-stage chain is equivalent to sequential application of layers 7..0.
- All 4 examples match `rdrp_src.bin` 100%.
- Yosys synthesis is complete, resources are recorded.
- Yosys synthesis: Cells=233 (core) / 316 (with I/O), LCs≈100, Fmax ≤ 340.1 MHz. ✅
