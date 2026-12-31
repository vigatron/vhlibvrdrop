# vhlibvrdrop `RDROP` DUT components

Description: Blockwise Histogram Packing via Layered Gap-Drop: reversible compression prefilter.  
Author: Viktor Glebov / V01G04A81  
Language: Verilog / SystemVerilog  
Revision: 0.0.2 (working pre-release)  
Date: 2026-12-31  
License: MIT  


## Description

The project implements RDrop data restoration: from the packed tables
`rdrp_tbl.bin` and the processed block `rdrp_out.bin`, the original stream
`rdrp_src.bin` is restored. The table format and Apply rules are described in
`docs/exampledump/format_spec.md`.

DUT modules are written in Verilog-2005 (`src/`), testbenches in SystemVerilog-2012
(`tests/`).

## DUT Component List

| Component | Purpose |
|---|---|
| `DPORT_RAM_1024x8` | Dual-port synchronous memory 1024×8 (BRAM) |
| `rdrop_fsm` | Multi-block FSM for parsing the `rdrp_tbl.bin` stream (8 layers, VAL stream) |
| `rdrop_meta_idxs` | Decoder of `meta` indices from the `premeta` mask |
| `rdrop_meta_tbl` | 32-byte meta table (256-bit mask per layer) |
| `rdrop_layer_ptr` | Per-layer pointers to `premeta`/`meta`/`vals` sections |
| `rdrop_dval` | Two-stage 8-bit register for VAL bytes (8 instances in `rdrop_top`) |
| `rdrop_reso` | Single byte Apply transformation layer |
| `rdrop_reso_chain` | Pipeline of 8 `rdrop_reso` layers |
| `rdrop_top` | Top-level integration module |

Component details are in the separate file `docs/duts_details.md`.

| Component | File | Status |
|---|---|---|
| `DPORT_RAM_1024x8` | `src/bram/dport_ram_1024x8.v` | implemented |
| `rdrop_fsm` | `src/rdrop_fsm/rdrop_fsm.v` | implemented (multi-block; right BRAM not used) |
| `rdrop_meta_idxs` | `src/rdrop_meta_idxs/rdrop_meta_idxs.v` | implemented |
| `rdrop_meta_tbl` | `src/rdrop_meta_tbl/rdrop_meta_tbl.v` | implemented |
| `rdrop_layer_ptr` | `src/rdrop_layer_ptr/rdrop_layer_ptr.v` | implemented |
| `rdrop_dval` | `src/rdrop_dval/rdrop_dval.v` | implemented |
| `rdrop_reso` | `src/rdrop_reso/rdrop_reso.v` | implemented |
| `rdrop_reso_chain` | `src/rdrop_reso_chain/rdrop_reso_chain.v` | implemented |
| `rdrop_top` | `src/rdrop_top/rdrop_top.v` | implemented (on-the-fly upval engine; 4/4 examples byte-for-byte) |

## Interaction Diagram

- `rdrp_tbl.bin → datatbl/datatblen → port A [DPORT_RAM_1024x8] → port B → [rdrop_fsm]`
- `premeta → [rdrop_meta_idxs] → meta_wr / meta_idx → [rdrop_meta_tbl]`
- `data_wr / data_val → [rdrop_meta_tbl]`
- `rdrop_fsm → meta_tbl read port (meta_rd_data_0..7) + addr_vals0..7 → [upval engine]`
- `[upval engine] → upval_cur[0..7] → bsize active-layer masking → [rdrop_reso_chain]`
- `rdrop_fsm → VAL stream (valwr/layn/val) → 8 × [rdrop_dval] → dval_out[0..7] (monitor)`
- `rdrp_out.bin → data/dataen → [rdrop_top] → [rdrop_reso_chain] → dataout/datawr → rdrp_src.bin`

All 4 integration examples pass byte-for-byte (`rdrp_src.bin`).
Limitation: `meta_tbl`/`layer_ptr` hold only the last/current table block
(the examples are single-block); true multi-block tables need a separate
snapshot mechanism.

## Synthesis Statistics

Target FPGA: Xilinx Spartan-6 **XC6SLX9-2** (speed grade `-2`), Yosys 0.33
(`synth_xilinx -family xc6s`), core without I/O pads. Fmax is an upper-bound
estimate from cell delays without routing:

| DUT | LUT | FF | Critical reg → reg path | Fmax estimate |
|---|---:|---:|---:|---:|
| `rdrop_fsm` | 1983 | 2530 | 4.300 ns | ≤ 232.6 MHz |
| `rdrop_meta_idxs` | 194 | 47 | 4.360 ns | ≤ 229.4 MHz |
| `rdrop_reso_chain` | 152 | 288 | 2.940 ns | ≤ 340.1 MHz |
| `rdrop_top` | 2544 | 3115 | 4.770 ns | ≤ 209.6 MHz |

