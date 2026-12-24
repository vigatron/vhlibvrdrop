# `rdrp_tbl.bin` Dump — `qwen3.5-0.8b-vec-1024`

- **File:** `examples/qwen3.5-0.8b-vec-1024/rdrop/rdrp_tbl.bin`
- **File size:** 77 bytes
- **Layers:** 4
- **Total bytes decoded:** 77

## General Structure of the `rdrp_tbl.bin` Format

| Range | Field | Description |
|----------|------|----------|
| `0` | `layers` | 1 byte, number of layers (1..16) |
| `1 .. end` | Layers 0..layers-1 | Each layer: premeta(4) + meta(N) + reso(M) |

### Single-Layer Format

1. **premeta** — 4 bytes, MSB-first bit mask (32 bits). Bit `i` = 1 ⇒ `meta[i]` is present.
2. **meta** — 1 byte per set bit of premeta, in order of indices `i = 0..31`. Unset `meta[i] = 0`.
3. **reso** — 1 byte per set bit of the meta buffer (256 bits, MSB-first from 32 meta bytes). Unset `reso[i] = 0`.

All stream reads are byte-aligned. Bit order of masks: **MSB-first** (most significant bit of the byte first).

## Layer #0

- **Start offset:** `0x0001` (byte 1)
- **premeta:** `f0 00 00 00`
  - premeta bit mask (MSB-first): `11110000 00000000 00000000 00000000`
  - Set bits of premeta: [0, 1, 2, 3]
  - Number of meta bytes: 4
  - Meta (index:value): [(0, 'ff'), (1, 'ff'), (2, 'ff'), (3, 'ff')]
  - Set bits of the meta buffer (reso indices): [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31]
  - Number of reso bytes: 32
  - Reso (index:value): [(0, '6e'), (1, '73'), (2, '73'), (3, '74'), (4, '72'), (5, '73'), (6, '74'), (7, '75'), (8, '72'), (9, '73'), (10, '75'), (11, '71'), (12, '75'), (13, '74'), (14, '71'), (15, '77'), (16, '74'), (17, '75'), (18, '75'), (19, '73'), (20, '73'), (21, '75'), (22, '75'), (23, '72'), (24, '71'), (25, '72'), (26, '74'), (27, '75'), (28, '75'), (29, '76'), (30, '73'), (31, '75')]
- **Layer size:** 40 bytes = 4 (premeta) + 4 (meta) + 32 (reso)
- **End offset (next layer starts at):** `0x0029` (byte 41)

## Layer #1

- **Start offset:** `0x0029` (byte 41)
- **premeta:** `f0 00 00 00`
  - premeta bit mask (MSB-first): `11110000 00000000 00000000 00000000`
  - Set bits of premeta: [0, 1, 2, 3]
  - Number of meta bytes: 4
  - Meta (index:value): [(0, 'f8'), (1, 'd6'), (2, '09'), (3, 'c2')]
  - Set bits of the meta buffer (reso indices): [0, 1, 2, 3, 4, 8, 9, 11, 13, 14, 20, 23, 24, 25, 30]
  - Number of reso bytes: 15
  - Reso (index:value): [(0, '06'), (1, '02'), (2, '01'), (3, '01'), (4, '02'), (8, '03'), (9, '01'), (11, '03'), (13, '02'), (14, '02'), (20, '01'), (23, '01'), (24, '02'), (25, '01'), (30, '01')]
- **Layer size:** 23 bytes = 4 (premeta) + 4 (meta) + 15 (reso)
- **End offset (next layer starts at):** `0x0040` (byte 64)

## Layer #2

- **Start offset:** `0x0040` (byte 64)
- **premeta:** `80 00 00 00`
  - premeta bit mask (MSB-first): `10000000 00000000 00000000 00000000`
  - Set bits of premeta: [0]
  - Number of meta bytes: 1
  - Meta (index:value): [(0, '0a')]
  - Set bits of the meta buffer (reso indices): [4, 6]
  - Number of reso bytes: 2
  - Reso (index:value): [(4, '01'), (6, '01')]
- **Layer size:** 7 bytes = 4 (premeta) + 1 (meta) + 2 (reso)
- **End offset (next layer starts at):** `0x0047` (byte 71)

