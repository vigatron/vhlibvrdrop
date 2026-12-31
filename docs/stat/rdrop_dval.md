# rdrop_dval — Resource, Delay, and Fmax Statistics (XC6SLX9-2)

DUT: `src/rdrop_dval/rdrop_dval.v`  
FPGA: Xilinx Spartan-6 **XC6SLX9-2** (speed grade `-2`)  
Tools: Yosys 0.33, `synth_xilinx -family xc6s`, Yosys STA with a cell timing
model per DS162 (Table 39, maximum delays for `-2`).  
Status: implemented

## Reproduction

```bash
./scripts/stats/rdrop_dval.sh run
```

The script runs Yosys synthesis, built-in STA, STA with the XC6SLX9-2 timing model,
and critical path analysis. Artifacts are saved to:

* `build/stats/rdrop_dval_xc6s/yosys_synth_iopad.log` — with I/O pad;
* `build/stats/rdrop_dval_xc6s/yosys_synth_noiopad.log` — core without I/O;
* `build/stats/rdrop_dval_xc6s/yosys_sta_raw.log` — built-in Yosys STA;
* `build/stats/rdrop_dval_xc6s/yosys_sta_ds162.log` — STA with the XC6SLX9-2 timing model;
* `build/stats/rdrop_dval_xc6s/rdrop_dval_xc6s.json` — flattened netlist;
* `build/stats/rdrop_dval_xc6s/rdrop_dval_xc6s.v` — Verilog netlist;
* `build/stats/rdrop_dval_xc6s/sta_analyze.txt` — critical path report;
* `logs/rdrop_dval_stats.log` — run log.

Clearing artifacts:

```bash
./scripts/stats/rdrop_dval.sh clean
```

## 1. Purpose

`rdrop_dval` is a two-stage 8-bit register with a write buffer:
`val_buff` captures `inval` on `wr`, `val` copies `val_buff` on `update`,
and `outval` is driven directly by `val`. In `rdrop_top` eight instances
capture the VAL stream per layer for monitoring (`dval_out[0..7]`).

## 2. Resources (Yosys Synthesis, XC6SLX9-2)

Synthesis: `synth_xilinx -family xc6s -top rdrop_dval`.

### Core (without I/O pad)

| Resource | Count |
|--------|-----------:|
| FDCE (FF, async reset) | 16 |
| BUFG | 1 |
| **Cells** | **17** |

### With I/O pad

| Resource | Count |
|--------|-----------:|
| FDCE (FF) | 16 |
| BUFG | 1 |
| IBUF | 12 |
| OBUF | 8 |
| **Cells** | **37** |

### Wires

| Parameter | Core | With I/O |
|----------|-----:|------:|
| Wires | 9 | 20 |
| Wire bits | 37 | 84 |

## 3. Delays and Fmax

Calculated from the maximum cell delays of the XC6SLX9-2 (`-2`) without routing.

| Parameter | Delay | Estimate |
|----------|---------:|--------:|
| **Critical reg → reg path** | **1.380 ns** | **Fmax ≤ 724.6 MHz** |
| input → reg (`inval[0]` → D of `val_buff[0]`) | 0.740 ns | — |
| reg → output (`val[0..7]` → `outval[0..7]`) | 0.640 ns | — |

### Critical Path

Chain: `val_buff[0]` (FDCE) → `val[0]` D (FDCE). There is no combinational
logic between the two register stages.

| Stage | Delay |
|------|---------:|
| FDCE TCKO (`val_buff[0]`) | 0.640 ns |
| FDCE setup D (`val[0]`) | 0.740 ns |
| **Total** | **1.380 ns** |

`outval` is driven directly from `val` (`FDCE`), so the reg → output path
contains only TCKO (0.640 ns).

## 4. Methodology and Limitations

* Synthesis was performed with Yosys 0.33 using `-family xc6s`; STA used the
  flattened JSON netlist of `rdrop_dval` and path analysis by
  `scripts/stats/sta_analyze.py`.
* Yosys 0.33 built-in `sta` reports 0.764 ns and warns that the critical path
  does not terminate in a recognized endpoint; it is not used as an Fmax
  estimate.
* `scripts/stats/xc6s_timing_cells.v` defines maximum delays for Spartan-6 `-2`
  cells per DS162: LUT/INV 0.38 ns, MUXF7 0.23 ns, MUXF8 0.04 ns,
  `CARRY4` (TOPCY/TAXCY/TBYP/TCIN), FDCE/FDRE (TCKO 0.64 ns, setup D 0.74 ns,
  setup CE 0.59 ns, setup R/CLR 0.49 ns).
* Routing delays, place-and-route, clock skew, and clock uncertainty are not
  taken into account. The stated Fmax is an upper-bound estimate based on cell
  delays; the actual Fmax after routing in ISE will be lower.

## 5. Test Coverage

| Testbench | Checks |
|---|---|
| `tb_rdrop_dval` | reset, write only (`wr` without `update`), update only, simultaneous `wr` + `update`, sequence of writes/updates, reset during operation |

Runner: `./scripts/rdrop_dval/run_test_rdrop_dval.sh sim`.

## 6. Acceptance Criteria

- Base testbench passes without `$fatal`.
- Two-stage register behavior, simultaneous `wr`/`update`, and reset are verified.
- Yosys synthesis is complete, resources are recorded.
- Yosys synthesis: Cells=17 (core) / 37 (with I/O), Fmax ≤ 724.6 MHz. ✅
