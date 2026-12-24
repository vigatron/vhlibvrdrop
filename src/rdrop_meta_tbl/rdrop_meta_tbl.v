// ===========================================================================
// rdrop_meta_tbl — мета-таблица 32 байта (8 бит × 32).
//
// Пишет data_val в metatbl[meta_idx] по стробу meta_wr && data_wr.
// Чтение: rd_data = metatbl[rd_idx] (комбинационно).
// rst очищает всю таблицу в 0.
//
// Стандарт: Verilog-2005 (IEEE 1364-2005).
// rst — активный высокий.
// ===========================================================================
module rdrop_meta_tbl (
    input  wire             clk,
    input  wire             rst,

    input  wire             meta_wr,
    input  wire [7:0]       meta_idx,
    input  wire             data_wr,
    input  wire [7:0]       data_val,

    input  wire [4:0]       rd_idx,
    output wire [7:0]       rd_data
);

    reg  [7:0] metatbl [0:31];
    integer    i;

    assign rd_data = metatbl[rd_idx];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1) begin
                metatbl[i] <= 8'd0;
            end
        end else begin
            if (meta_wr && data_wr) begin
                metatbl[meta_idx[4:0]] <= data_val;
            end
        end
    end

endmodule
