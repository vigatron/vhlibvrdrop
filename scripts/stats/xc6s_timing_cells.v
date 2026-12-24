// ===========================================================================
// xc6s_timing_cells.v — timing-модель ячеек для STA Yosys под XC6SLX9-2.
//
// Задержки (ps) — максимальные задержки ячеек для speed grade -2 по DS162
// (Spartan-6 FPGA Data Sheet, Table 39 CLB Switching Characteristics):
//   TILO  = 380 ps
//   MUXF7 = 230 ps (0.61 - 0.38)
//   MUXF8 = 40 ps  (0.65 - 0.61)
//   CARRY4: TOPCY 0.72/0.71/0.49/0.48 ns, TAXCY 0.40/0.24/0.18/0.14 ns,
//           TBYP 0.13 ns, TCIN 0.29/0.46/0.41/0.44 ns
//   FDCE: TCKO 0.64 ns, setup D 0.74 ns, setup CE 0.59 ns, setup CLR 0.49 ns
//   FDRE: TCKO 0.64 ns, setup D 0.74 ns, setup CE 0.59 ns, setup R 0.49 ns
//
// Модель не учитывает routing и используется только для оценки Fmax.
// ===========================================================================

module INV(output O, input I);
  assign O = !I;
  specify
    (I => O) = 380;
  endspecify
endmodule

module LUT1(output O, input I0);
  parameter [1:0] INIT = 0;
  assign O = 1'b0;
  specify
    (I0 => O) = 380;
  endspecify
endmodule

module LUT2(output O, input I0, input I1);
  parameter [3:0] INIT = 0;
  assign O = 1'b0;
  specify
    (I0 => O) = 380;
    (I1 => O) = 380;
  endspecify
endmodule

module LUT3(output O, input I0, input I1, input I2);
  parameter [7:0] INIT = 0;
  assign O = 1'b0;
  specify
    (I0 => O) = 380;
    (I1 => O) = 380;
    (I2 => O) = 380;
  endspecify
endmodule

module LUT4(output O, input I0, input I1, input I2, input I3);
  parameter [15:0] INIT = 0;
  assign O = 1'b0;
  specify
    (I0 => O) = 380;
    (I1 => O) = 380;
    (I2 => O) = 380;
    (I3 => O) = 380;
  endspecify
endmodule

module LUT5(output O, input I0, input I1, input I2, input I3, input I4);
  parameter [31:0] INIT = 0;
  assign O = 1'b0;
  specify
    (I0 => O) = 380;
    (I1 => O) = 380;
    (I2 => O) = 380;
    (I3 => O) = 380;
    (I4 => O) = 380;
  endspecify
endmodule

module LUT6(output O, input I0, input I1, input I2, input I3, input I4, input I5);
  parameter [63:0] INIT = 0;
  assign O = 1'b0;
  specify
    (I0 => O) = 380;
    (I1 => O) = 380;
    (I2 => O) = 380;
    (I3 => O) = 380;
    (I4 => O) = 380;
    (I5 => O) = 380;
  endspecify
endmodule

module MUXF7(output O, input I0, input I1, input S);
  assign O = 1'b0;
  specify
    (I0 => O) = 230;
    (I1 => O) = 230;
    (S => O)  = 230;
  endspecify
endmodule

module MUXF8(output O, input I0, input I1, input S);
  assign O = 1'b0;
  specify
    (I0 => O) = 40;
    (I1 => O) = 40;
    (S => O)  = 40;
  endspecify
endmodule

