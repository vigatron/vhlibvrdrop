# `rdrp_tbl.bin` Dump — `qwen3.5-9b-vec-4096`

- **File:** `examples/qwen3.5-9b-vec-4096/rdrop/rdrp_tbl.bin`
- **File size:** 286 bytes
- **Layers:** 8
- **Total bytes decoded:** 286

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
- **premeta:** `ff ff 00 00`
  - premeta bit mask (MSB-first): `11111111 11111111 00000000 00000000`
  - Set bits of premeta: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]
  - Number of meta bytes: 16
  - Meta (index:value): [(0, 'ff'), (1, 'ff'), (2, 'ff'), (3, 'ff'), (4, 'ff'), (5, 'ff'), (6, 'ff'), (7, 'ff'), (8, 'ff'), (9, 'ff'), (10, 'ff'), (11, 'ff'), (12, 'ff'), (13, 'ff'), (14, 'ff'), (15, 'ff')]
  - Set bits of the meta buffer (reso indices): [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116, 117, 118, 119, 120, 121, 122, 123, 124, 125, 126, 127]
  - Number of reso bytes: 128
  - Reso (index:value): [(0, '73'), (1, '72'), (2, '74'), (3, '73'), (4, '72'), (5, '71'), (6, '73'), (7, '73'), (8, '73'), (9, '74'), (10, '75'), (11, '71'), (12, '72'), (13, '6f'), (14, '71'), (15, '73'), (16, '73'), (17, '72'), (18, '6e'), (19, '74'), (20, '72'), (21, '72'), (22, '6e'), (23, '73'), (24, '73'), (25, '6a'), (26, '74'), (27, '73'), (28, '72'), (29, '73'), (30, '75'), (31, '70'), (32, '73'), (33, '74'), (34, '72'), (35, '73'), (36, '74'), (37, '74'), (38, '73'), (39, '71'), (40, '74'), (41, '6b'), (42, '74'), (43, '71'), (44, '72'), (45, '70'), (46, '73'), (47, '6e'), (48, '73'), (49, '74'), (50, '71'), (51, '72'), (52, '72'), (53, '74'), (54, '74'), (55, '74'), (56, '70'), (57, '73'), (58, '73'), (59, '6d'), (60, '71'), (61, '74'), (62, '71'), (63, '75'), (64, '73'), (65, '71'), (66, '72'), (67, '71'), (68, '71'), (69, '69'), (70, '75'), (71, '73'), (72, '74'), (73, '70'), (74, '74'), (75, '75'), (76, '71'), (77, '72'), (78, '74'), (79, '73'), (80, '74'), (81, '6c'), (82, '72'), (83, '73'), (84, '72'), (85, '73'), (86, '75'), (87, '71'), (88, '72'), (89, '70'), (90, '75'), (91, '74'), (92, '74'), (93, '70'), (94, '73'), (95, '75'), (96, '73'), (97, '74'), (98, '74'), (99, '75'), (100, '74'), (101, '71'), (102, '75'), (103, '74'), (104, '72'), (105, '72'), (106, '73'), (107, '73'), (108, '72'), (109, '74'), (110, '75'), (111, '74'), (112, '71'), (113, '75'), (114, '71'), (115, '72'), (116, '71'), (117, '70'), (118, '72'), (119, '71'), (120, '70'), (121, '73'), (122, '74'), (123, '72'), (124, '71'), (125, '74'), (126, '74'), (127, '74')]
- **Layer size:** 148 bytes = 4 (premeta) + 16 (meta) + 128 (reso)
- **End offset (next layer starts at):** `0x0095` (byte 149)

## Layer #1

