# rdrop_fsm — Resource, Delay, and Fmax Statistics (XC6SLX9-2)

DUT: `src/rdrop_fsm/rdrop_fsm.v` (with `rdrop_meta_idxs`, `rdrop_meta_tbl`,
`rdrop_layer_ptr`; 8 instances of `rdrop_meta_tbl` and `rdrop_layer_ptr`)  
FPGA: Xilinx Spartan-6 **XC6SLX9-2** (speed grade `-2`)  
Tools: Yosys 0.33, `synth_xilinx -family xc6s`, Yosys STA with a cell timing
model per DS162 (Table 39, maximum delays for `-2`).  
Status: implemented (multi-block FSM, meta read port and `addr_vals0..7`)

## Reproduction

```bash
./scripts/stats/rdrop_fsm.sh run
```

The script runs Yosys synthesis, built-in STA, STA with the XC6SLX9-2 timing model,
and critical path analysis. Artifacts are saved to:

* `build/stats/rdrop_fsm_xc6s/` — Yosys logs, JSON/Verilog netlists, STA report;
* `logs/rdrop_fsm_stats.log` — run log.

Clearing artifacts:

```bash
./scripts/stats/rdrop_fsm.sh clean
```

## Resources

Synthesis: `synth_xilinx -family xc6s -top rdrop_fsm`, flattened.

| Resource | Core (without I/O pad) | With I/O pad |
|---|---:|---:|
| LUT1 | 4 | 4 |
| LUT2 | 621 | 621 |
| LUT3 | 313 | 313 |
| LUT4 | 68 | 68 |
| LUT5 | 296 | 296 |
| LUT6 | 681 | 681 |
| **Total LUT** | **1983** | **1983** |
| FDCE (FF, async reset) | 2288 | 2288 |
| FDRE (FF, sync reset/enable) | 240 | 240 |
| FDPE (FF) | 2 | 2 |
| **Total FF** | **2530** | **2530** |
| CARRY4 | 93 | 93 |
| MUXF7 | 40 | 40 |
| MUXF8 | 13 | 13 |
| INV | 37 | 37 |
| BUFG | 1 | 1 |
| IBUF | — | 17 |
| OBUF | — | 204 |
| `$print` | 1 | 1 |
| **Cells** | **4698** | **4919** |
| LC estimate | 1478 | 1478 |

### Wires

| Parameter | Core | With I/O |
|----------|-----:|------:|
| Wires | 2077 | 2102 |
| Wire bits | 8208 | 8324 |

Notes:

* Most FF and LUT resources come from the internal 8×`rdrop_meta_tbl`
  (8 × 256 = 2048 FDCE, mapped to registers because of the asynchronous reset)
  and 8×`rdrop_layer_ptr` (8 × 30 = 240 FDRE).
* Hierarchy: `rdrop_fsm` (1), `rdrop_meta_idxs` (1), `rdrop_meta_tbl` (8),
  `rdrop_layer_ptr` (8).

## Delays and Fmax

Calculated from the maximum cell delays of the XC6SLX9-2 (`-2`) without routing.

| Parameter | Delay | Estimate |
|---|---:|---:|
| **Critical reg → reg path** | **4.300 ns** | **Fmax ≤ 232.6 MHz** |
| 2nd reg → reg path (`bcnt[6]` → `...slice$12109.D`) | 4.037 ns | ~247.7 MHz |
| input → reg (`bramL_rdata_b` → `popcnt_acc`) | 3.060 ns | — |
| reg → output (`bcnt[6]` → `bramL_re_b`) | 2.917 ns | — |

### Critical Path

Chain: `layers[1]` → subtraction `layers - 1` and comparison in `SUB_READ_VALS` →
D input of an internal `rdrop_fsm` register (`...slice$12100.D`).

| Stage | Delay |
|---|---:|
| FDCE TCKO (`layers[1]`) | 0.640 ns |
| INV | 0.380 ns |
| CARRY4 `S[1] → CO[3]` | 0.330 ns |
| CARRY4 `CI/CYINIT → O[1]` | 0.460 ns |
| LUT4 | 0.380 ns |
| LUT6 | 0.380 ns |
| LUT6 | 0.380 ns |
| LUT6 | 0.380 ns |
| MUXF7 | 0.230 ns |
| FDCE setup D | 0.740 ns |
| **Total** | **4.300 ns** |

The main contributor to the critical path is the combinational computation of
`layers - 1` and the comparison `layer_idx == layers - 1` in state `SUB_READ_VALS`.

## Methodology and Limitations

* Synthesis was performed with Yosys 0.33 using `-family xc6s`; STA used the
  flattened JSON netlist of `rdrop_fsm` and path analysis by
  `scripts/stats/sta_analyze.py`.
* Yosys 0.33 built-in `sta` uses 7-series delays from `cells_sim.v` and has no
  timing arcs for `CARRY4`, `MUXF7`, `MUXF8`, so its result
  (3.101 ns in `rdrop_fsm`; submodules `rdrop_meta_idxs` 3.974 ns,
  `rdrop_meta_tbl` 2.455 ns, `rdrop_layer_ptr` 0.934 ns) is not a valid Fmax
  estimate for XC6SLX9-2.
* `scripts/stats/xc6s_timing_cells.v` defines maximum delays for Spartan-6 `-2`
  cells per DS162: LUT/INV 0.38 ns, MUXF7 0.23 ns, MUXF8 0.04 ns,
  `CARRY4` (TOPCY/TAXCY/TBYP/TCIN), FDCE/FDRE (TCKO 0.64 ns, setup D 0.74 ns,
  setup CE 0.59 ns).
* Routing delays, place-and-route, clock skew, and clock uncertainty are not
  taken into account. The stated Fmax is an upper-bound estimate based on cell
  delays; the actual Fmax after routing in ISE will be lower.

## Test Coverage

| Testbench | Checks |
|---|---|
| `tb_rdrop_fsm` | base multi-block FSM run, VAL stream, `BLOCK_DONE`, `err_code=0` |
| `tb_rdrop_fsm_control` | `layers=0` and `layers>8` errors, `busy`/`done` contract, repeated `start` |
| `tb_rdrop_fsm_exact_1024` | table exactly 1024 bytes (last address 1023), no overflow |
| `tb_rdrop_fsm_max_layer` | full 32-byte `meta` / 256-byte `vals` layer |
| `tb_rdrop_fsm_overflow` | table beyond 1024 bytes -> `ERR_TABLE_OVERFLOW` |
| `tb_rdrop_fsm_qwen35_*` (4 examples) | real tables: layer count and total bytes match `docs/exampledump/` |

Runners: `./scripts/rdrop_fsm/run_test_rdrop_fsm*.sh sim`.

## Acceptance Criteria

- All base and real-data testbenches pass without `$fatal`.
- FSM reaches `BLOCK_DONE`, `err_code` is correct, and `blocknr`/`nxt` and VAL stream behavior are verified.
- Yosys synthesis is complete, resources are recorded.
