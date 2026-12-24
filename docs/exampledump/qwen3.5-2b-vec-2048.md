# `rdrp_tbl.bin` Dump — `qwen3.5-2b-vec-2048`

- **File:** `examples/qwen3.5-2b-vec-2048/rdrop/rdrp_tbl.bin`
- **File size:** 173 bytes
- **Layers:** 8
- **Total bytes decoded:** 173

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
- **premeta:** `ff 00 00 00`
  - premeta bit mask (MSB-first): `11111111 00000000 00000000 00000000`
  - Set bits of premeta: [0, 1, 2, 3, 4, 5, 6, 7]
  - Number of meta bytes: 8
  - Meta (index:value): [(0, 'ff'), (1, 'ff'), (2, 'ff'), (3, 'ff'), (4, 'ff'), (5, 'ff'), (6, 'ff'), (7, 'ff')]
  - Set bits of the meta buffer (reso indices): [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63]
  - Number of reso bytes: 64
  - Reso (index:value): [(0, '6e'), (1, '74'), (2, '72'), (3, '74'), (4, '77'), (5, '72'), (6, '75'), (7, '75'), (8, '70'), (9, '73'), (10, '74'), (11, '72'), (12, '75'), (13, '74'), (14, '73'), (15, '74'), (16, '75'), (17, '6f'), (18, '72'), (19, '71'), (20, '75'), (21, '74'), (22, '74'), (23, '72'), (24, '73'), (25, '73'), (26, '73'), (27, '72'), (28, '71'), (29, '75'), (30, '74'), (31, '74'), (32, '74'), (33, '73'), (34, '71'), (35, '74'), (36, '74'), (37, '74'), (38, '75'), (39, '72'), (40, '6f'), (41, '70'), (42, '73'), (43, '75'), (44, '73'), (45, '74'), (46, '75'), (47, '75'), (48, '72'), (49, '71'), (50, '73'), (51, '6d'), (52, '72'), (53, '74'), (54, '71'), (55, '73'), (56, '72'), (57, '6e'), (58, '74'), (59, '74'), (60, '73'), (61, '74'), (62, '72'), (63, '74')]
- **Layer size:** 76 bytes = 4 (premeta) + 8 (meta) + 64 (reso)
- **End offset (next layer starts at):** `0x004d` (byte 77)

## Layer #1

- **Start offset:** `0x004d` (byte 77)
- **premeta:** `ff 00 00 00`
  - premeta bit mask (MSB-first): `11111111 00000000 00000000 00000000`
  - Set bits of premeta: [0, 1, 2, 3, 4, 5, 6, 7]
  - Number of meta bytes: 8
  - Meta (index:value): [(0, 'f4'), (1, '56'), (2, '70'), (3, '3e'), (4, 'a5'), (5, 'c8'), (6, 'dd'), (7, 'e8')]
  - Set bits of the meta buffer (reso indices): [0, 1, 2, 3, 5, 9, 11, 13, 14, 17, 18, 19, 26, 27, 28, 29, 30, 32, 34, 37, 39, 40, 41, 44, 48, 49, 51, 52, 53, 55, 56, 57, 58, 60]
  - Number of reso bytes: 34
  - Reso (index:value): [(0, '04'), (1, '01'), (2, '02'), (3, '01'), (5, '01'), (9, '01'), (11, '02'), (13, '01'), (14, '02'), (17, '05'), (18, '01'), (19, '02'), (26, '01'), (27, '02'), (28, '01'), (29, '01'), (30, '01'), (32, '01'), (34, '02'), (37, '01'), (39, '01'), (40, '03'), (41, '02'), (44, '02'), (48, '02'), (49, '01'), (51, '05'), (52, '02'), (53, '01'), (55, '01'), (56, '02'), (57, '05'), (58, '01'), (60, '01')]
- **Layer size:** 46 bytes = 4 (premeta) + 8 (meta) + 34 (reso)
- **End offset (next layer starts at):** `0x007b` (byte 123)

