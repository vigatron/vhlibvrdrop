// ===========================================================================
// rdrop_reso_chain — конвейер из x8 экземпляров rdrop_reso.
//
// Стадии идут в порядке слоёв Apply: 7 -> 6 -> 5 -> 4 -> 3 -> 2 -> 1 -> 0.
// reso_layn стадий — константы 7..0; наружу выведены 8 входов reso_vadd
// по одному на слой 0..7 (reso_vadd0 ... reso_vadd7).
// Неактивные слои (layers < 8) обходятся через reso_vadd = 0.
//
// Все стадии регистровые с общим reso_en и синхронным rst (активный высокий).
// Latency цепочки: 8 тактов; при reso_en = 0 выходы удерживаются.
//
// Стандарт: Verilog-2005 (IEEE 1364-2005).
// ===========================================================================
module rdrop_reso_chain (
    input  wire             clk,
    input  wire             rst,

    // Configured on parent level: upval для слоёв 0..7
    input  wire [7:0]       reso_vadd0,
    input  wire [7:0]       reso_vadd1,
    input  wire [7:0]       reso_vadd2,
    input  wire [7:0]       reso_vadd3,
    input  wire [7:0]       reso_vadd4,
    input  wire [7:0]       reso_vadd5,
    input  wire [7:0]       reso_vadd6,
    input  wire [7:0]       reso_vadd7,

    // databyte
    input  wire             reso_en,
    input  wire [7:0]       reso_byte,

    // result
    output wire [7:0]       reso_out
);

    wire [7:0] out_lay7;
    wire [7:0] out_lay6;
    wire [7:0] out_lay5;
    wire [7:0] out_lay4;
    wire [7:0] out_lay3;
    wire [7:0] out_lay2;
    wire [7:0] out_lay1;

    rdrop_reso u_lay7 (
        .clk       (clk),
        .rst       (rst),
        .reso_layn (4'd7),
        .reso_vadd (reso_vadd7),
        .reso_en   (reso_en),
        .reso_byte (reso_byte),
        .reso_out  (out_lay7)
    );

    rdrop_reso u_lay6 (
        .clk       (clk),
        .rst       (rst),
        .reso_layn (4'd6),
        .reso_vadd (reso_vadd6),
        .reso_en   (reso_en),
        .reso_byte (out_lay7),
        .reso_out  (out_lay6)
    );

    rdrop_reso u_lay5 (
        .clk       (clk),
        .rst       (rst),
        .reso_layn (4'd5),
        .reso_vadd (reso_vadd5),
        .reso_en   (reso_en),
        .reso_byte (out_lay6),
        .reso_out  (out_lay5)
    );

    rdrop_reso u_lay4 (
        .clk       (clk),
        .rst       (rst),
        .reso_layn (4'd4),
        .reso_vadd (reso_vadd4),
        .reso_en   (reso_en),
        .reso_byte (out_lay5),
        .reso_out  (out_lay4)
    );

    rdrop_reso u_lay3 (
        .clk       (clk),
        .rst       (rst),
        .reso_layn (4'd3),
        .reso_vadd (reso_vadd3),
        .reso_en   (reso_en),
        .reso_byte (out_lay4),
        .reso_out  (out_lay3)
    );

    rdrop_reso u_lay2 (
        .clk       (clk),
        .rst       (rst),
        .reso_layn (4'd2),
        .reso_vadd (reso_vadd2),
        .reso_en   (reso_en),
        .reso_byte (out_lay3),
        .reso_out  (out_lay2)
    );

    rdrop_reso u_lay1 (
        .clk       (clk),
        .rst       (rst),
        .reso_layn (4'd1),
        .reso_vadd (reso_vadd1),
        .reso_en   (reso_en),
        .reso_byte (out_lay2),
        .reso_out  (out_lay1)
    );

    rdrop_reso u_lay0 (
        .clk       (clk),
        .rst       (rst),
        .reso_layn (4'd0),
        .reso_vadd (reso_vadd0),
        .reso_en   (reso_en),
        .reso_byte (out_lay1),
        .reso_out  (reso_out)
    );

endmodule
