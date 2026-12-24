# rdrop_reso — Resource, Delay, and Fmax Statistics (XC6SLX9-2)

DUT: `src/rdrop_reso/rdrop_reso.v`  
FPGA: Xilinx Spartan-6 **XC6SLX9-2** (speed grade `-2`)  
Tools: Yosys 0.33, `synth_xilinx -family xc6s`, Yosys STA with a cell timing
model per DS162 (Table 39, maximum delays for `-2`).  
Status: implemented

## Reproduction

```bash
./scripts/stats/rdrop_reso.sh run
```

The script runs Yosys synthesis, built-in STA, STA with the XC6SLX9-2 timing model,
and critical path analysis. Artifacts are saved to:

* `build/stats/rdrop_reso_xc6s/yosys_synth_iopad.log` — with I/O pad;
* `build/stats/rdrop_reso_xc6s/yosys_synth_noiopad.log` — core without I/O;
* `build/stats/rdrop_reso_xc6s/yosys_sta_raw.log` — built-in Yosys STA;
* `build/stats/rdrop_reso_xc6s/yosys_sta_ds162.log` — STA with the XC6SLX9-2 timing model;
* `build/stats/rdrop_reso_xc6s/rdrop_reso_xc6s.json` — flattened netlist;
* `build/stats/rdrop_reso_xc6s/rdrop_reso_xc6s.v` — Verilog netlist;
* `build/stats/rdrop_reso_xc6s/sta_analyze.txt` — critical path report;
* `logs/rdrop_reso_stats.log` — run log.

Clearing artifacts:

```bash
./scripts/stats/rdrop_reso.sh clean
```

## 1. Purpose

`rdrop_reso` — a single pipelined byte Apply transformation layer:

```text
reso_out = (reso_byte >= reso_layn) ? (reso_byte + reso_vadd) : reso_byte
```

The output is registered and held when `reso_en = 0`; `rst` is active high,
synchronous. Latency is 1 cycle. `reso_layn[3:0]` is the layer number and
`reso_vadd[7:0]` is the layer correction value (`upval`).

## 2. Resources (Yosys Synthesis, XC6SLX9-2)

Synthesis: `synth_xilinx -family xc6s -top rdrop_reso`.

### Core (without I/O pad)

| Resource | Count |
|--------|-----------:|
| LUT2 | 9 |
| LUT4 | 4 |
| LUT5 | 4 |
| LUT6 | 2 |
| **Total LUT** | **19** |
| FDRE (FF) | 8 |
| CARRY4 | 2 |
| BUFG | 1 |
| **Cells** | **30** |
| LC estimate | ~13 |

### With I/O pad

| Resource | Count |
|--------|-----------:|
| Total LUT | 19 |
| FDRE (FF) | 8 |
| CARRY4 | 2 |
| BUFG | 1 |
| IBUF | 23 |
| OBUF | 8 |
| **Cells** | **61** |
| LC estimate | ~13 |

### Wires

| Parameter | Core | With I/O |
|----------|-----:|------:|
| Wires | 21 | 35 |
| Wire bits | 76 | 112 |

## 3. Delays and Fmax

Calculated from the maximum cell delays of the XC6SLX9-2 (`-2`) without routing.

| Parameter | Delay | Estimate |
|----------|---------:|--------:|
| **Critical input → reg path** | **2.300 ns** | — |
| reg → reg path | — | — |
| reg → output (`reso_out[0..7]`) | 0.640 ns | — |

`rdrop_reso` is a single pipeline stage: `reso_out_reg` drives only the
`reso_out` output, so there are no internal reg → reg paths. Hence a
reg → reg Fmax estimate is not applicable for a standalone `rdrop_reso`.

### Critical Path (input → reg, 2.300 ns)

Chain: `reso_vadd[0]` (primary input) → LUT2 → CARRY4 → CARRY4 → LUT4 →
D of the `reso_out_reg` register.

| Stage | Delay |
|------|---------:|
| input `reso_vadd[0]` arrival | 0.000 ns |
| LUT2 `I1 → O` | 0.380 ns |
| CARRY4 `S[0] → CO[3]` | 0.340 ns |
| CARRY4 `CI/CYINIT → O[1]` | 0.460 ns |
| LUT4 `I3 → O` | 0.380 ns |
| FDRE setup D | 0.740 ns |
| **Total** | **2.300 ns** |

`reso_out` is driven directly from `reso_out_reg` (`FDRE`), so the reg →
output path contains only TCKO (0.640 ns).

## 4. Methodology and Limitations

* Synthesis was performed with Yosys 0.33 using `-family xc6s`; STA used the
  flattened JSON netlist of `rdrop_reso` and path analysis by
  `scripts/stats/sta_analyze_reso.py`.
* Yosys 0.33 built-in `sta` uses 7-series delays from `cells_sim.v` and has no
  timing arcs for `CARRY4`, `MUXF7`, `MUXF8`, so its result
  (1.114 ns for `rdrop_reso`) is not a valid estimate for XC6SLX9-2.
* `scripts/stats/xc6s_timing_cells.v` defines maximum delays for Spartan-6 `-2`
  cells per DS162: LUT/INV 0.38 ns, MUXF7 0.23 ns, MUXF8 0.04 ns,
  `CARRY4` (TOPCY/TAXCY/TBYP/TCIN), FDCE/FDRE (TCKO 0.64 ns, setup D 0.74 ns,
  setup CE 0.59 ns, setup R/CLR 0.49 ns).
* Routing delays, place-and-route, clock skew, and clock uncertainty are not
  taken into account. The stated delays are estimates based on cell delays;
  actual delays after routing in ISE will be higher.

## 5. Test Coverage

### 5.1 Base Testbench

| Testbench | Checks |
|---|---|
| `tb_rdrop_reso` | reset, 320 boundary cases across layers 0..15 (`byte < lay`, `==`, `>`, `vadd = 0/1/3C/FF`), 8-bit overflow, hold when `reso_en = 0`, reset priority, latency 1 cycle |

Real-data verification of the layer transformation is performed through the
`rdrop_reso_chain` testbenches (see `docs/stat/rdrop_reso_chain.md`).

## 6. Acceptance Criteria

- Base testbench passes without `$fatal`.
- Layer formula, overflow, hold, and reset are verified.
- Yosys synthesis is complete, resources are recorded.
- Yosys synthesis: Cells=30 (core) / 61 (with I/O), LCs≈13, input → reg delay 2.300 ns. ✅