## Layer #2

- **Start offset:** `0x007b` (byte 123)
- **premeta:** `5e 00 00 00`
  - premeta bit mask (MSB-first): `01011110 00000000 00000000 00000000`
  - Set bits of premeta: [1, 3, 4, 5, 6]
  - Number of meta bytes: 5
  - Meta (index:value): [(1, '90'), (3, 'c0'), (4, '40'), (5, '60'), (6, '12')]
  - Set bits of the meta buffer (reso indices): [8, 11, 24, 25, 33, 41, 42, 51, 54]
  - Number of reso bytes: 9
  - Reso (index:value): [(8, '01'), (11, '01'), (24, '01'), (25, '01'), (33, '01'), (41, '02'), (42, '01'), (51, '01'), (54, '02')]
- **Layer size:** 18 bytes = 4 (premeta) + 5 (meta) + 9 (reso)
- **End offset (next layer starts at):** `0x008d` (byte 141)

## Layer #3

- **Start offset:** `0x008d` (byte 141)
- **premeta:** `f1 00 00 00`
  - premeta bit mask (MSB-first): `11110001 00000000 00000000 00000000`
  - Set bits of premeta: [0, 1, 2, 3, 7]
  - Number of meta bytes: 5
  - Meta (index:value): [(0, '80'), (1, '80'), (2, '01'), (3, '08'), (7, '02')]
  - Set bits of the meta buffer (reso indices): [0, 8, 23, 28, 62]
  - Number of reso bytes: 5
  - Reso (index:value): [(0, '01'), (8, '01'), (23, '01'), (28, '01'), (62, '01')]
- **Layer size:** 14 bytes = 4 (premeta) + 5 (meta) + 5 (reso)
- **End offset (next layer starts at):** `0x009b` (byte 155)

## Layer #4

- **Start offset:** `0x009b` (byte 155)
- **premeta:** `00 00 00 00`
  - premeta bit mask (MSB-first): `00000000 00000000 00000000 00000000`
  - Set bits of premeta: []
  - Number of meta bytes: 0
  - Meta (index:value): — (all zeros)
  - Set bits of the meta buffer (reso indices): []
  - Number of reso bytes: 0
  - Reso (index:value): — (all zeros)
- **Layer size:** 4 bytes = 4 (premeta) + 0 (meta) + 0 (reso)
- **End offset (next layer starts at):** `0x009f` (byte 159)

## Layer #5

- **Start offset:** `0x009f` (byte 159)
- **premeta:** `00 00 00 00`
  - premeta bit mask (MSB-first): `00000000 00000000 00000000 00000000`
  - Set bits of premeta: []
  - Number of meta bytes: 0
  - Meta (index:value): — (all zeros)
  - Set bits of the meta buffer (reso indices): []
  - Number of reso bytes: 0
  - Reso (index:value): — (all zeros)
- **Layer size:** 4 bytes = 4 (premeta) + 0 (meta) + 0 (reso)
- **End offset (next layer starts at):** `0x00a3` (byte 163)

## Layer #6

- **Start offset:** `0x00a3` (byte 163)
- **premeta:** `00 00 00 00`
  - premeta bit mask (MSB-first): `00000000 00000000 00000000 00000000`
  - Set bits of premeta: []
  - Number of meta bytes: 0
  - Meta (index:value): — (all zeros)
  - Set bits of the meta buffer (reso indices): []
  - Number of reso bytes: 0
  - Reso (index:value): — (all zeros)
- **Layer size:** 4 bytes = 4 (premeta) + 0 (meta) + 0 (reso)
- **End offset (next layer starts at):** `0x00a7` (byte 167)

## Layer #7

