# rdrop_meta_tbl — Resource, Delay, and Fmax Statistics (XC6SLX9-2)

DUT: `src/rdrop_meta_tbl/rdrop_meta_tbl.v`  
FPGA: Xilinx Spartan-6 **XC6SLX9-2** (speed grade `-2`)  
Tools: Yosys 0.33, `synth_xilinx -family xc6s`, Yosys STA with a cell timing
model per DS162 (Table 39, maximum delays for `-2`).  
Status: implemented

## Reproduction

```bash
./scripts/stats/rdrop_meta_tbl.sh run
```

The script runs Yosys synthesis, built-in STA, STA with the XC6SLX9-2 timing model,
and critical path analysis. Artifacts are saved to:

* `build/stats/rdrop_meta_tbl_xc6s/yosys_synth_iopad.log` — with I/O pad;
* `build/stats/rdrop_meta_tbl_xc6s/yosys_synth_noiopad.log` — core without I/O;
* `build/stats/rdrop_meta_tbl_xc6s/yosys_sta_raw.log` — built-in Yosys STA;
* `build/stats/rdrop_meta_tbl_xc6s/yosys_sta_ds162.log` — STA with the XC6SLX9-2 timing model;
* `build/stats/rdrop_meta_tbl_xc6s/rdrop_meta_tbl_xc6s.json` — flattened netlist;
* `build/stats/rdrop_meta_tbl_xc6s/rdrop_meta_tbl_xc6s.v` — Verilog netlist;
* `build/stats/rdrop_meta_tbl_xc6s/sta_analyze.txt` — critical path report;
* `logs/rdrop_meta_tbl_stats.log` — run log.

Clearing artifacts:

```bash
./scripts/stats/rdrop_meta_tbl.sh clean
```

## 1. Purpose

`rdrop_meta_tbl` is a 32-byte (256-bit) meta table: `data_val` is written to
`metatbl[meta_idx[4:0]]` when `meta_wr && data_wr`; `rd_data = metatbl[rd_idx]`
is combinational; `rst` clears the whole table to 0. In `rdrop_fsm` eight
instances store per-layer meta masks (`8 × 256` bits).

## 2. Resources (Yosys Synthesis, XC6SLX9-2)

Synthesis: `synth_xilinx -family xc6s -top rdrop_meta_tbl`.

### Core (without I/O pad)

| Resource | Count |
|--------|-----------:|
| LUT2 | 59 |
| LUT3 | 32 |
| LUT6 | 72 |
| **Total LUT** | **163** |
| FDCE (FF, async reset) | 256 |
| BUFG | 1 |
| **Cells** | **420** |
| LC estimate | 118 |

### With I/O pad

| Resource | Count |
|--------|-----------:|
| Total LUT | 163 |
| FDCE (FF) | 256 |
| BUFG | 1 |
| IBUF | 25 |
| OBUF | 8 |
| **Cells** | **453** |
| LC estimate | 118 |

### Wires

| Parameter | Core | With I/O |
|----------|-----:|------:|
| Wires | 138 | 151 |
| Wire bits | 516 | 607 |

## 3. Delays and Fmax

Calculated from the maximum cell delays of the XC6SLX9-2 (`-2`) without routing.

| Parameter | Delay | Estimate |
|----------|---------:|--------:|
| reg → reg path | — | not applicable (no internal reg → reg paths) |
| **Critical input → reg path** | **1.730 ns** | — |
| reg → output (`metatbl[31][0]` → `rd_data[0]`) | 1.780 ns | — |

`rdrop_meta_tbl` has no internal reg → reg paths: the table is written from
primary inputs and read combinationally, so a reg → reg Fmax estimate is not
applicable for the standalone module.

### Critical Input → Reg Path (1.730 ns)

Chain: `meta_wr` (primary input) → LUT2 → LUT2 → LUT2 → CE of the `FDCE`
register (write-enable decode).

| Stage | Delay |
|------|---------:|
| input `meta_wr` arrival | 0.000 ns |
| LUT2 `I0 → O` | 0.380 ns |
| LUT2 `I0 → O` | 0.380 ns |
| LUT2 `I1 → O` | 0.380 ns |
| FDCE setup CE | 0.590 ns |
| **Total** | **1.730 ns** |

### Reg → Output Path (1.780 ns)

The combinational 32:1 read multiplexer from `metatbl[31][0]` to `rd_data[0]`
takes 1.780 ns (TCKO 0.640 ns + three LUT levels 3 × 0.380 ns).

## 4. Methodology and Limitations

* Synthesis was performed with Yosys 0.33 using `-family xc6s`; STA used the
  flattened JSON netlist of `rdrop_meta_tbl` and path analysis by
  `scripts/stats/sta_analyze.py` (supports modules without reg → reg paths).
* Yosys 0.33 built-in `sta` reports 2.455 ns; it uses 7-series delays from
  `cells_sim.v` and is not a valid estimate for XC6SLX9-2.
* The table is implemented as 256 FDCE registers (asynchronous reset prevents
  BRAM inference); this matches the `rdrop_top` FF count (8 × 256 = 2048 FF).
* `scripts/stats/xc6s_timing_cells.v` defines maximum delays for Spartan-6 `-2`
  cells per DS162: LUT/INV 0.38 ns, MUXF7 0.23 ns, MUXF8 0.04 ns,
  `CARRY4` (TOPCY/TAXCY/TBYP/TCIN), FDCE/FDRE (TCKO 0.64 ns, setup D 0.74 ns,
  setup CE 0.59 ns, setup R/CLR 0.49 ns).
* Routing delays, place-and-route, clock skew, and clock uncertainty are not
  taken into account. The stated delays are estimates based on cell delays;
  actual delays after routing in ISE will be higher.

## 5. Test Coverage

| Testbench | Checks |
|---|---|
| `tb_rdrop_meta_tbl` | reset clears the table, write/read at indices 0, 5, 31, write blocked without `data_wr` or `meta_wr` |
| `tb_rdrop_meta_tbl_qwen35_*` (4 examples) | real-data table contents for 0.8b, 2b, 4b, 9b examples |

Runners: `./scripts/rdrop_meta_tbl/run_test_rdrop_meta_tbl.sh sim` and
`./scripts/rdrop_meta_tbl/run_test_rdrop_meta_tbl_qwen35_*.sh sim`.

## 6. Acceptance Criteria

- Base and real-data testbenches pass without `$fatal`.
- Write gating, addressing, reset, and combinational read are verified.
- Yosys synthesis is complete, resources are recorded.
- Yosys synthesis: Cells=420 (core) / 453 (with I/O), LCs=118, input → reg 1.730 ns. ✅
