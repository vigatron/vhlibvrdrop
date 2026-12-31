# Examples and Test Data Preparation

Real data sets are located in `examples/<model>/rdrop/` (`rdrp_tbl.bin`,
`rdrp_out.bin`, `rdrp_src.bin`, `rdrp_out.bin_tbl_N.bin`,
`rdrp_out.bin.rdrop_log.txt`) for the models `qwen3.5-0.8b-vec-1024`,
`qwen3.5-2b-vec-2048`, `qwen3.5-4b-vec-2560`, `qwen3.5-9b-vec-4096`.

The `rdrop_fsm` testbenches load `rdrp_tbl.bin` via `$readmemh` from `tmp/*.hex`
(the `tmp/` directory is in `.gitignore`), so the hex files must be generated
before running them:

```sh
python3 scripts/bin2hex.py examples/qwen3.5-0.8b-vec-1024/rdrp/rdrp_tbl.bin tmp/qwen35_08b_1024_rdrp_tbl.hex
python3 scripts/bin2hex.py examples/qwen3.5-2b-vec-2048/rdrp/rdrp_tbl.bin  tmp/qwen35_2b_2048_rdrp_tbl.hex
python3 scripts/bin2hex.py examples/qwen3.5-4b-vec-2560/rdrp/rdrp_tbl.bin  tmp/qwen35_4b_2560_rdrp_tbl.hex
python3 scripts/bin2hex.py examples/qwen3.5-9b-vec-4096/rdrp/rdrp_tbl.bin  tmp/qwen35_9b_4096_rdrp_tbl.hex
python3 scripts/bin2hex.py examples/qwen3.5-0.8b-vec-1024/rdrp/rdrp_tbl.bin tmp/rdrp_tbl_08b.hex
```

The last file, `tmp/rdrp_tbl_08b.hex`, is needed by the base `tb_rdrop_fsm` (the same
0.8b table). The other real-data testbenches (`rdrop_meta_idxs`,
`rdrop_meta_tbl`, `rdrop_reso_chain`) do not require `tmp/*.hex` and read data
from `examples/` or use built-in reference vectors.

The `rdrop_top` example testbenches read `rdrp_tbl.bin` directly from `examples/`
and load it through the `datatbl`/`datatblen` interface, so they do not require
`tmp/*.hex`. The only `rdrop_top` test that still uses a hex fixture is the debug
`tb_rdrop_top_block_handshake`, which uses `tmp/qwen35_08b_1024_rdrp_tbl.hex`.
