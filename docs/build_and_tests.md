# Building and Testing

## Requirements

- `iverilog` (SystemVerilog-2012) and `vvp` — simulation;
- `gtkwave` — viewing waveforms (`wave` mode and `scripts/gtkwave.sh`, optional);
- `yosys` and `python3` — synthesis statistics (`scripts/stats/*.sh`).

Running the testbenches:

```sh
./scripts/rdrop_reso/run_test_rdrop_reso.sh sim
./scripts/rdrop_reso_chain/run_test_rdrop_reso_chain.sh sim
./scripts/rdrop_meta_idxs/run_test_rdrop_meta_idxs.sh sim
./scripts/rdrop_meta_tbl/run_test_rdrop_meta_tbl.sh sim
./scripts/rdrop_layer_ptr/run_test_rdrop_layer_ptr.sh sim
./scripts/rdrop_dval/run_test_rdrop_dval.sh sim
./scripts/rdrop_fsm/run_test_rdrop_fsm.sh sim
./scripts/rdrop_top/run_test.sh sim
```

For most modules there are also real-data scripts of the form
`./scripts/<dut>/run_test_<tb>_qwen35_*.sh sim` (for example,
`./scripts/rdrop_fsm/run_test_rdrop_fsm_qwen35_08b_1024.sh sim`).
`rdrop_layer_ptr` has only the base runner, and `rdrop_top` uses the single
standalone `run_test.sh` described below.

`scripts/rdrop_top/run_test.sh` is standalone (does not use `scripts/tb_lib.sh`;
it prepares the `tmp/qwen35_08b_1024_rdrp_tbl.hex` fixture for the debug
handshake test) and runs the 4 integration examples
(`tb_rdrop_top_qwen35_08b_1024`, `2b_2048`, `4b_2560`, `9b_4096`) plus the
block-handshake test `tb_rdrop_top_block_handshake`. The example testbenches
load `rdrp_tbl.bin` through the real `datatbl`/`datatblen` interface and
compare the decoded stream with `rdrp_src.bin` byte-for-byte (on-the-fly upval
engine). A testbench failure exits with `$fatal` (non-zero return code).

Test data preparation (including generation of `tmp/*.hex` for `rdrop_fsm`) is
described in `docs/examples_bin.md`.

Modes: `sim` — build and simulate (the testbench creates a VCD), `wave` — open an
existing VCD/GTKWave session (a prior `sim` run is required),
`clean` — remove artifacts, `help` — show help. Simulation artifacts are placed in `build/`
(`.vvp`, `.vcd`); synthesis statistics script run logs are in `logs/`.

## Automated Checks (CI)

CI scripts use only Python 3 standard library and `iverilog`:

```sh
python3 tests/test_build.py -v   # compile/elaborate every DUT (iverilog -g2005)
python3 tests/test_tb.py -v      # run all scripts/*/run_test_*.sh and run_test.sh sim
```

`tests/test_tb.py` discovers all `scripts/*/run_test_*.sh` and
`scripts/*/run_test.sh` runners (including `scripts/rdrop_top/run_test.sh`),
prepares the required `tmp/*.hex` fixtures automatically via
`scripts/bin2hex.py`, and checks that every `examples/*/rdrop` directory has a
corresponding `rdrop_top` example testbench. The GitHub Actions workflow is
defined in `.github/workflows/ci.yml`.

## Synthesis Statistics

Scripts in `scripts/stats/` reproduce the resource and delay reports from
`docs/stat/`:

```sh
./scripts/stats/rdrop_fsm.sh run
./scripts/stats/rdrop_meta_idxs.sh run
./scripts/stats/rdrop_meta_tbl.sh run
./scripts/stats/rdrop_dval.sh run
./scripts/stats/rdrop_reso.sh run
./scripts/stats/rdrop_reso_chain.sh run
./scripts/stats/rdrop_top.sh run
```

Each script supports `run`, `clean`, and `help`. Synthesis/STA artifacts are
written to `build/stats/<dut>_xc6s/`, run logs to `logs/<dut>_stats.log`.

## GTKWave

Saved sessions exist for `rdrop_fsm`, `rdrop_meta_idxs`, `rdrop_dval`,
`rdrop_layer_ptr`, `rdrop_reso_chain`, and `rdrop_top`; the VCD must first be
produced by `sim`. Sessions are opened via `./scripts/gtkwave.sh <name>` or the
testbench `wave` mode:

```sh
./scripts/gtkwave.sh tb_rdrop_fsm_qwen35_08b_1024
```

`scripts/gen_visual.sh` generates/regenerates sessions for `rdrop_fsm`,
`rdrop_reso_chain`, and `rdrop_top`:

```sh
./scripts/gen_visual.sh [all|rdrop_fsm|rdrop_reso_chain|rdrop_top] [name]
```

`rdrop_top` sessions (`visual/rdrop_top/*.gtkw`) are generated for the 4
integration examples (`tb_rdrop_top_qwen35_*`) and
`tb_rdrop_top_block_handshake` (5 files).

Sessions for `rdrop_meta_idxs` (`visual/rdrop_meta_idxs/*.gtkw`),
`rdrop_dval` (`visual/rdrop_dval/tb_rdrop_dval.gtkw`), and `rdrop_layer_ptr`
(`visual/rdrop_layer_ptr/rdrop_layer_ptr_tb.gtkw`) are maintained manually.