Detailed reports: `docs/stat/`.

## Documentation

- `docs/exampledump/format_spec.md` — `rdrp_tbl.bin` format specification.
- `docs/exampledump/qwen3.5-*.md` — analyses of `rdrp_tbl.bin` examples (0.8b, 2b, 4b, 9b).
- `docs/stat/` — synthesis statistics for the implemented modules `rdrop_fsm`,
  `rdrop_meta_idxs`, `rdrop_meta_tbl`, `rdrop_dval`, `rdrop_reso`,
  `rdrop_reso_chain`, `rdrop_layer_ptr`, `rdrop_top`.
- `docs/duts_details.md` — DUT component details.
- `docs/examples_bin.md` — example data and preparation of `tmp/*.hex`.
- `docs/build_and_tests.md` — building, running tests, and working with GTKWave.

### History

- **late 1990s** palette mapping on a VGA card via `asm` / `outport`, manually
  reordering palette indices.
- **2012–2016** reindexing, palette compacting and dithering photos for EGA.
- **~2020** layer-wise collapsing / ranking.
- **2024–2025** layer-wise collapsing with block splitting for compression.
- **2026** Verilog DUT, rev 0.0.2

### Algorithm Descriptions from Various AI Models

The final description in the README header is a mix of the best definitions proposed by different AI models.

Alternative formulations of the RDROP algorithm from different AI models.

#### DeepSeek 1214

RDROP — blockwise lossless alphabet compaction with sparse layer-delta tables for reversible compression preprocessing

#### Muse Ember 1.1

RDROP — Per-Block Sorted-Alphabet Rank Compaction by Layered Gap-Drop

#### Microsoft Copilot

RDrop: Reversible Resolution Reduction for Compression

#### Gemini

Block-Wise Partial Alphabet Compaction with Layered Gap-Delta Restoration & Sparse Hierarchical Bitmask Tables

#### Claude Sonnet

RDrop: Block-wise Histogram Packing Prefilter for Lossless Compression

#### Perplexity

Reso — sparse hierarchical layer-offset decoder for block-level resolution restore

#### Qwen 4-Max

RDrop — Layered Alphabet Densification: reversible blockwise gap-drop pre-filter for stronger compression


## Links and References

The repositories below are separate Verilog-2005 DUT component libraries for the
FPGA-oriented PUSHK decompressor. Each library has its own testbenches, reference
vectors, and documentation.

| Repository | Decompressor stage |
|---|---|
| [vhlibvtcode](https://github.com/vigatron/vhlibvtcode) | TCode/Huffman tree reconstruction |
| [vhlibvgkeys](https://github.com/vigatron/vhlibvgkeys) | Global keys decoding |
| [vhlibvrdrop](https://github.com/vigatron/vhlibvrdrop) | RDrop table decoding and block restoration |

### Purpose

- **`vhlibvtcode`** — receives the TCode byte stream, reconstructs the lossless
  BF16 Huffman tree, and stores it in a dual-port RAM table
  (`tcode -> autoenum -> hufftbl -> DPORT_RAM_2K`).
- **`vhlibvgkeys`** — decodes the PUSHK GKeys v1 bitstream and reconstructs the
  global key table in a `256 × 36` dual-port RAM (`gkeys_top`).
- **`vhlibvrdrop`** — current project: parses the RDrop table `rdrp_tbl.bin`
  (`rdrop_fsm` + `rdrop_meta_tbl` + `rdrop_layer_ptr`), computes per-cell
  `upval` on the fly, and restores the original stream `rdrp_src.bin` from the
  packed block `rdrp_out.bin` (`rdrop_top`: `rdrop_fsm` → upval engine →
  `rdrop_reso_chain`).

`vhlibvrdrop` is one of the FPGA decompressor elements; the complete PUSHK
decompression pipeline combines these component libraries.

## License

The `vhlibvrdrop` project is distributed under the MIT license — see `LICENSE`.

The `examples/` directory contains only a few kilobyte-scale test fragments
indirectly derived from Qwen 3.5 model data (packed byte streams, RDrop tables
and logs: `rdrp_*.bin`, `rdrp_out.bin_tbl_N.bin`, `rdrp_out.bin.rdrop_log.txt`);
no complete or standalone model weights are included. The MIT license (`LICENSE`)
applies to the project's source code and documentation only. These derived
example fragments are not covered by the MIT license and remain subject to the
upstream Qwen 3.5 license terms (Apache License 2.0).

(C) 2026 Viktor Glebov, V01G04A81