- **Start offset:** `0x0095` (byte 149)
- **premeta:** `ff ff 00 00`
  - premeta bit mask (MSB-first): `11111111 11111111 00000000 00000000`
  - Set bits of premeta: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]
  - Number of meta bytes: 16
  - Meta (index:value): [(0, '12'), (1, 'de'), (2, 'e8'), (3, '45'), (4, '83'), (5, '5d'), (6, '30'), (7, 'f2'), (8, '5c'), (9, '48'), (10, '69'), (11, 'c0'), (12, '84'), (13, 'd8'), (14, 'af'), (15, 'c2')]
  - Set bits of the meta buffer (reso indices): [3, 6, 8, 9, 11, 12, 13, 14, 16, 17, 18, 20, 25, 29, 31, 32, 38, 39, 41, 43, 44, 45, 47, 50, 51, 56, 57, 58, 59, 62, 65, 67, 68, 69, 73, 76, 81, 82, 84, 87, 88, 89, 96, 101, 104, 105, 107, 108, 112, 114, 116, 117, 118, 119, 120, 121, 126]
  - Number of reso bytes: 57
  - Reso (index:value): [(3, '01'), (6, '01'), (8, '01'), (9, '01'), (11, '01'), (12, '02'), (13, '05'), (14, '04'), (16, '01'), (17, '01'), (18, '04'), (20, '01'), (25, '09'), (29, '02'), (31, '01'), (32, '01'), (38, '01'), (39, '01'), (41, '09'), (43, '01'), (44, '01'), (45, '01'), (47, '04'), (50, '02'), (51, '01'), (56, '03'), (57, '01'), (58, '01'), (59, '02'), (62, '02'), (65, '02'), (67, '02'), (68, '02'), (69, '07'), (73, '02'), (76, '02'), (81, '07'), (82, '02'), (84, '01'), (87, '03'), (88, '01'), (89, '01'), (96, '01'), (101, '01'), (104, '02'), (105, '01'), (107, '01'), (108, '01'), (112, '01'), (114, '02'), (116, '01'), (117, '02'), (118, '01'), (119, '02'), (120, '01'), (121, '01'), (126, '01')]
- **Layer size:** 77 bytes = 4 (premeta) + 16 (meta) + 57 (reso)
- **End offset (next layer starts at):** `0x00e2` (byte 226)

## Layer #2

- **Start offset:** `0x00e2` (byte 226)
- **premeta:** `75 53 00 00`
  - premeta bit mask (MSB-first): `01110101 01010011 00000000 00000000`
  - Set bits of premeta: [1, 2, 3, 5, 7, 9, 11, 14, 15]
  - Number of meta bytes: 9
  - Meta (index:value): [(1, '10'), (2, '22'), (3, '01'), (5, '04'), (7, '10'), (9, '04'), (11, '40'), (14, '80'), (15, '90')]
  - Set bits of the meta buffer (reso indices): [11, 18, 22, 31, 45, 59, 77, 89, 112, 120, 123]
  - Number of reso bytes: 11
  - Reso (index:value): [(11, '01'), (18, '01'), (22, '04'), (31, '01'), (45, '01'), (59, '03'), (77, '01'), (89, '01'), (112, '01'), (120, '01'), (123, '01')]
- **Layer size:** 24 bytes = 4 (premeta) + 9 (meta) + 11 (reso)
- **End offset (next layer starts at):** `0x00fa` (byte 250)

## Layer #3

- **Start offset:** `0x00fa` (byte 250)
- **premeta:** `80 80 00 00`
  - premeta bit mask (MSB-first): `10000000 10000000 00000000 00000000`
  - Set bits of premeta: [0, 8]
  - Number of meta bytes: 2
  - Meta (index:value): [(0, '04'), (8, '04')]
  - Set bits of the meta buffer (reso indices): [5, 69]
  - Number of reso bytes: 2
  - Reso (index:value): [(5, '01'), (69, '01')]
- **Layer size:** 8 bytes = 4 (premeta) + 2 (meta) + 2 (reso)
- **End offset (next layer starts at):** `0x0102` (byte 258)

## Layer #4

- **Start offset:** `0x0102` (byte 258)
- **premeta:** `00 00 00 00`
  - premeta bit mask (MSB-first): `00000000 00000000 00000000 00000000`
  - Set bits of premeta: []
  - Number of meta bytes: 0
  - Meta (index:value): — (all zeros)
  - Set bits of the meta buffer (reso indices): []
  - Number of reso bytes: 0
  - Reso (index:value): — (all zeros)
- **Layer size:** 4 bytes = 4 (premeta) + 0 (meta) + 0 (reso)
- **End offset (next layer starts at):** `0x0106` (byte 262)