## Layer #3

- **Start offset:** `0x0047` (byte 71)
- **premeta:** `20 00 00 00`
  - premeta bit mask (MSB-first): `00100000 00000000 00000000 00000000`
  - Set bits of premeta: [2]
  - Number of meta bytes: 1
  - Meta (index:value): [(2, '10')]
  - Set bits of the meta buffer (reso indices): [19]
  - Number of reso bytes: 1
  - Reso (index:value): [(19, '01')]
- **Layer size:** 6 bytes = 4 (premeta) + 1 (meta) + 1 (reso)
- **End offset (next layer starts at):** `0x004d` (byte 77)

## Annotated Hex Dump

Each line is 16 bytes. The fields it covers are listed below each line.

`0x0000`  04 f0 00 00 00 ff ff ff ff 6e 73 73 74 72 73 74  |.........nsstrst|
         layer 0 premeta[0] | layer 0 premeta[1] | layer 0 premeta[2] | layer 0 premeta[3] | layer 0 meta[0] | layer 0 meta[1] | layer 0 meta[2] | layer 0 meta[3] | layer 0 reso[0] | layer 0 reso[1] | layer 0 reso[2] | layer 0 reso[3] | layer 0 reso[4] | layer 0 reso[5] | layer 0 reso[6]

`0x0010`  75 72 73 75 71 75 74 71 77 74 75 75 73 73 75 75  |ursuqutqwtuussuu|
         layer 0 reso[7] | layer 0 reso[8] | layer 0 reso[9] | layer 0 reso[10] | layer 0 reso[11] | layer 0 reso[12] | layer 0 reso[13] | layer 0 reso[14] | layer 0 reso[15] | layer 0 reso[16] | layer 0 reso[17] | layer 0 reso[18] | layer 0 reso[19] | layer 0 reso[20] | layer 0 reso[21] | layer 0 reso[22]

`0x0020`  72 71 72 74 75 75 76 73 75 f0 00 00 00 f8 d6 09  |rqrtuuvsu.......|
         layer 0 reso[23] | layer 0 reso[24] | layer 0 reso[25] | layer 0 reso[26] | layer 0 reso[27] | layer 0 reso[28] | layer 0 reso[29] | layer 0 reso[30] | layer 0 reso[31] | layer 1 premeta[0] | layer 1 premeta[1] | layer 1 premeta[2] | layer 1 premeta[3] | layer 1 meta[0] | layer 1 meta[1] | layer 1 meta[2]

`0x0030`  c2 06 02 01 01 02 03 01 03 02 02 01 01 02 01 01  |................|
         layer 1 meta[3] | layer 1 reso[0] | layer 1 reso[1] | layer 1 reso[2] | layer 1 reso[3] | layer 1 reso[4] | layer 1 reso[8] | layer 1 reso[9] | layer 1 reso[11] | layer 1 reso[13] | layer 1 reso[14] | layer 1 reso[20] | layer 1 reso[23] | layer 1 reso[24] | layer 1 reso[25] | layer 1 reso[30]

`0x0040`  80 00 00 00 0a 01 01 20 00 00 00 10 01           |....... .....|
         layer 2 premeta[0] | layer 2 premeta[1] | layer 2 premeta[2] | layer 2 premeta[3] | layer 2 meta[0] | layer 2 reso[4] | layer 2 reso[6] | layer 3 premeta[0] | layer 3 premeta[1] | layer 3 premeta[2] | layer 3 premeta[3] | layer 3 meta[2] | layer 3 reso[19]

## Verification Against Reference Tables

The decoded `reso` tables must match the `rdrp_out.bin_tbl_N.bin` files (where N = layer number).

| Layer | Reference | Status |
|------|--------|--------|
| #0 | `rdrp_out.bin_tbl_0.bin` (256 bytes) | ✅ matches |
| #1 | `rdrp_out.bin_tbl_1.bin` (256 bytes) | ✅ matches |
| #2 | `rdrp_out.bin_tbl_2.bin` (256 bytes) | ✅ matches |
| #3 | `rdrp_out.bin_tbl_3.bin` (256 bytes) | ✅ matches |
