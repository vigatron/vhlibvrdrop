# rdrop_top — Resource, Delay, and Fmax Statistics (XC6SLX9-2)

DUT: `src/rdrop_top/rdrop_top.v` (with `rdrop_fsm`, `rdrop_meta_idxs`,
`rdrop_meta_tbl`, `rdrop_layer_ptr`, `rdrop_dval`, `rdrop_reso`,
`rdrop_reso_chain`, `DPORT_RAM_1024x8`)  
FPGA: Xilinx Spartan-6 **XC6SLX9-2** (speed grade `-2`)  
Tools: Yosys 0.33, `synth_xilinx -family xc6s`, Yosys STA with a cell timing
model per DS162 (Table 39, maximum delays for `-2`).  
Status: implemented (on-the-fly upval engine, 4/4 examples pass byte-for-byte)

## Reproduction

```bash
./scripts/stats/rdrop_top.sh run
```

The script runs Yosys synthesis, built-in STA, STA with the XC6SLX9-2 timing model,
and critical path analysis. Artifacts are saved to:

* `build/stats/rdrop_top_xc6s/yosys_synth_iopad.log` — with I/O pad;
* `build/stats/rdrop_top_xc6s/yosys_synth_noiopad.log` — core without I/O;
* `build/stats/rdrop_top_xc6s/yosys_sta_raw.log` — built-in Yosys STA;
* `build/stats/rdrop_top_xc6s/yosys_sta_ds162.log` — STA with the XC6SLX9-2 timing model;
* `build/stats/rdrop_top_xc6s/rdrop_top_xc6s.json` — flattened netlist;
* `build/stats/rdrop_top_xc6s/rdrop_top_xc6s.v` — Verilog netlist;
* `build/stats/rdrop_top_xc6s/sta_analyze.txt` — critical path report;
* `logs/rdrop_top_stats.log` — run log.

Clearing artifacts:

```bash
./scripts/stats/rdrop_top.sh clean
```

## 1. Purpose

`rdrop_top` parses the packed table `rdrp_tbl.bin` (left BRAM
`DPORT_RAM_1024x8`, port A load / port B read by `rdrop_fsm`), computes per-cell
`upval` on the fly from `meta_tbl` masks and `layer_ptr` base addresses
(prefetching the next 32-byte cell during decoding), and restores the original
stream `rdrp_src.bin` through the 8-stage `rdrop_reso_chain` with block
handshake (`ready`, `bsize`) and 8-cycle pipeline drain.

## 2. Resources (Yosys Synthesis, XC6SLX9-2)

Synthesis: `synth_xilinx -family xc6s -top rdrop_top`, flattened.

### Core (without I/O pad)

| Resource | Count |
|---|---:|
| LUT1 | 4 |
| LUT2 | 811 |
| LUT3 | 361 |
| LUT4 | 172 |
| LUT5 | 372 |
| LUT6 | 824 |
| **Total LUT** | **2544** |
| FDCE (FF, async reset) | 2288 |
| FDRE (FF, sync reset/enable) | 822 |
| FDPE | 2 |
| FDSE | 3 |
| **Total FF** | **3115** |
| CARRY4 | 122 |
| MUXF7 | 83 |
| MUXF8 | 21 |
| INV | 46 |
| BUFG | 1 |
| RAMB8BWER (BRAM) | 1 |
| **Cells (incl. `$print`)** | **5934** |
| LC estimate | 1868 |

### With I/O pad

| Resource | Count |
|---|---:|
| LUT1..LUT6 | same as core (2544 total) |
| FF (FDCE/FDRE/FDPE/FDSE) | same as core (3115 total) |
| CARRY4 | 122 |
| MUXF7 / MUXF8 | 83 / 21 |
| INV | 46 |
| BUFG | 1 |
| RAMB8BWER | 1 |
| IBUF | 25 |
| OBUF | 20 |
| **Cells (incl. `$print`)** | **5979** |
| LC estimate | 1868 |

Notes:

