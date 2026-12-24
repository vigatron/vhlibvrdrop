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
./scripts/rdrop_fsm/run_test_rdrop_fsm.sh sim
```

For each module there are also real-data scripts of the form
`./scripts/<dut>/run_test_<tb>_qwen35_*.sh sim` (for example,
`./scripts/rdrop_fsm/run_test_rdrop_fsm_qwen35_08b_1024.sh sim`).

Test data preparation (including generation of `tmp/*.hex` for `rdrop_fsm`) is
described in `docs/examples_bin.md`.

Modes: `sim` — build and simulate (the testbench creates a VCD), `wave` — open an
existing VCD/GTKWave session (a prior `sim` run is required),
`clean` — remove artifacts, `help` — show help. Simulation artifacts are placed in `build/`
(`.vvp`, `.vcd`); synthesis statistics script run logs are in `logs/`.
A testbench failure terminates via `$fatal` with a non-zero exit code.

## Automated Checks (CI)

CI scripts use only Python 3 standard library and `iverilog`:

```sh
python3 tests/test_build.py -v   # compile/elaborate every DUT (iverilog -g2005)
python3 tests/test_tb.py -v      # run all scripts/*/run_test_*.sh sim
```

`tests/test_tb.py` prepares the required `tmp/*.hex` fixtures automatically via
`scripts/bin2hex.py`. The GitHub Actions workflow is defined in
`.github/workflows/ci.yml`.

## Synthesis Statistics

Scripts in `scripts/stats/` reproduce the resource and delay reports from
`docs/stat/`:

```sh
./scripts/stats/rdrop_fsm.sh run
./scripts/stats/rdrop_meta_idxs.sh run
./scripts/stats/rdrop_reso.sh run
./scripts/stats/rdrop_reso_chain.sh run
```

Each script supports `run`, `clean`, and `help`. Synthesis/STA artifacts are
written to `build/stats/<dut>_xc6s/`, run logs to `logs/<dut>_stats.log`.

## GTKWave

Saved sessions exist for `rdrop_fsm`, `rdrop_meta_idxs`, and
`rdrop_reso_chain`; the VCD must first be produced by `sim`. Sessions are
opened via `./scripts/gtkwave.sh <name>` or the testbench `wave` mode:

```sh
./scripts/gtkwave.sh tb_rdrop_fsm_qwen35_08b_1024
```

`scripts/gen_visual.sh` generates/regenerates sessions for `rdrop_fsm` and
`rdrop_reso_chain` only:

```sh
./scripts/gen_visual.sh [all|rdrop_fsm|rdrop_reso_chain] [name]
```

Existing `rdrop_meta_idxs` sessions (`visual/rdrop_meta_idxs/*.gtkw`) are
maintained manually; automatic regeneration for this module is not provided.