## Layer #5

- **Start offset:** `0x0106` (byte 262)
- **premeta:** `10 00 00 00`
  - premeta bit mask (MSB-first): `00010000 00000000 00000000 00000000`
  - Set bits of premeta: [3]
  - Number of meta bytes: 1
  - Meta (index:value): [(3, '04')]
  - Set bits of the meta buffer (reso indices): [29]
  - Number of reso bytes: 1
  - Reso (index:value): [(29, '01')]
- **Layer size:** 6 bytes = 4 (premeta) + 1 (meta) + 1 (reso)
- **End offset (next layer starts at):** `0x010c` (byte 268)

## Layer #6

- **Start offset:** `0x010c` (byte 268)
- **premeta:** `21 02 00 00`
  - premeta bit mask (MSB-first): `00100001 00000010 00000000 00000000`
  - Set bits of premeta: [2, 7, 14]
  - Number of meta bytes: 3
  - Meta (index:value): [(2, '10'), (7, '20'), (14, '02')]
  - Set bits of the meta buffer (reso indices): [19, 58, 118]
  - Number of reso bytes: 3
  - Reso (index:value): [(19, '01'), (58, '01'), (118, '01')]
- **Layer size:** 10 bytes = 4 (premeta) + 3 (meta) + 3 (reso)
- **End offset (next layer starts at):** `0x0116` (byte 278)

## Layer #7

- **Start offset:** `0x0116` (byte 278)
- **premeta:** `01 04 00 00`
  - premeta bit mask (MSB-first): `00000001 00000100 00000000 00000000`
  - Set bits of premeta: [7, 13]
  - Number of meta bytes: 2
  - Meta (index:value): [(7, '80'), (13, '20')]
  - Set bits of the meta buffer (reso indices): [56, 106]
  - Number of reso bytes: 2
  - Reso (index:value): [(56, '01'), (106, '01')]
- **Layer size:** 8 bytes = 4 (premeta) + 2 (meta) + 2 (reso)
- **End offset (next layer starts at):** `0x011e` (byte 286)

## Annotated Hex Dump

Each line is 16 bytes. The fields it covers are listed below each line.

`0x0000`  08 ff ff 00 00 ff ff ff ff ff ff ff ff ff ff ff  |................|
         layer 0 premeta[0] | layer 0 premeta[1] | layer 0 premeta[2] | layer 0 premeta[3] | layer 0 meta[0] | layer 0 meta[1] | layer 0 meta[2] | layer 0 meta[3] | layer 0 meta[4] | layer 0 meta[5] | layer 0 meta[6] | layer 0 meta[7] | layer 0 meta[8] | layer 0 meta[9] | layer 0 meta[10]

`0x0010`  ff ff ff ff ff 73 72 74 73 72 71 73 73 73 74 75  |.....srtsrqssstu|
         layer 0 meta[11] | layer 0 meta[12] | layer 0 meta[13] | layer 0 meta[14] | layer 0 meta[15] | layer 0 reso[0] | layer 0 reso[1] | layer 0 reso[2] | layer 0 reso[3] | layer 0 reso[4] | layer 0 reso[5] | layer 0 reso[6] | layer 0 reso[7] | layer 0 reso[8] | layer 0 reso[9] | layer 0 reso[10]

`0x0020`  71 72 6f 71 73 73 72 6e 74 72 72 6e 73 73 6a 74  |qroqssrntrrnssjt|
         layer 0 reso[11] | layer 0 reso[12] | layer 0 reso[13] | layer 0 reso[14] | layer 0 reso[15] | layer 0 reso[16] | layer 0 reso[17] | layer 0 reso[18] | layer 0 reso[19] | layer 0 reso[20] | layer 0 reso[21] | layer 0 reso[22] | layer 0 reso[23] | layer 0 reso[24] | layer 0 reso[25] | layer 0 reso[26]

`0x0030`  73 72 73 75 70 73 74 72 73 74 74 73 71 74 6b 74  |srsupstrsttsqtkt|
         layer 0 reso[27] | layer 0 reso[28] | layer 0 reso[29] | layer 0 reso[30] | layer 0 reso[31] | layer 0 reso[32] | layer 0 reso[33] | layer 0 reso[34] | layer 0 reso[35] | layer 0 reso[36] | layer 0 reso[37] | layer 0 reso[38] | layer 0 reso[39] | layer 0 reso[40] | layer 0 reso[41] | layer 0 reso[42]

