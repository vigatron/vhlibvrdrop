// ===========================================================================
// rdrop_dval — регистр с буфером входного значения.
// Два 8-битных регистра: val_buff (буфер записи) и val (рабочий регистр).
// wr     — защёлкивает inval в val_buff.
// update — копирует val_buff в val.
// outval — выход val.
// Стандарт: Verilog-2005 (IEEE 1364-2005).
// rst — активный высокий, асинхронный.
// ===========================================================================
module rdrop_dval (
    input  wire         clk,
    input  wire         rst,

    input  wire [7:0]   inval,
    input  wire         wr,
    input  wire         update,

    output wire [7:0]   outval
);

    reg [7:0] val_buff;
    reg [7:0] val;

    assign outval = val;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_buff <= 8'd0;
            val      <= 8'd0;
        end else begin
            if (wr) begin
                val_buff <= inval;
            end
            if (update) begin
                val <= val_buff;
            end
        end
    end

endmodule