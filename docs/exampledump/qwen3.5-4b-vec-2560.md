# `rdrp_tbl.bin` Dump — `qwen3.5-4b-vec-2560`

- **File:** `examples/qwen3.5-4b-vec-2560/rdrop/rdrp_tbl.bin`
- **File size:** 161 bytes
- **Layers:** 4
- **Total bytes decoded:** 161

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
- **premeta:** `ff c0 00 00`
  - premeta bit mask (MSB-first): `11111111 11000000 00000000 00000000`
  - Set bits of premeta: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
  - Number of meta bytes: 10
  - Meta (index:value): [(0, 'ff'), (1, 'ff'), (2, 'ff'), (3, 'ff'), (4, 'ff'), (5, 'ff'), (6, 'ff'), (7, 'ff'), (8, 'ff'), (9, 'ff')]
  - Set bits of the meta buffer (reso indices): [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79]
  - Number of reso bytes: 80
  - Reso (index:value): [(0, '74'), (1, '73'), (2, '73'), (3, '72'), (4, '73'), (5, '70'), (6, '71'), (7, '74'), (8, '74'), (9, '73'), (10, '75'), (11, '73'), (12, '75'), (13, '74'), (14, '72'), (15, '71'), (16, '75'), (17, '72'), (18, '73'), (19, '76'), (20, '74'), (21, '74'), (22, '74'), (23, '73'), (24, '71'), (25, '72'), (26, '73'), (27, '74'), (28, '72'), (29, '74'), (30, '76'), (31, '73'), (32, '6f'), (33, '73'), (34, '74'), (35, '73'), (36, '72'), (37, '73'), (38, '74'), (39, '72'), (40, '73'), (41, '74'), (42, '72'), (43, '75'), (44, '75'), (45, '74'), (46, '6f'), (47, '73'), (48, '73'), (49, '6f'), (50, '74'), (51, '71'), (52, '74'), (53, '73'), (54, '74'), (55, '74'), (56, '74'), (57, '74'), (58, '76'), (59, '70'), (60, '6f'), (61, '75'), (62, '73'), (63, '72'), (64, '76'), (65, '74'), (66, '75'), (67, '74'), (68, '74'), (69, '6d'), (70, '75'), (71, '73'), (72, '6f'), (73, '72'), (74, '72'), (75, '74'), (76, '76'), (77, '73'), (78, '76'), (79, '74')]
- **Layer size:** 94 bytes = 4 (premeta) + 10 (meta) + 80 (reso)
- **End offset (next layer starts at):** `0x005f` (byte 95)

## Layer #1

- **Start offset:** `0x005f` (byte 95)
- **premeta:** `ff c0 00 00`
  - premeta bit mask (MSB-first): `11111111 11000000 00000000 00000000`
  - Set bits of premeta: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
  - Number of meta bytes: 10
  - Meta (index:value): [(0, 'a6'), (1, '41'), (2, '20'), (3, 'c4'), (4, '8c'), (5, 'aa'), (6, '50'), (7, '1b'), (8, '05'), (9, 'e4')]
  - Set bits of the meta buffer (reso indices): [0, 2, 5, 6, 9, 15, 18, 24, 25, 29, 32, 36, 37, 40, 42, 44, 46, 49, 51, 59, 60, 62, 63, 69, 71, 72, 73, 74, 77]
  - Number of reso bytes: 29
  - Reso (index:value): [(0, '01'), (2, '01'), (5, '03'), (6, '03'), (9, '01'), (15, '02'), (18, '01'), (24, '02'), (25, '02'), (29, '01'), (32, '02'), (36, '02'), (37, '01'), (40, '01'), (42, '01'), (44, '01'), (46, '04'), (49, '04'), (51, '02'), (59, '02'), (60, '02'), (62, '01'), (63, '02'), (69, '05'), (71, '01'), (72, '03'), (73, '02'), (74, '03'), (77, '01')]
- **Layer size:** 43 bytes = 4 (premeta) + 10 (meta) + 29 (reso)
- **End offset (next layer starts at):** `0x008a` (byte 138)

