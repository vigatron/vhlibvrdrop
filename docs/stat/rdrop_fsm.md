# rdrop_fsm — Resource, Delay, and Fmax Statistics (XC6SLX9-2)

DUT: `src/rdrop_fsm/rdrop_fsm.v`  
FPGA: Xilinx Spartan-6 **XC6SLX9-2** (speed grade `-2`)  
Tools: Yosys 0.33, `synth_xilinx -family xc6s`, Yosys STA with a cell timing
model per DS162 (Table 39, maximum delays for `-2`).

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

Synthesis: `synth_xilinx -family xc6s -top rdrop_fsm`.

| Resource | Core (without I/O pad) | With I/O pad |
|---|---:|---:|
| LUT2 | 22 | 22 |
| LUT3 | 12 | 12 |
| LUT4 | 7 | 7 |
| LUT5 | 31 | 31 |
| LUT6 | 62 | 62 |
| **Total LUT** | **134** | **134** |
| FDCE (FF) | 70 | 70 |
| CARRY4 | 15 | 15 |
| MUXF7 | 15 | 15 |
| MUXF8 | 5 | 5 |
| INV | 10 | 10 |
| BUFG | 1 | 1 |
| IBUF | — | 19 |
| OBUF | — | 70 |
| **Cells** | **250** | **339** |
| LC estimate | ~114 | ~114 |

## Delays and Fmax

Calculated from the maximum cell delays of the XC6SLX9-2 (`-2`) without routing.

| Parameter | Delay | Estimate |
|---|---:|---:|
| **Critical reg → reg path** | **4.790 ns** | **Fmax ≤ 208.8 MHz** |
| 2nd reg → reg path (`popcnt_acc → popcnt_sum`) | 3.090 ns | ~323.6 MHz |
| input → reg (`bramL_rdata_b → popcnt_acc`) | 3.060 ns | — |
| reg → output (`bcnt → bramL_re_b`) | 2.147 ns | — |

### Critical Path

Chain: `layers[1]` → subtraction `layers - 1` → `next_state` → D/CE of the registers
`popcnt_acc`, `busy`, `done`, `bcnt` (endpoint variants with the same arrival time).

| Stage | Delay |
|---|---:|
| FDCE TCKO (`layers[1]`) | 0.640 ns |
| INV | 0.380 ns |
| CARRY4 `S[1] → CO[3]` | 0.330 ns |
| CARRY4 `CI/CYINIT → O[2]` | 0.410 ns |
| LUT6 | 0.380 ns |
| MUXF7 | 0.230 ns |
| MUXF8 | 0.040 ns |
| LUT5 | 0.380 ns |
| MUXF7 | 0.230 ns |
| MUXF8 | 0.040 ns |
| LUT6 | 0.380 ns |
| MUXF7 | 0.230 ns |
| LUT5 | 0.380 ns |
| FDCE setup D | 0.740 ns |
| **Total** | **4.790 ns** |

The main contributor to the critical path is the combinational computation of
`layers - 1` and the comparison `layer_idx == layers - 1` in state `ST_READ_VALS`.

## Methodology and Limitations

* Synthesis was performed with Yosys 0.33 using `-family xc6s`; STA used the JSON
  netlist of `rdrop_fsm` and path analysis by `scripts/stats/sta_analyze.py`.
* Yosys 0.33 built-in `sta` uses 7-series delays from `cells_sim.v` and has no
  timing arcs for `CARRY4`, `MUXF7`, `MUXF8`, so its result
  (3.249 ns along the path from asynchronous `rst`, 2.884 ns after input fixing) is
  not a valid Fmax estimate for XC6SLX9-2.
* `scripts/stats/xc6s_timing_cells.v` defines maximum delays for Spartan-6 `-2`
  cells per DS162: LUT/INV 0.38 ns, MUXF7 0.23 ns, MUXF8 0.04 ns,
  `CARRY4` (TOPCY/TAXCY/TBYP/TCIN), FDCE (TCKO 0.64 ns, setup D 0.74 ns,
  setup CE 0.59 ns).
* Routing delays, place-and-route, clock skew, and clock uncertainty are not
  taken into account. The stated Fmax is an upper-bound estimate based on cell
  delays; the actual Fmax after routing in ISE will be lower.
