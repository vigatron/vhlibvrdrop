# vhlibvrdrop `RDROP` DUT components

Description: Blockwise Histogram Packing via Layered Gap-Drop: reversible compression prefilter.  
Author: Viktor Glebov / V01G04A81  
Language: Verilog / SystemVerilog  
Revision: 0.0.1 (test version, in development)  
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
| `rdrop_fsm` | FSM for parsing the `rdrp_tbl.bin` stream and counting lengths |
| `rdrop_meta_idxs` | Decoder of `meta` indices from the `premeta` mask |
| `rdrop_meta_tbl` | 32-byte meta table |
| `rdrop_reso` | Single byte Apply transformation layer |
| `rdrop_reso_chain` | Pipeline of 8 `rdrop_reso` layers |
| `rdrop_resotbl` | `resotbl` correction table 16×256×8 |
| `rdrop_tbl_dec` | Decoder of `rdrp_tbl.bin` into `resotbl` |
| `rdrop_apply` | Block restoration by 32-byte cells |
| `rdrop_top` | Top-level integration module |

Component details are in the separate file `docs/duts_details.md`.

| Component | File | Status |
|---|---|---|
| `DPORT_RAM_1024x8` | `src/bram/dport_ram_1024x8.v` | implemented |
| `rdrop_fsm` | `src/rdrop_fsm/rdrop_fsm.v` | implemented (right BRAM is not yet written) |
| `rdrop_meta_idxs` | `src/rdrop_meta_idxs/rdrop_meta_idxs.v` | implemented |
| `rdrop_meta_tbl` | `src/rdrop_meta_tbl/rdrop_meta_tbl.v` | implemented |
| `rdrop_reso` | `src/rdrop_reso/rdrop_reso.v` | implemented |
| `rdrop_reso_chain` | `src/rdrop_reso_chain/rdrop_reso_chain.v` | implemented |
| `rdrop_resotbl` | `src/rdrop_resotbl.v` | planned |
| `rdrop_tbl_dec` | `src/rdrop_tbl_dec.v` | planned |
| `rdrop_apply` | `src/rdrop_apply.v` | planned |
| `rdrop_top` | `src/rdrop_top.v` | planned |

## Interaction Diagram

### Implemented blocks

- `rdrp_tbl.bin → port A [DPORT_RAM_1024x8] → port B → [rdrop_fsm] → busy / done / err_code`
- `premeta → [rdrop_meta_idxs] → meta_wr / meta_idx → [rdrop_meta_tbl]`
- `data_wr / data_val → [rdrop_meta_tbl]`
- `8 × [rdrop_reso] (stages 7 → 0) → [rdrop_reso_chain] → reso_out (after layer 0)`

### Planned top-level path

- `rdrp_tbl.bin → [rdrop_tbl_dec] (planned) → [rdrop_resotbl] (planned)`
- `rdrp_out.bin → [rdrop_apply] (planned)`
- `[rdrop_resotbl] (planned) → [rdrop_apply] (planned)`
- `[rdrop_apply] (planned) → rdrop_src.bin`

## Synthesis Statistics

Target FPGA: Xilinx Spartan-6 **XC6SLX9-2** (speed grade `-2`), Yosys 0.33
(`synth_xilinx -family xc6s`), core without I/O pads. Fmax is an upper-bound
estimate from cell delays without routing:

| DUT | LUT | FF | Critical reg → reg path | Fmax estimate |
|---|---:|---:|---:|---:|
| `rdrop_fsm` | 134 | 70 | 4.790 ns | ≤ 208.8 MHz |
| `rdrop_meta_idxs` | 194 | 47 | 4.360 ns | ≤ 229.4 MHz |
| `rdrop_reso` | 19 | 8 | — | — |
| `rdrop_reso_chain` | 152 | 64 | 2.940 ns | ≤ 340.1 MHz |
| `rdrop_top` | — | — | — | — |

`rdrop_reso` is a single pipeline stage with no reg → reg path; its
input → reg delay is 2.300 ns. Detailed reports: `docs/stat/`.

## Documentation

- `docs/exampledump/format_spec.md` — `rdrp_tbl.bin` format specification.
- `docs/exampledump/qwen3.5-*.md` — analyses of `rdrp_tbl.bin` examples (0.8b, 2b, 4b, 9b).
- `docs/stat/` — synthesis statistics for the implemented modules `rdrop_fsm`,
  `rdrop_meta_idxs`, `rdrop_reso`, `rdrop_reso_chain`.
- `docs/duts_details.md` — DUT component details.
- `docs/examples_bin.md` — example data and preparation of `tmp/*.hex`.
- `docs/build_and_tests.md` — building, running tests, and working with GTKWave.


### Algorithm Descriptions from Various AI Models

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
- **`vhlibvrdrop`** — current project: decodes the RDrop table `rdrp_tbl.bin`
  into `resotbl` and restores the original stream `rdrp_src.bin` from the packed
  block `rdrp_out.bin` (`rdrop_tbl_dec -> rdrop_resotbl -> rdrop_apply`).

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