## Layer #2

- **Start offset:** `0x008a` (byte 138)
- **premeta:** `cb 40 00 00`
  - premeta bit mask (MSB-first): `11001011 01000000 00000000 00000000`
  - Set bits of premeta: [0, 1, 4, 6, 7, 9]
  - Number of meta bytes: 6
  - Meta (index:value): [(0, '08'), (1, '04'), (4, '41'), (6, '10'), (7, '08'), (9, '80')]
  - Set bits of the meta buffer (reso indices): [4, 13, 33, 39, 51, 60, 72]
  - Number of reso bytes: 7
  - Reso (index:value): [(4, '01'), (13, '01'), (33, '01'), (39, '01'), (51, '01'), (60, '01'), (72, '01')]
- **Layer size:** 17 bytes = 4 (premeta) + 6 (meta) + 7 (reso)
- **End offset (next layer starts at):** `0x009b` (byte 155)

## Layer #3

- **Start offset:** `0x009b` (byte 155)
- **premeta:** `08 00 00 00`
  - premeta bit mask (MSB-first): `00001000 00000000 00000000 00000000`
  - Set bits of premeta: [4]
  - Number of meta bytes: 1
  - Meta (index:value): [(4, '80')]
  - Set bits of the meta buffer (reso indices): [32]
  - Number of reso bytes: 1
  - Reso (index:value): [(32, '01')]
- **Layer size:** 6 bytes = 4 (premeta) + 1 (meta) + 1 (reso)
- **End offset (next layer starts at):** `0x00a1` (byte 161)

## Annotated Hex Dump

Each line is 16 bytes. The fields it covers are listed below each line.

`0x0000`  04 ff c0 00 00 ff ff ff ff ff ff ff ff ff ff 74  |...............t|
         layer 0 premeta[0] | layer 0 premeta[1] | layer 0 premeta[2] | layer 0 premeta[3] | layer 0 meta[0] | layer 0 meta[1] | layer 0 meta[2] | layer 0 meta[3] | layer 0 meta[4] | layer 0 meta[5] | layer 0 meta[6] | layer 0 meta[7] | layer 0 meta[8] | layer 0 meta[9] | layer 0 reso[0]

`0x0010`  73 73 72 73 70 71 74 74 73 75 73 75 74 72 71 75  |ssrspqttsusutrqu|
         layer 0 reso[1] | layer 0 reso[2] | layer 0 reso[3] | layer 0 reso[4] | layer 0 reso[5] | layer 0 reso[6] | layer 0 reso[7] | layer 0 reso[8] | layer 0 reso[9] | layer 0 reso[10] | layer 0 reso[11] | layer 0 reso[12] | layer 0 reso[13] | layer 0 reso[14] | layer 0 reso[15] | layer 0 reso[16]

`0x0020`  72 73 76 74 74 74 73 71 72 73 74 72 74 76 73 6f  |rsvtttsqrstrtvso|
         layer 0 reso[17] | layer 0 reso[18] | layer 0 reso[19] | layer 0 reso[20] | layer 0 reso[21] | layer 0 reso[22] | layer 0 reso[23] | layer 0 reso[24] | layer 0 reso[25] | layer 0 reso[26] | layer 0 reso[27] | layer 0 reso[28] | layer 0 reso[29] | layer 0 reso[30] | layer 0 reso[31] | layer 0 reso[32]

`0x0030`  73 74 73 72 73 74 72 73 74 72 75 75 74 6f 73 73  |stsrstrstruutoss|
         layer 0 reso[33] | layer 0 reso[34] | layer 0 reso[35] | layer 0 reso[36] | layer 0 reso[37] | layer 0 reso[38] | layer 0 reso[39] | layer 0 reso[40] | layer 0 reso[41] | layer 0 reso[42] | layer 0 reso[43] | layer 0 reso[44] | layer 0 reso[45] | layer 0 reso[46] | layer 0 reso[47] | layer 0 reso[48]