`0x0040`  71 72 70 73 6e 73 74 71 72 72 74 74 74 70 73 73  |qrpsnstqrrtttpss|
         layer 0 reso[43] | layer 0 reso[44] | layer 0 reso[45] | layer 0 reso[46] | layer 0 reso[47] | layer 0 reso[48] | layer 0 reso[49] | layer 0 reso[50] | layer 0 reso[51] | layer 0 reso[52] | layer 0 reso[53] | layer 0 reso[54] | layer 0 reso[55] | layer 0 reso[56] | layer 0 reso[57] | layer 0 reso[58]

`0x0050`  6d 71 74 71 75 73 71 72 71 71 69 75 73 74 70 74  |mqtqusqrqqiustpt|
         layer 0 reso[59] | layer 0 reso[60] | layer 0 reso[61] | layer 0 reso[62] | layer 0 reso[63] | layer 0 reso[64] | layer 0 reso[65] | layer 0 reso[66] | layer 0 reso[67] | layer 0 reso[68] | layer 0 reso[69] | layer 0 reso[70] | layer 0 reso[71] | layer 0 reso[72] | layer 0 reso[73] | layer 0 reso[74]

`0x0060`  75 71 72 74 73 74 6c 72 73 72 73 75 71 72 70 75  |uqrtstlrsrsuqrpu|
         layer 0 reso[75] | layer 0 reso[76] | layer 0 reso[77] | layer 0 reso[78] | layer 0 reso[79] | layer 0 reso[80] | layer 0 reso[81] | layer 0 reso[82] | layer 0 reso[83] | layer 0 reso[84] | layer 0 reso[85] | layer 0 reso[86] | layer 0 reso[87] | layer 0 reso[88] | layer 0 reso[89] | layer 0 reso[90]

`0x0070`  74 74 70 73 75 73 74 74 75 74 71 75 74 72 72 73  |ttpsusttutqutrrs|
         layer 0 reso[91] | layer 0 reso[92] | layer 0 reso[93] | layer 0 reso[94] | layer 0 reso[95] | layer 0 reso[96] | layer 0 reso[97] | layer 0 reso[98] | layer 0 reso[99] | layer 0 reso[100] | layer 0 reso[101] | layer 0 reso[102] | layer 0 reso[103] | layer 0 reso[104] | layer 0 reso[105] | layer 0 reso[106]

`0x0080`  73 72 74 75 74 71 75 71 72 71 70 72 71 70 73 74  |srtutquqrqprqpst|
         layer 0 reso[107] | layer 0 reso[108] | layer 0 reso[109] | layer 0 reso[110] | layer 0 reso[111] | layer 0 reso[112] | layer 0 reso[113] | layer 0 reso[114] | layer 0 reso[115] | layer 0 reso[116] | layer 0 reso[117] | layer 0 reso[118] | layer 0 reso[119] | layer 0 reso[120] | layer 0 reso[121] | layer 0 reso[122]

`0x0090`  72 71 74 74 74 ff ff 00 00 12 de e8 45 83 5d 30  |rqttt.......E.]0|
         layer 0 reso[123] | layer 0 reso[124] | layer 0 reso[125] | layer 0 reso[126] | layer 0 reso[127] | layer 1 premeta[0] | layer 1 premeta[1] | layer 1 premeta[2] | layer 1 premeta[3] | layer 1 meta[0] | layer 1 meta[1] | layer 1 meta[2] | layer 1 meta[3] | layer 1 meta[4] | layer 1 meta[5] | layer 1 meta[6]

`0x00a0`  f2 5c 48 69 c0 84 d8 af c2 01 01 01 01 01 02 05  |.\Hi............|
         layer 1 meta[7] | layer 1 meta[8] | layer 1 meta[9] | layer 1 meta[10] | layer 1 meta[11] | layer 1 meta[12] | layer 1 meta[13] | layer 1 meta[14] | layer 1 meta[15] | layer 1 reso[3] | layer 1 reso[6] | layer 1 reso[8] | layer 1 reso[9] | layer 1 reso[11] | layer 1 reso[12] | layer 1 reso[13]

