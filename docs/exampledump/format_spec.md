# `rdrp_tbl.bin` File Format Specification

The `rdrp_tbl.bin` file contains packed RDrop layer tables (color/resolution reduction).
It is **not** the compressed data stream `rdrp_src.bin` — it contains per-layer
correction tables (`upval`) used during restoration (Apply).

## General Structure

```text
 byte 0 : layers (1..16)
 then for each layer lay = 0..layers-1:
   4 bytes : premeta  (bit mask, 32 bits, MSB-first)
   N bytes : meta     (1 byte per set bit of premeta)
   M bytes : reso     (1 byte per set bit of the meta buffer)
```

## `layers` Field (Byte 0)

- **Offset:** `0x00`
- **Length:** 1 byte
- **Value:** number of layers, allowed range 1..16 (`MAX_LAYERS=16`).
- **Implementation note:** the current DUT implementation (`rdrop_fsm` /
  `rdrop_top`) supports at most 8 layers; `layers > 8` is reported as
  `ERR_LAYERS_TOO_MANY`. The 16-layer limit is the format-level limit.

## `premeta` Field (4 Bytes per Layer)

- **Offset:** starts immediately after the `layers` byte, then after each previous layer.
- **Length:** 4 bytes
- **Content:** 32-bit bit mask, read **MSB-first** (bit 7 of the first byte first, then bit 6, …, bit 0 of the last byte).
- **Semantics:** bit `i` (i = 0..31) = 1 means `meta[i]` is present in the stream; bit = 0 means `meta[i] = 0` (absent, not read from the stream).

## `meta` Field (Variable Length)

- **Offset:** immediately after the 4 bytes of `premeta` of the current layer.
- **Length:** N bytes, where N = popcount(premeta) (number of set bits in premeta).
- **Order:** bytes appear in ascending order of indices `i` of the premeta bits that are 1.
- **Meta buffer:** conceptually an array `meta[0..31]` (32 bytes). Unset positions remain 0. This 32-byte buffer then serves as the source mask for reso.

## `reso` Field (Variable Length)

- **Offset:** immediately after the `meta` bytes of the current layer.
- **Length:** M bytes, where M = popcount(meta buffer) (number of set bits among the 256 bits of the meta buffer).
- **Mask order:** 256 bits are read **MSB-first** from the 32 bytes of the meta buffer (bit 0 = MSB of meta[0], bit 255 = LSB of meta[31]).
- **Semantics:** bit `i` (i = 0..255) = 1 means `reso[i]` is present in the stream; bit = 0 means `reso[i] = 0` (absent, not read from the stream).
- **Resulting table:** array `resotbl[lay][0..255]` (256 bytes per layer). Missing positions = 0x00.

## Layer Size

Size of one layer in bytes = `4 + popcount(premeta) + popcount(meta_buffer)`.
Minimum layer size = 4 bytes (when premeta = 0, no meta or reso).
Maximum layer size = 4 + 32 + 256 = 292 bytes (when all bits are set).

## Bit Order

- All bit masks are read **MSB-first**: for byte `b`, bit 0 = MSB (0x80), bit 7 = LSB (0x01).
- The reference C++ implementation uses the table `mask1 = {0x80,0x40,0x20,0x10,0x08,0x04,0x02,0x01}`.

## Examples

See the `docs/exampledump/` folder for a full byte-by-byte breakdown of each example:
- `qwen3.5-0.8b-vec-1024.md` — 4 layers, 77 bytes
- `qwen3.5-2b-vec-2048.md` — 8 layers, 173 bytes
- `qwen3.5-4b-vec-2560.md` — 4 layers, 161 bytes
- `qwen3.5-9b-vec-4096.md` — 8 layers, 286 bytes

## Differences from Legacy Implementation

- In the legacy C++ implementation, an extra `cellscnt` byte is read after `layers` (it is absent in the `rdrp_tbl.bin` examples).
- Legacy uses 64 bytes per cell and 256 cells; the examples use 32 bytes per cell, number of cells = block length / 32.
- `MAX_LAYERS=16`, `MAX_CELLS=256`, `CELL_BYTES=32` (in the examples, actually ≤ 8 layers, ≤ 128 cells).
