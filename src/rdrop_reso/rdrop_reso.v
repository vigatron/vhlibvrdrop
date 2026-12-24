// ===========================================================================
// rdrop_reso — один конвейерный слой Apply-преобразования байта ячейки.
//
// При reso_en = 1:
//   reso_out = (reso_byte >= {4'b0, reso_layn})
//            ? (reso_byte + reso_vadd)
//            : reso_byte
// Сложение 8-битное, с естественным переполнением (mod 256).
//
// Выход регистровый: при reso_en = 0 удерживается предыдущее значение.
// rst — активный высокий, синхронный; сбрасывает reso_out в 0.
// Latency: 1 такт.
//
// Стандарт: Verilog-2005 (IEEE 1364-2005).
// ===========================================================================
module rdrop_reso (
    input  wire             clk,
    input  wire             rst,

    // Configured on parent level
    input  wire [3:0]       reso_layn,
    input  wire [7:0]       reso_vadd,

    // databyte
    input  wire             reso_en,
    input  wire [7:0]       reso_byte,

    // result
    output wire [7:0]       reso_out
);

    reg [7:0] reso_out_reg;

    assign reso_out = reso_out_reg;

    always @(posedge clk) begin
        if (rst) begin
            reso_out_reg <= 8'd0;
        end else if (reso_en) begin
            if (reso_byte >= {4'd0, reso_layn}) begin
                reso_out_reg <= reso_byte + reso_vadd;
            end else begin
                reso_out_reg <= reso_byte;
            end
        end
    end

endmodule