`0x00b0`  04 01 01 04 01 09 02 01 01 01 01 09 01 01 01 04  |................|
         layer 1 reso[14] | layer 1 reso[16] | layer 1 reso[17] | layer 1 reso[18] | layer 1 reso[20] | layer 1 reso[25] | layer 1 reso[29] | layer 1 reso[31] | layer 1 reso[32] | layer 1 reso[38] | layer 1 reso[39] | layer 1 reso[41] | layer 1 reso[43] | layer 1 reso[44] | layer 1 reso[45] | layer 1 reso[47]

`0x00c0`  02 01 03 01 01 02 02 02 02 02 07 02 02 07 02 01  |................|
         layer 1 reso[50] | layer 1 reso[51] | layer 1 reso[56] | layer 1 reso[57] | layer 1 reso[58] | layer 1 reso[59] | layer 1 reso[62] | layer 1 reso[65] | layer 1 reso[67] | layer 1 reso[68] | layer 1 reso[69] | layer 1 reso[73] | layer 1 reso[76] | layer 1 reso[81] | layer 1 reso[82] | layer 1 reso[84]

`0x00d0`  03 01 01 01 01 02 01 01 01 01 02 01 02 01 02 01  |................|
         layer 1 reso[87] | layer 1 reso[88] | layer 1 reso[89] | layer 1 reso[96] | layer 1 reso[101] | layer 1 reso[104] | layer 1 reso[105] | layer 1 reso[107] | layer 1 reso[108] | layer 1 reso[112] | layer 1 reso[114] | layer 1 reso[116] | layer 1 reso[117] | layer 1 reso[118] | layer 1 reso[119] | layer 1 reso[120]

`0x00e0`  01 01 75 53 00 00 10 22 01 04 10 04 40 80 90 01  |..uS..."....@...|
         layer 1 reso[121] | layer 1 reso[126] | layer 2 premeta[0] | layer 2 premeta[1] | layer 2 premeta[2] | layer 2 premeta[3] | layer 2 meta[1] | layer 2 meta[2] | layer 2 meta[3] | layer 2 meta[5] | layer 2 meta[7] | layer 2 meta[9] | layer 2 meta[11] | layer 2 meta[14] | layer 2 meta[15] | layer 2 reso[11]

`0x00f0`  01 04 01 01 03 01 01 01 01 01 80 80 00 00 04 04  |................|
         layer 2 reso[18] | layer 2 reso[22] | layer 2 reso[31] | layer 2 reso[45] | layer 2 reso[59] | layer 2 reso[77] | layer 2 reso[89] | layer 2 reso[112] | layer 2 reso[120] | layer 2 reso[123] | layer 3 premeta[0] | layer 3 premeta[1] | layer 3 premeta[2] | layer 3 premeta[3] | layer 3 meta[0] | layer 3 meta[8]

`0x0100`  01 01 00 00 00 00 10 00 00 00 04 01 21 02 00 00  |............!...|
         layer 3 reso[5] | layer 3 reso[69] | layer 4 premeta[0] | layer 4 premeta[1] | layer 4 premeta[2] | layer 4 premeta[3] | layer 5 premeta[0] | layer 5 premeta[1] | layer 5 premeta[2] | layer 5 premeta[3] | layer 5 meta[3] | layer 5 reso[29] | layer 6 premeta[0] | layer 6 premeta[1] | layer 6 premeta[2] | layer 6 premeta[3]

`0x0110`  10 20 02 01 01 01 01 04 00 00 80 20 01 01        |. ......... ..|
         layer 6 meta[2] | layer 6 meta[7] | layer 6 meta[14] | layer 6 reso[19] | layer 6 reso[58] | layer 6 reso[118] | layer 7 premeta[0] | layer 7 premeta[1] | layer 7 premeta[2] | layer 7 premeta[3] | layer 7 meta[7] | layer 7 meta[13] | layer 7 reso[56] | layer 7 reso[106]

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