// CARRY4 — 4-битное звено carry chain.
// Модель согласована с DS162:
//   S[j] -> CO[3] = TOPCY - TILO (для позиций A..D);
//   DI[j] -> CO[3] = TAXCY..TDXCY;
//   CI/CYINIT -> CO[3] = TBYP (0.13 ns на звено, 0.0325 ns на бит);
//   CI/CYINIT -> O[i] = TCINA..TCIND.
module CARRY4(
  output [3:0] CO,
  output [3:0] O,
  input        CI,
  input        CYINIT,
  input  [3:0] DI,
  input  [3:0] S
);
  assign CO = 4'b0;
  assign O  = 4'b0;
  specify
    (CI     => CO[0]) = 32;
    (CYINIT => CO[0]) = 32;
    (S[0]   => CO[0]) = 242;
    (DI[0]  => CO[0]) = 302;
    (CI     => O[0])  = 290;
    (CYINIT => O[0])  = 290;
    (S[0]   => O[0])  = 150;

    (CI     => CO[1]) = 65;
    (CYINIT => CO[1]) = 65;
    (S[0]   => CO[1]) = 275;
    (DI[0]  => CO[1]) = 335;
    (S[1]   => CO[1]) = 265;
    (DI[1]  => CO[1]) = 175;
    (CI     => O[1])  = 460;
    (CYINIT => O[1])  = 460;
    (S[1]   => O[1])  = 150;
    (S[0]   => O[1])  = 425;
    (DI[0]  => O[1])  = 485;

    (CI     => CO[2]) = 98;
    (CYINIT => CO[2]) = 98;
    (S[0]   => CO[2]) = 308;
    (DI[0]  => CO[2]) = 368;
    (S[1]   => CO[2]) = 298;
    (DI[1]  => CO[2]) = 208;
    (S[2]   => CO[2]) = 78;
    (DI[2]  => CO[2]) = 148;
    (CI     => O[2])  = 410;
    (CYINIT => O[2])  = 410;
    (S[2]   => O[2])  = 150;
    (S[0]   => O[2])  = 458;
    (DI[0]  => O[2])  = 518;
    (S[1]   => O[2])  = 448;
    (DI[1]  => O[2])  = 358;

    (CI     => CO[3]) = 130;
    (CYINIT => CO[3]) = 130;
    (S[0]   => CO[3]) = 340;
    (DI[0]  => CO[3]) = 400;
    (S[1]   => CO[3]) = 330;
    (DI[1]  => CO[3]) = 240;
    (S[2]   => CO[3]) = 110;
    (DI[2]  => CO[3]) = 180;
    (S[3]   => CO[3]) = 100;
    (DI[3]  => CO[3]) = 140;
    (CI     => O[3])  = 440;
    (CYINIT => O[3])  = 440;
    (S[3]   => O[3])  = 150;
    (S[0]   => O[3])  = 490;
    (DI[0]  => O[3])  = 550;
    (S[1]   => O[3])  = 480;
    (DI[1]  => O[3])  = 390;
    (S[2]   => O[3])  = 260;
    (DI[2]  => O[3])  = 330;
  endspecify
endmodule

module FDCE(
  output reg Q,
  input      C,
  input      CE,
  input      CLR,
  input      D
);
  parameter [0:0] INIT = 1'b0;
  initial Q <= INIT;
  always @(posedge C, posedge CLR)
    if (CLR) Q <= 1'b0;
    else if (CE) Q <= D;
  specify
    $setup(D,   posedge C, 740);
    $setup(CE,  posedge C, 590);
    $setup(CLR, posedge C, 490);
    (posedge C => (Q : D)) = 640;
  endspecify
endmodule

module FDRE(
  output reg Q,
  input      C,
  input      CE,
  input      R,
  input      D
);
  parameter [0:0] INIT = 1'b0;
  initial Q <= INIT;
  always @(posedge C)
    if (R) Q <= 1'b0;
    else if (CE) Q <= D;
  specify
    $setup(D,  posedge C, 740);
    $setup(CE, posedge C, 590);
    $setup(R,  posedge C, 490);
    (posedge C => (Q : D)) = 640;
  endspecify
endmodule

module BUFG(output O, input I);
  assign O = I;
  specify
    (I => O) = 0;
  endspecify
endmodule
