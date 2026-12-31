# rdrop_layer_ptr — Resource and Synthesis Statistics (xc6s)

Date: 2026-12-30  
DUT: `src/rdrop_layer_ptr/rdrop_layer_ptr.v`  
Yosys: 0.33 (git sha1 2584903a060)  
Target FPGA: Xilinx Spartan-6 (xc6s)  
Status: implemented (three 10-bit pointers per layer; tested standalone)

## Reproduction

There is no dedicated `scripts/stats/rdrop_layer_ptr.sh` script in the
repository. The resource figures below were obtained with a manual Yosys 0.33
run on 2026-12-30; timing analysis was not performed.

## 1. Purpose

`rdrop_layer_ptr` stores three independent 10-bit pointers (`premeta`, `meta`,
`vals`) per layer. Each pointer can be loaded with `set_addr_*` or incremented
with `incptr_*`; `set_addr_*` has priority over `incptr_*`. Outputs are
combinational.

## 2. Resources (Yosys Synthesis, XC6SLX9-2)

### Core (without I/O pads)

| Resource | Count |
|---|---:|
| FDRE (registers) | 30 |
| CARRY4 (addition carry) | 9 |
| LUT5 (multiplexer logic) | 30 |
| INV (inverters) | 3 |
| BUFG (clock buffer) | 1 |
| **Total cells (core)** | **73** |
| **Estimated LC** | **~30** |

### With I/O pads (ybufg + IBUF/OBUF)

| Resource | Count |
|---|---:|
| FDRE | 30 |
| CARRY4 | 9 |
| LUT5 | 30 |
| INV | 3 |
| BUFG | 1 |
| IBUF (inputs: clk, rst, inaddr[9:0], set_addr_*, incptr_*) | 18 |
| OBUF (outputs: addr_pre[9:0], addr_meta[9:0], addr_vals[9:0]) | 30 |
| **Total cells (with I/O)** | **121** |

### Notes

- **30 FDRE** = 3 channels × 10-bit pointer registers.
- **9 CARRY4** = 3 channels × 3 CARRY4 per 10-bit incrementer.
- **30 LUT5** = priority logic (`set_addr` > `incptr`) and multiplexers for 3 channels.
- **3 INV** = inversion for enable/priority control.
- **1 BUFG** = global clock buffer.

## 3. Test Coverage

| Testbench | Checks |
|---|---|
| `tb_rdrop_layer_ptr` | reset, `set_addr_pre/meta/vals`, `incptr_pre/meta/vals`, set priority over increment, multiple increments, 10-bit wrap-around, independence of channels, hold, reset during operation |

Runner: `./scripts/rdrop_layer_ptr/run_test_rdrop_layer_ptr.sh sim`.

## 4. Acceptance Criteria

- Base testbench passes without `$fatal`.
- Pointer reset, load, increment, priority, and wrap-around behavior are verified.
- Yosys synthesis completes without errors; resources are recorded. Timing analysis is not included yet.