`0x0040`  6f 74 71 74 73 74 74 74 74 76 70 6f 75 73 72 76  |otqtsttttvpousrv|
         layer 0 reso[49] | layer 0 reso[50] | layer 0 reso[51] | layer 0 reso[52] | layer 0 reso[53] | layer 0 reso[54] | layer 0 reso[55] | layer 0 reso[56] | layer 0 reso[57] | layer 0 reso[58] | layer 0 reso[59] | layer 0 reso[60] | layer 0 reso[61] | layer 0 reso[62] | layer 0 reso[63] | layer 0 reso[64]

`0x0050`  74 75 74 74 6d 75 73 6f 72 72 74 76 73 76 74 ff  |tuttmusorrtvsvt.|
         layer 0 reso[65] | layer 0 reso[66] | layer 0 reso[67] | layer 0 reso[68] | layer 0 reso[69] | layer 0 reso[70] | layer 0 reso[71] | layer 0 reso[72] | layer 0 reso[73] | layer 0 reso[74] | layer 0 reso[75] | layer 0 reso[76] | layer 0 reso[77] | layer 0 reso[78] | layer 0 reso[79] | layer 1 premeta[0]

`0x0060`  c0 00 00 a6 41 20 c4 8c aa 50 1b 05 e4 01 01 03  |....A ...P......|
         layer 1 premeta[1] | layer 1 premeta[2] | layer 1 premeta[3] | layer 1 meta[0] | layer 1 meta[1] | layer 1 meta[2] | layer 1 meta[3] | layer 1 meta[4] | layer 1 meta[5] | layer 1 meta[6] | layer 1 meta[7] | layer 1 meta[8] | layer 1 meta[9] | layer 1 reso[0] | layer 1 reso[2] | layer 1 reso[5]

`0x0070`  03 01 02 01 02 02 01 02 02 01 01 01 01 04 04 02  |................|
         layer 1 reso[6] | layer 1 reso[9] | layer 1 reso[15] | layer 1 reso[18] | layer 1 reso[24] | layer 1 reso[25] | layer 1 reso[29] | layer 1 reso[32] | layer 1 reso[36] | layer 1 reso[37] | layer 1 reso[40] | layer 1 reso[42] | layer 1 reso[44] | layer 1 reso[46] | layer 1 reso[49] | layer 1 reso[51]

`0x0080`  02 02 01 02 05 01 03 02 03 01 cb 40 00 00 08 04  |...........@....|
         layer 1 reso[59] | layer 1 reso[60] | layer 1 reso[62] | layer 1 reso[63] | layer 1 reso[69] | layer 1 reso[71] | layer 1 reso[72] | layer 1 reso[73] | layer 1 reso[74] | layer 1 reso[77] | layer 2 premeta[0] | layer 2 premeta[1] | layer 2 premeta[2] | layer 2 premeta[3] | layer 2 meta[0] | layer 2 meta[1]

`0x0090`  41 10 08 80 01 01 01 01 01 01 01 08 00 00 00 80  |A...............|
         layer 2 meta[4] | layer 2 meta[6] | layer 2 meta[7] | layer 2 meta[9] | layer 2 reso[4] | layer 2 reso[13] | layer 2 reso[33] | layer 2 reso[39] | layer 2 reso[51] | layer 2 reso[60] | layer 2 reso[72] | layer 3 premeta[0] | layer 3 premeta[1] | layer 3 premeta[2] | layer 3 premeta[3] | layer 3 meta[4]

`0x00a0`  01                                               |.|
         layer 3 reso[32]

## Verification Against Reference Tables

The decoded `reso` tables must match the `rdrp_out.bin_tbl_N.bin` files (where N = layer number).

| Layer | Reference | Status |
|------|--------|--------|
| #0 | `rdrp_out.bin_tbl_0.bin` (256 bytes) | ✅ matches |
| #1 | `rdrp_out.bin_tbl_1.bin` (256 bytes) | ✅ matches |
| #2 | `rdrp_out.bin_tbl_2.bin` (256 bytes) | ✅ matches |
| #3 | `rdrp_out.bin_tbl_3.bin` (256 bytes) | ✅ matches |
