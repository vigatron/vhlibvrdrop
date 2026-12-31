// ===========================================================================
// rdrop_meta_idxs — последовательный декодер индексов meta из premeta.
//
// Принимает 4 байта premeta (битовая маска 32 бита, MSB-first).
// После premeta_wr индексы установленных бит выдаются на выходе meta_idx
// по одному (байт 0..31) за такт со стробом meta_wr, всего meta_size раз.
//
// Порядок битов premeta: MSB-first — бит 0 = premeta[31], ..., бит 31 = premeta[0].
// (см. docs/exampledump/format_spec.md)
//
// Выходы:
//   meta_size [4:0] — общее число установленных битов (popcount, 0..32; 32→0)
//   meta_wr   — строб валидности meta_idx (1 такт на каждый индекс)
//   meta_idx  [7:0] — текущий индекс установленного бита (валиден при meta_wr=1)
//
// Стандарт: Verilog-2005 (IEEE 1364-2005), без enum.
// rst — активный высокий.
// ===========================================================================
module rdrop_meta_idxs (
    input  wire             clk,
    input  wire             rst,

    input  wire             premeta_wr,
    input  wire [31:0]      premeta,

    output wire [4:0]       meta_size,
    output wire             meta_wr,
    output wire [7:0]       meta_idx
);

    // ------------------------------------------------------------------
    // Внутренние регистры
    // ------------------------------------------------------------------
    reg  [31:0] premeta_reg;   // защёлкнутая premeta
    reg  [31:0] remaining;     // биты, которые ещё не выданы
    reg  [4:0]  size_reg;      // popcount(premeta) — общее число индексов
    reg  [4:0]  emitted_cnt;   // сколько индексов уже выдано
    reg         meta_wr_reg;   // строб валидности текущего индекса
    reg  [7:0]  meta_idx_reg;  // текущий индекс (байт)

    assign meta_size = size_reg;
    assign meta_wr   = meta_wr_reg;
    assign meta_idx  = meta_idx_reg;

    // ------------------------------------------------------------------
    // popcount 8 бит (результат 0..8)
    // ------------------------------------------------------------------
    function [3:0] popcount8;
        input [7:0] data;
        reg [3:0] sum;
        begin
            sum = ({3'd0, data[0]} + {3'd0, data[1]}) +
                  ({3'd0, data[2]} + {3'd0, data[3]}) +
                  ({3'd0, data[4]} + {3'd0, data[5]}) +
                  ({3'd0, data[6]} + {3'd0, data[7]});
            popcount8 = sum;
        end
    endfunction

    // ------------------------------------------------------------------
    // popcount 32 бита (результат 0..32, в 5 битах 32 → 0)
    // ------------------------------------------------------------------
    function [4:0] popcount32;
        input [31:0] data;
        reg [5:0] total;
        begin
            total = {2'd0, popcount8(data[ 7: 0])} +
                    {2'd0, popcount8(data[15: 8])} +
                    {2'd0, popcount8(data[23:16])} +
                    {2'd0, popcount8(data[31:24])};
            popcount32 = total[4:0];
        end
    endfunction

    // ------------------------------------------------------------------
    // Позиция старшего установленного бита (MSB), 0..31.
    // Возвращает 0, если битов нет (не вызывать при size==0).
    // ------------------------------------------------------------------
    function [4:0] msb_pos;
        input [31:0] data;
        reg [4:0] p;
        integer i;
        begin
            p = 5'd0;
            // Идём от 0 к 31: последним запишется индекс старшего установленного бита
            for (i = 0; i <= 31; i = i + 1) begin
                if (data[i])
                    p = i[4:0];
            end
            msb_pos = p;
        end
    endfunction

    // ------------------------------------------------------------------
    // Управление выдачей индексов
    // ------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            premeta_reg  <= 32'd0;
            remaining    <= 32'd0;
            size_reg     <= 5'd0;
            emitted_cnt  <= 5'd0;
            meta_wr_reg  <= 1'b0;
            meta_idx_reg <= 8'd0;
        end else begin
            meta_wr_reg <= 1'b0;  // по умолчанию строб сброшен

            if (premeta_wr) begin
                // Защёлкнуть новую premeta и начать выдачу
                premeta_reg  <= premeta;
                remaining    <= premeta;
                size_reg     <= popcount32(premeta);
                emitted_cnt  <= 5'd0;
                meta_idx_reg <= 8'd0;
            end else if (emitted_cnt < size_reg) begin
                // Выдать следующий индекс (MSB-first)
                meta_wr_reg  <= 1'b1;
                meta_idx_reg <= 8'd31 - {3'd0, msb_pos(remaining)};
                remaining    <= remaining & ~(32'h1 << msb_pos(remaining));
                emitted_cnt  <= emitted_cnt + 5'd1;
            end
        end
    end

endmodule