- **Start offset:** `0x00a7` (byte 167)
- **premeta:** `80 00 00 00`
  - premeta bit mask (MSB-first): `10000000 00000000 00000000 00000000`
  - Set bits of premeta: [0]
  - Number of meta bytes: 1
  - Meta (index:value): [(0, '80')]
  - Set bits of the meta buffer (reso indices): [0]
  - Number of reso bytes: 1
  - Reso (index:value): [(0, '01')]
- **Layer size:** 6 bytes = 4 (premeta) + 1 (meta) + 1 (reso)
- **End offset (next layer starts at):** `0x00ad` (byte 173)

## Annotated Hex Dump

Each line is 16 bytes. The fields it covers are listed below each line.

`0x0000`  08 ff 00 00 00 ff ff ff ff ff ff ff ff 6e 74 72  |.............ntr|
         layer 0 premeta[0] | layer 0 premeta[1] | layer 0 premeta[2] | layer 0 premeta[3] | layer 0 meta[0] | layer 0 meta[1] | layer 0 meta[2] | layer 0 meta[3] | layer 0 meta[4] | layer 0 meta[5] | layer 0 meta[6] | layer 0 meta[7] | layer 0 reso[0] | layer 0 reso[1] | layer 0 reso[2]

`0x0010`  74 77 72 75 75 70 73 74 72 75 74 73 74 75 6f 72  |twruupstrutstuor|
         layer 0 reso[3] | layer 0 reso[4] | layer 0 reso[5] | layer 0 reso[6] | layer 0 reso[7] | layer 0 reso[8] | layer 0 reso[9] | layer 0 reso[10] | layer 0 reso[11] | layer 0 reso[12] | layer 0 reso[13] | layer 0 reso[14] | layer 0 reso[15] | layer 0 reso[16] | layer 0 reso[17] | layer 0 reso[18]

`0x0020`  71 75 74 74 72 73 73 73 72 71 75 74 74 74 73 71  |quttrsssrqutttsq|
         layer 0 reso[19] | layer 0 reso[20] | layer 0 reso[21] | layer 0 reso[22] | layer 0 reso[23] | layer 0 reso[24] | layer 0 reso[25] | layer 0 reso[26] | layer 0 reso[27] | layer 0 reso[28] | layer 0 reso[29] | layer 0 reso[30] | layer 0 reso[31] | layer 0 reso[32] | layer 0 reso[33] | layer 0 reso[34]

`0x0030`  74 74 74 75 72 6f 70 73 75 73 74 75 75 72 71 73  |ttturopsustuurqs|
         layer 0 reso[35] | layer 0 reso[36] | layer 0 reso[37] | layer 0 reso[38] | layer 0 reso[39] | layer 0 reso[40] | layer 0 reso[41] | layer 0 reso[42] | layer 0 reso[43] | layer 0 reso[44] | layer 0 reso[45] | layer 0 reso[46] | layer 0 reso[47] | layer 0 reso[48] | layer 0 reso[49] | layer 0 reso[50]

`0x0040`  6d 72 74 71 73 72 6e 74 74 73 74 72 74 ff 00 00  |mrtqsrnttstrt...|
         layer 0 reso[51] | layer 0 reso[52] | layer 0 reso[53] | layer 0 reso[54] | layer 0 reso[55] | layer 0 reso[56] | layer 0 reso[57] | layer 0 reso[58] | layer 0 reso[59] | layer 0 reso[60] | layer 0 reso[61] | layer 0 reso[62] | layer 0 reso[63] | layer 1 premeta[0] | layer 1 premeta[1] | layer 1 premeta[2]

`0x0050`  00 f4 56 70 3e a5 c8 dd e8 04 01 02 01 01 01 02  |..Vp>...........|
         layer 1 premeta[3] | layer 1 meta[0] | layer 1 meta[1] | layer 1 meta[2] | layer 1 meta[3] | layer 1 meta[4] | layer 1 meta[5] | layer 1 meta[6] | layer 1 meta[7] | layer 1 reso[0] | layer 1 reso[1] | layer 1 reso[2] | layer 1 reso[3] | layer 1 reso[5] | layer 1 reso[9] | layer 1 reso[11]

