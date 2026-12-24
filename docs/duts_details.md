# DUT Components — Details

Detailed description of the implemented and planned components of the `vhlibvrdrop` project.

| Component | Details |
|---|---|
| `DPORT_RAM_1024x8` | Port A — synchronous write (`we_a`, `addr_a[9:0]`, `wdata_a[7:0]`); port B — synchronous read (`re_b`, `addr_b[9:0]`, `rdata_b[7:0]`), 1-cycle latency. Buffer for input data and results; maps to BRAM on FPGA (`RAMB8BWER` in XC6SLX9). |
| `rdrop_fsm` | Controls the left BRAM (port B): reads `layers`, 4 bytes of `premeta`, `meta`, `reso`; counts `meta_len = popcount(premeta)` and `vals_len = popcount(meta)`. States `IDLE/READ_*/DONE/ERROR`, error codes 0..3 (`layers==0`, `layers>16`, access beyond 1024 bytes). The right BRAM is not yet written. |
| `rdrop_meta_idxs` | Accepts the 32-bit `premeta` mask MSB-first; after `premeta_wr` outputs `meta_size` (popcount) and sequentially outputs `meta_idx[7:0]` indices with the `meta_wr` strobe — one per cycle, 1-cycle latency to the first index. |
| `rdrop_meta_tbl` | Table `metatbl[0..31]` (256 bits): writes `data_val` at `meta_idx[4:0]` when `meta_wr && data_wr`, combinational read `rd_data = metatbl[rd_idx]`, `rst` clears the table to 0. |
| `rdrop_reso` | One Apply layer: `reso_out = (reso_byte >= reso_layn) ? (reso_byte + reso_vadd) : reso_byte`, 8-bit addition (mod 256). Registered output with `reso_en` and synchronous `rst`; 1-cycle latency. |
| `rdrop_reso_chain` | 8 `rdrop_reso` instances in series, stage `reso_layn` values are constants `7..0`; inputs `reso_vadd0..7`, `reso_en`, `reso_byte`, output `reso_out`; 8-cycle latency. Inactive layers are bypassed with `reso_vadd = 0`. |
| `rdrop_resotbl` | (planned) RAM 16×256×8 bytes (4096 bytes), address `{layer, cell}`, synchronous write/read; options: BRAM inference (option A) or FF/LUTRAM (option B). |
| `rdrop_tbl_dec` | (planned) Byte decoder of `rdrp_tbl.bin` into `resotbl`; FSM `IDLE → HDR → PREMETA → META → RESO → LAYER_NEXT → DONE`; writes zeros for missing positions, monitors `tbl_short`, `tbl_done`, `tbl_err`. |
| `rdrop_apply` | (planned) Receives a 32-byte cell, reads `up = resotbl[lay][cell]` for `lay = layers-1..0`, transforms through the `rdrop_reso_chain` accounting for the 8-cycle latency, streams out the result; parameters `CELL_BYTES=32`, `MAX_LAYERS`, `MAX_CELLS`. |
| `rdrop_top` | (planned) Integration of `rdrop_tbl_dec`, `rdrop_resotbl`, `rdrop_apply`; common FSM `IDLE → DECODE_TBL → APPLY → DONE/ERR`; streaming interfaces `tbl_*`, `in_*`, `out_*` (valid/ready), `start`, `busy`, `done`, `err_code`. |