* The left BRAM maps to one `RAMB8BWER`; the right BRAM is not instantiated.
* 8×`rdrop_meta_tbl` (8 × 32 × 8 = 2048 bits) are mapped to `FDCE`
  registers because of the asynchronous reset loop; this dominates the FF
  count. Converting the reset to a synchronous clear / write-enable scheme
  would allow distributed RAM (LUTRAM) inference if resources become critical.

## 3. Delays and Fmax

Calculated from the maximum cell delays of the XC6SLX9-2 (`-2`) without routing.

| Parameter | Delay | Estimate |
|---|---:|---:|
| **Critical reg → reg path** | **4.770 ns** | **Fmax ≤ 209.6 MHz** |
| 2nd reg → reg path (`rdrop_fsm` `meta_idxs.remaining → next`) | 4.360 ns | ~229.4 MHz |
| 3rd reg → reg path (`rdrop_fsm.layers → next`) | 4.340 ns | ~230.4 MHz |
| input → reg | 3.060 ns | — |
| reg → output (`dataout`) | 0.640 ns | — |

### Critical Path

Chain: `pf_cell[3]` → prefetch cell/meta mask mux and `upval` control logic →
D input of an internal top-level FF (endpoint `...slice$11516.D`).

| Stage | Delay |
|---|---:|
| FDRE TCKO (`pf_cell[3]`) | 0.640 ns |
| LUT6 | 0.380 ns |
| LUT3 | 0.380 ns |
| LUT6 | 0.380 ns |
| LUT3 | 0.380 ns |
| MUXF7 | 0.230 ns |
| LUT3 | 0.380 ns |
| MUXF7 | 0.230 ns |
| LUT6 | 0.380 ns |
| MUXF7 | 0.230 ns |
| MUXF8 | 0.040 ns |
| LUT6 | 0.380 ns |
| FDCE setup D | 0.740 ns |
| **Total** | **4.770 ns** |

The main contributor is the combinational path from the prefetch cell counter
`pf_cell` through the `meta_tbl` byte mux / bit selection and prefetch/upval
control logic.

## 4. Methodology and Limitations

* Synthesis was performed with Yosys 0.33 using `-family xc6s`; STA used the
  flattened JSON netlist of `rdrop_top` and path analysis by
  `scripts/stats/sta_analyze.py` (support for `FDCE/FDRE/FDPE/FDSE` and module
  selection).
* `scripts/stats/xc6s_timing_cells.v` defines maximum delays for Spartan-6 `-2`
  cells per DS162: LUT/INV 0.38 ns, MUXF7 0.23 ns, MUXF8 0.04 ns,
  `CARRY4` (TOPCY/TAXCY/TBYP/TCIN), FF (TCKO 0.64 ns, setup D 0.74 ns,
  setup CE 0.59 ns).
* `RAMB8BWER` and `$print` cells have no timing arcs in the analysis model.
* Routing delays, place-and-route, clock skew, and clock uncertainty are not
  taken into account. The stated Fmax is an upper-bound estimate based on cell
  delays; the actual Fmax after routing in ISE will be lower.
* Yosys 0.33 built-in `sta` uses 7-series delays from `cells_sim.v` and has no
  timing arcs for `CARRY4`, `MUXF7`, `MUXF8`; its result is kept for comparison
  only and is not a valid Fmax estimate for XC6SLX9-2.

## 5. Test Coverage

| Testbench | Checks |
|---|---|
| `tb_rdrop_top_qwen35_*` (4 examples) | table load through `datatbl`/`datatblen`, multi-block FSM, on-the-fly upval engine, block handshake, byte-for-byte match with `rdrp_src.bin` |
| `tb_rdrop_top_block_handshake` | debug handshake test: `ready` transitions and byte count for 128 synthetic bytes (no `rdrp_src.bin` comparison) |

Runner: `./scripts/rdrop_top/run_test.sh sim`.

## 6. Acceptance Criteria

- All 4 integration examples match `rdrp_src.bin` byte-for-byte.
- Base block-handshake test passes without `$fatal`.
- Yosys synthesis is complete, resources are recorded.