`0x0060`  01 02 05 01 02 01 02 01 01 01 01 02 01 01 03 02  |................|
         layer 1 reso[13] | layer 1 reso[14] | layer 1 reso[17] | layer 1 reso[18] | layer 1 reso[19] | layer 1 reso[26] | layer 1 reso[27] | layer 1 reso[28] | layer 1 reso[29] | layer 1 reso[30] | layer 1 reso[32] | layer 1 reso[34] | layer 1 reso[37] | layer 1 reso[39] | layer 1 reso[40] | layer 1 reso[41]

`0x0070`  02 02 01 05 02 01 01 02 05 01 01 5e 00 00 00 90  |...........^....|
         layer 1 reso[44] | layer 1 reso[48] | layer 1 reso[49] | layer 1 reso[51] | layer 1 reso[52] | layer 1 reso[53] | layer 1 reso[55] | layer 1 reso[56] | layer 1 reso[57] | layer 1 reso[58] | layer 1 reso[60] | layer 2 premeta[0] | layer 2 premeta[1] | layer 2 premeta[2] | layer 2 premeta[3] | layer 2 meta[1]

`0x0080`  c0 40 60 12 01 01 01 01 01 02 01 01 02 f1 00 00  |.@`.............|
         layer 2 meta[3] | layer 2 meta[4] | layer 2 meta[5] | layer 2 meta[6] | layer 2 reso[8] | layer 2 reso[11] | layer 2 reso[24] | layer 2 reso[25] | layer 2 reso[33] | layer 2 reso[41] | layer 2 reso[42] | layer 2 reso[51] | layer 2 reso[54] | layer 3 premeta[0] | layer 3 premeta[1] | layer 3 premeta[2]

`0x0090`  00 80 80 01 08 02 01 01 01 01 01 00 00 00 00 00  |................|
         layer 3 premeta[3] | layer 3 meta[0] | layer 3 meta[1] | layer 3 meta[2] | layer 3 meta[3] | layer 3 meta[7] | layer 3 reso[0] | layer 3 reso[8] | layer 3 reso[23] | layer 3 reso[28] | layer 3 reso[62] | layer 4 premeta[0] | layer 4 premeta[1] | layer 4 premeta[2] | layer 4 premeta[3] | layer 5 premeta[0]

`0x00a0`  00 00 00 00 00 00 00 80 00 00 00 80 01           |.............|
         layer 5 premeta[1] | layer 5 premeta[2] | layer 5 premeta[3] | layer 6 premeta[0] | layer 6 premeta[1] | layer 6 premeta[2] | layer 6 premeta[3] | layer 7 premeta[0] | layer 7 premeta[1] | layer 7 premeta[2] | layer 7 premeta[3] | layer 7 meta[0] | layer 7 reso[0]

## Verification Against Reference Tables

The decoded `reso` tables must match the `rdrp_out.bin_tbl_N.bin` files (where N = layer number).

| Layer | Reference | Status |
|------|--------|--------|
| #0 | `rdrp_out.bin_tbl_0.bin` (256 bytes) | ✅ matches |
| #1 | `rdrp_out.bin_tbl_1.bin` (256 bytes) | ✅ matches |
| #2 | `rdrp_out.bin_tbl_2.bin` (256 bytes) | ✅ matches |
| #3 | `rdrp_out.bin_tbl_3.bin` (256 bytes) | ✅ matches |
| #4 | `rdrp_out.bin_tbl_4.bin` (256 bytes) | ✅ matches |
| #5 | `rdrp_out.bin_tbl_5.bin` (256 bytes) | ✅ matches |
| #6 | `rdrp_out.bin_tbl_6.bin` (256 bytes) | ✅ matches |
| #7 | `rdrp_out.bin_tbl_7.bin` (256 bytes) | ✅ matches |
