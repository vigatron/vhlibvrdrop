// ===========================================================================
// rdrop_fsm — конечный автомат управления двумя BRAM dport_ram_1024x8.
//
// Статус: интеграция состояний из notes.txt + format_spec.md.
// Стандарт: Verilog-2005 (IEEE 1364-2005), без enum.
//
// Архитектура:
//   * левая  BRAM — источник rdrp_tbl.bin; внешний загрузчик пишет через
//     порт A до start; FSM читает через порт B.
//   * правая BRAM — результат (восстановленная таблица, 256 байт); на этом
//     этапе не используется (письмо отключено, bramR_we_a = 0).
//
// Состояния (из notes.txt):
//   IDLE            — после RESET, ожидание start
//   READ_LAYS_COUNT — чтение 1 байта layers (адрес 0)
//   READ_PREMETA    — чтение 4 байт premeta, meta_len = popcount(premeta)
//   READ_META       — чтение meta_len байт meta, vals_len = popcount(meta байт)
//   READ_VALS       — чтение vals_len байт vals (никуда не пишем)
//   DONE            — завершение OK (done=1 на 1 такт в этом состоянии)
//   ERROR           — ошибка (err_code != 0)
//
// Формат rdrp_tbl.bin (format_spec.md):
//   байт 0 : layers (1..16)
//   для каждого слоя: premeta(4) + meta(popcount(premeta)) +
//                     reso/popcount(meta-байт как 256-битная маска)
//
// Особенность чтения порта B: синхронное чтение с латентностью 1 такт.
// read_req=1, пока bcnt < target; bramL_re_b = read_req && !addr_overflow.
// Когда все чтения фазы выданы, bramL_re_b=0 и на следующем такте приходит
// последний байт (re_b_d=1). Для ненулевых фаз переход происходит при
// re_b_d=1 && bcnt==target без пузыря; фазы с нулевой длиной
// (meta_len=0 / vals_len=0) занимают один такт на переход состояния.
// ===========================================================================
module rdrop_fsm (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    output reg        busy,
    output reg        done,
    output reg  [7:0] err_code,
    // левая BRAM dport_ram_1024x8 — источник rdrp_tbl.bin
    output wire       bramL_we_a,
    output wire [9:0] bramL_addr_a,
    output wire [7:0] bramL_wdata_a,
    output wire       bramL_re_b,
    output wire [9:0] bramL_addr_b,
    input  wire [7:0] bramL_rdata_b,
    // правая BRAM dport_ram_1024x8 — результат 256 байт
    output wire       bramR_we_a,
    output wire [9:0] bramR_addr_a,
    output wire [7:0] bramR_wdata_a,
    output wire       bramR_re_b,
    output wire [9:0] bramR_addr_b,
    input  wire [7:0] bramR_rdata_b
);

    // кодирование состояний (Verilog-2005, без enum)
    localparam [2:0] ST_IDLE           = 3'd0;
    localparam [2:0] ST_READ_LAYS_COUNT = 3'd1;
    localparam [2:0] ST_READ_PREMETA   = 3'd2;
    localparam [2:0] ST_READ_META      = 3'd3;
    localparam [2:0] ST_READ_VALS      = 3'd4;
    localparam [2:0] ST_DONE           = 3'd5;
    localparam [2:0] ST_ERROR          = 3'd6;

    // коды ошибок
    localparam [7:0] ERR_NONE              = 8'd0;
    localparam [7:0] ERR_LAYERS_ZERO       = 8'd1;
    localparam [7:0] ERR_LAYERS_TOO_MANY   = 8'd2;
    localparam [7:0] ERR_TABLE_OVERFLOW    = 8'd3;

    // ------------------------------------------------------------------
    // Регистры состояния
    // ------------------------------------------------------------------
    reg [2:0] state, next_state;

    // адрес и счётчики чтения левой BRAM (порт B)
    reg [10:0] rd_addr;     // адрес чтения (0..1023); бит 10 — выход за 1024
    reg [8:0] bcnt;         // счётчик выданных чтений в текущей фазе (0..256)
    reg       re_b_d;       // bramL_re_b с прошлого такта (данные готовы)

    // параметры текущего слоя
    reg [7:0] layers;       // число слоёв (из байта 0)
    reg [7:0] layer_idx;    // индекс текущего слоя (0..layers-1)
    reg [7:0] meta_len;     // длина META для текущего слоя
    reg [8:0] vals_len;     // длина VALS для текущего слоя (0..256)

    // накопление popcount при чтении premeta и meta
    reg [8:0] popcnt_acc;   // накопляющий счётчик popcount (0..256)

    // ------------------------------------------------------------------
    // popcount для 8 бит (результат 0..8)
    // ------------------------------------------------------------------
    function [3:0] popcount8;
        input [7:0] data;
        begin
            popcount8 = ({3'd0, data[0]} + {3'd0, data[1]}) +
                        ({3'd0, data[2]} + {3'd0, data[3]}) +
                        ({3'd0, data[4]} + {3'd0, data[5]}) +
                        ({3'd0, data[6]} + {3'd0, data[7]});
        end
    endfunction

    // Единый комбинационный popcount текущего байта BRAM и сумма с накопителем
    wire [3:0] rdata_popcnt;
    wire [8:0] popcnt_sum;
    wire       read_req;
    wire       addr_overflow;
    assign rdata_popcnt = popcount8(bramL_rdata_b);
    assign popcnt_sum   = popcnt_acc + {5'd0, rdata_popcnt};
    assign addr_overflow = rd_addr[10];

    // ------------------------------------------------------------------
    // Левая BRAM (источник): FSM читает через порт B,
    // внешний загрузчик пишет через порт A до start.
    //
    // read_req = 1, пока bcnt < target (не все чтения фазы выданы).
    // bramL_re_b = read_req && !addr_overflow: при выходе rd_addr за 1023
    // чтение не выдаётся, FSM переходит в ERROR (ERR_TABLE_OVERFLOW).
    // ------------------------------------------------------------------
    assign bramL_we_a   = 1'b0;
    assign bramL_addr_a = 10'd0;
    assign bramL_wdata_a = 8'd0;
    assign read_req     = (state == ST_READ_LAYS_COUNT && bcnt < 9'd1)  ||
                          (state == ST_READ_PREMETA   && bcnt < 9'd4)   ||
                          (state == ST_READ_META      && bcnt < {1'b0, meta_len}) ||
                          (state == ST_READ_VALS      && bcnt < vals_len);
    assign bramL_re_b   = read_req && !addr_overflow;
    assign bramL_addr_b = rd_addr[9:0];

    // ------------------------------------------------------------------
    // Правая BRAM (результат): не используется на этом этапе.
    // ------------------------------------------------------------------
    assign bramR_we_a   = 1'b0;
    assign bramR_addr_a = 10'd0;
    assign bramR_wdata_a = 8'd0;
    assign bramR_re_b   = 1'b0;
    assign bramR_addr_b = 10'd0;

    // ------------------------------------------------------------------
    // Задержка re_b на 1 такт для учёта латентности чтения порта B
    // ------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            re_b_d <= 1'b0;
        end else begin
            re_b_d <= bramL_re_b;
        end
    end

    // ------------------------------------------------------------------
    // Регистры состояния, адресов, счётчиков и параметров слоёв
    // ------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= ST_IDLE;
            busy      <= 1'b0;
            done      <= 1'b0;
            err_code  <= ERR_NONE;
            rd_addr   <= 11'd0;
            bcnt      <= 9'd0;
            layers    <= 8'd0;
            layer_idx <= 8'd0;
            meta_len  <= 8'd0;
            vals_len  <= 9'd0;
            popcnt_acc <= 9'd0;
        end else begin
            state <= next_state;

            // инкремент адреса и bcnt при выдаче чтения (bramL_re_b=1)
            if (bramL_re_b) begin
                rd_addr <= rd_addr + 11'd1;
                bcnt    <= bcnt + 9'd1;
            end

            case (state)
                ST_IDLE: begin
                    err_code <= ERR_NONE;
                    rd_addr  <= 11'd0;
                    bcnt     <= 9'd0;
                    layer_idx<= 8'd0;
                    popcnt_acc <= 9'd0;
                end

                ST_READ_LAYS_COUNT: begin
                    // данные для адреса 0 (layers) приходят на такте после
                    // выдачи чтения — захватываются через re_b_d
                    if (re_b_d) begin
                        layers <= bramL_rdata_b;
                    end
                end

                ST_READ_PREMETA, ST_READ_META: begin
                    if (re_b_d) begin
                        popcnt_acc <= popcnt_sum;
                    end
                end

                ST_READ_VALS: begin
                    // ничего не считаем, просто пропускаем байты
                end

                ST_DONE: begin
                    // done формируется ниже по next_state
                end

                ST_ERROR: begin
                    // busy/done формируются ниже по next_state
                end
            endcase

            // busy активен только в READ_*-состояниях; done — ровно 1 такт в DONE
            busy <= (next_state == ST_READ_LAYS_COUNT) ||
                    (next_state == ST_READ_PREMETA)    ||
                    (next_state == ST_READ_META)       ||
                    (next_state == ST_READ_VALS);
            done <= (next_state == ST_DONE);

            // сброс bcnt при переходах между состояниями/фазами чтения
            if (next_state != state)
                bcnt <= 9'd0;

            // инкремент layer_idx при переходе к следующему слою
            if (state == ST_READ_VALS && next_state == ST_READ_PREMETA)
                layer_idx <= layer_idx + 8'd1;

            // сохранение вычисленных длин при переходах:
            // popcnt_sum уже включает текущий (последний) байт фазы
            if (state == ST_READ_PREMETA && next_state == ST_READ_META)
                meta_len <= popcnt_sum[7:0];
            if (state == ST_READ_META     && next_state == ST_READ_VALS)
                vals_len  <= (meta_len == 8'd0) ? 9'd0 : popcnt_sum;

            // сброс popcnt_acc при входе в READ_PREMETA или READ_META
            if (next_state != state &&
                (next_state == ST_READ_PREMETA || next_state == ST_READ_META))
                popcnt_acc <= 9'd0;

            // управление err_code
            if (read_req && addr_overflow)
                err_code <= ERR_TABLE_OVERFLOW;
            else if (next_state == ST_ERROR && state == ST_READ_LAYS_COUNT) begin
                if (bramL_rdata_b == 8'd0)
                    err_code <= ERR_LAYERS_ZERO;
                else
                    err_code <= ERR_LAYERS_TOO_MANY;
            end
            if ((state == ST_ERROR || state == ST_DONE) && next_state == ST_IDLE)
                err_code <= ERR_NONE;
        end
    end

    // ------------------------------------------------------------------
    // Комбинационная логика переходов
    // ------------------------------------------------------------------
    always @(*) begin
        next_state = state;
        case (state)
            ST_IDLE: begin
                if (start)
                    next_state = ST_READ_LAYS_COUNT;
            end

            ST_READ_LAYS_COUNT: begin
                // 1 байт layers выдан и получен (re_b_d=1, bcnt==1)
                if (re_b_d && bcnt == 9'd1) begin
                    if (bramL_rdata_b == 8'd0)
                        next_state = ST_ERROR;
                    else if (bramL_rdata_b > 8'd16)
                        next_state = ST_ERROR;
                    else
                        next_state = ST_READ_PREMETA;
                end
            end

            ST_READ_PREMETA: begin
                // 4 байта premeta выданы и получены (re_b_d=1, bcnt==4)
                if (re_b_d && bcnt == 9'd4)
                    next_state = ST_READ_META;
            end

            ST_READ_META: begin
                if (meta_len == 8'd0) begin
                    // нет meta-байт, сразу к VALS
                    next_state = ST_READ_VALS;
                end else if (re_b_d && bcnt == {1'b0, meta_len}) begin
                    next_state = ST_READ_VALS;
                end
            end

            ST_READ_VALS: begin
                if (vals_len == 9'd0) begin
                    // нет vals-байт, сразу к следующему слою или DONE
                    if (layer_idx == layers - 8'd1)
                        next_state = ST_DONE;
                    else
                        next_state = ST_READ_PREMETA;
                end else if (re_b_d && bcnt == vals_len) begin
                    if (layer_idx == layers - 8'd1)
                        next_state = ST_DONE;
                    else
                        next_state = ST_READ_PREMETA;
                end
            end

            ST_DONE: begin
                next_state = ST_IDLE;
            end

            ST_ERROR: begin
                next_state = ST_IDLE;
            end
        endcase

        // попытка чтения за пределами BRAM 1024 байта — ошибка
        if (read_req && addr_overflow)
            next_state = ST_ERROR;
    end

endmodule
