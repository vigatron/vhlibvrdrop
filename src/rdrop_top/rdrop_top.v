module rdrop_top (
    input  wire       clk,
    input  wire       rst,
    input  wire       clear,
    input  wire [3:0] bsize,
    // шина загрузки таблицы (rdrp_tbl.bin)
    input  wire [7:0] datatbl,
    input  wire       datatblen,
    // шина входного потока для декодирования
    input  wire [7:0] data,
    input  wire       dataen,
    // шина восстановленного потока
    output reg  [7:0] dataout,
    output reg        datawr,
    // статус
    output reg        ready,
    output reg        busy,
    output reg        done,
    output reg  [7:0] err_code
);

    // ------------------------------------------------------------
    // Внутренний FSM управления
    // ------------------------------------------------------------
    localparam [2:0]
        ST_IDLE       = 3'd0,
        ST_LOAD_TBL   = 3'd1,
        ST_RUN_FSM    = 3'd2,
        ST_READY      = 3'd3,
        ST_ERROR      = 3'd4;

    reg [2:0] state, next_state;

    // ------------------------------------------------------------
    // Регистры загрузки таблицы
    // ------------------------------------------------------------
    reg [9:0] load_addr;
    reg       clear_d;
    reg [2:0] prev_state;
    reg       fsm_started;
    reg       fsm_nxt_reg;
    reg       tbl_processing;       // 1 = обрабатываем табличные блоки (multi-block)
    reg       first_block_done;     // 1 = первый блок успешно обработан (для детекции конца таблицы)
    reg       tbl_done;             // импульс: таблица полностью обработана

    // ------------------------------------------------------------
    // Сигналы левой BRAM (DPORT_RAM_1024x8) — порт A (загрузка)
    // ------------------------------------------------------------
    wire        bramL_we_a;
    wire [9:0]  bramL_addr_a;
    wire [7:0]  bramL_wdata_a;

    assign bramL_we_a    = (state == ST_LOAD_TBL) && datatblen && (load_addr < 10'd1023);
    assign bramL_addr_a  = load_addr;
    assign bramL_wdata_a = datatbl;

    // ------------------------------------------------------------
    // Инстанцирование левой BRAM (источник rdrp_tbl.bin)
    // Порт B: в ST_RUN_FSM — rdrop_fsm, в ST_READY — движок upval.
    // ------------------------------------------------------------
    wire        bramL_re_b;
    wire [9:0]  bramL_addr_b;
    wire [7:0]  bramL_rdata_b;

    wire        fsm_re_b;
    wire [9:0]  fsm_addr_b;
    wire        up_re_b;
    wire [9:0]  up_addr_b;

    assign bramL_re_b    = (state == ST_READY) ? up_re_b   : fsm_re_b;
    assign bramL_addr_b  = (state == ST_READY) ? up_addr_b : fsm_addr_b;

    DPORT_RAM_1024x8 u_bram_left (
        .clk      (clk),
        .we_a     (bramL_we_a),
        .addr_a   (bramL_addr_a),
        .wdata_a  (bramL_wdata_a),
        .re_b     (bramL_re_b),
        .addr_b   (bramL_addr_b),
        .rdata_b  (bramL_rdata_b)
    );

    // ------------------------------------------------------------
    // Инстанцирование rdrop_fsm
    // ------------------------------------------------------------
    reg         fsm_start;
    reg         fsm_nxt;
    wire        fsm_busy;
    wire        fsm_done;
    wire [7:0]  fsm_err_code;
    wire        fsm_valwr;
    wire [2:0]  fsm_layn;
    wire [7:0]  fsm_val;
    wire [7:0]  fsm_meta_rd_data_0, fsm_meta_rd_data_1, fsm_meta_rd_data_2, fsm_meta_rd_data_3;
    wire [7:0]  fsm_meta_rd_data_4, fsm_meta_rd_data_5, fsm_meta_rd_data_6, fsm_meta_rd_data_7;
    wire [9:0]  fsm_addr_vals0, fsm_addr_vals1, fsm_addr_vals2, fsm_addr_vals3;
    wire [9:0]  fsm_addr_vals4, fsm_addr_vals5, fsm_addr_vals6, fsm_addr_vals7;
    wire [4:0]  up_meta_rd_idx;

    rdrop_fsm u_fsm (
        .clk            (clk),
        .rst            (rst),
        .start          (fsm_start),
        .nxt            (fsm_nxt),
        .busy           (fsm_busy),
        .done           (fsm_done),
        .err_code       (fsm_err_code),
        .bramL_we_a     (),
        .bramL_addr_a   (),
        .bramL_wdata_a  (),
        .bramL_re_b     (fsm_re_b),
        .bramL_addr_b   (fsm_addr_b),
        .bramL_rdata_b  (bramL_rdata_b),
        .valwr          (fsm_valwr),
        .layn           (fsm_layn),
        .val            (fsm_val),
        .meta_rd_idx    (up_meta_rd_idx),
        .meta_rd_data_0 (fsm_meta_rd_data_0),
        .meta_rd_data_1 (fsm_meta_rd_data_1),
        .meta_rd_data_2 (fsm_meta_rd_data_2),
        .meta_rd_data_3 (fsm_meta_rd_data_3),
        .meta_rd_data_4 (fsm_meta_rd_data_4),
        .meta_rd_data_5 (fsm_meta_rd_data_5),
        .meta_rd_data_6 (fsm_meta_rd_data_6),
        .meta_rd_data_7 (fsm_meta_rd_data_7),
        .addr_vals0     (fsm_addr_vals0),
        .addr_vals1     (fsm_addr_vals1),
        .addr_vals2     (fsm_addr_vals2),
        .addr_vals3     (fsm_addr_vals3),
        .addr_vals4     (fsm_addr_vals4),
        .addr_vals5     (fsm_addr_vals5),
        .addr_vals6     (fsm_addr_vals6),
        .addr_vals7     (fsm_addr_vals7)
    );

    // ------------------------------------------------------------
    // 8 экземпляров rdrop_dval — буфер VAL-байтов по слоям
    // wr = fsm_valwr && (fsm_layn == layer)
    // update = fsm_done (коммит всех слоёв при завершении FSM)
    // ------------------------------------------------------------
    wire [7:0] dval_out [0:7];
    genvar gi;
    generate
        for (gi = 0; gi < 8; gi = gi + 1) begin : G_DVAL
            rdrop_dval u_dval (
                .clk    (clk),
                .rst    (rst),
                .inval  (fsm_val),
                .wr     (fsm_valwr && (fsm_layn == gi[2:0])),
                .update (fsm_done),
                .outval (dval_out[gi])
            );
        end
    endgenerate

    // ------------------------------------------------------------
    // Счётчик ячеек и байт внутри ячейки для декодирования
    // ------------------------------------------------------------
    reg [7:0] cell_idx;      // индекс ячейки 0..255
    reg [4:0] byte_in_cell;  // байт внутри ячейки 0..31 (5 бит)
    reg [7:0] cell_idx_next;
    reg [4:0] byte_in_cell_next;

    // Приём байта: только в ST_READY при ready=1
    wire data_accept;
    assign data_accept = (state == ST_READY) && ready && dataen;

    // ------------------------------------------------------------
    // Движок upval на лету (вариант B):
    //   meta_tbl[lay] (маска 256 бит) + ptr_vals[lay] (указатель на vals
    //   в левой BRAM) -> upval_cur[lay] на текущую 32-байтную ячейку.
    //   Prefetch следующей ячейки выполняется в фоне (<= 8 чтений BRAM
    //   на ячейку при бюджете 32 такта).
    // ------------------------------------------------------------
    reg [9:0] ptr_vals   [0:7];
    reg [7:0] upval_cur  [0:7];
    reg [7:0] upval_next [0:7];

    localparam [1:0]
        PF_IDLE = 2'd0,
        PF_RUN  = 2'd1,
        PF_DONE = 2'd2;

    reg [1:0] pf_state;
    reg [2:0] pf_layer;
    reg [7:0] pf_cell;
    reg       pf_valid;
    reg       cur_valid;
    reg       rd_pending;
    reg [2:0] rd_layer;

    reg [7:0] pf_meta_byte;
    reg       pf_bit;
    reg [9:0] up_addr_mux;
    wire [2:0] pf_bit_sel;

    assign pf_bit_sel   = 3'd7 - pf_cell[2:0];
    assign up_meta_rd_idx = pf_cell[7:3];

    always @* begin
        case (pf_layer)
            3'd0: pf_meta_byte = fsm_meta_rd_data_0;
            3'd1: pf_meta_byte = fsm_meta_rd_data_1;
            3'd2: pf_meta_byte = fsm_meta_rd_data_2;
            3'd3: pf_meta_byte = fsm_meta_rd_data_3;
            3'd4: pf_meta_byte = fsm_meta_rd_data_4;
            3'd5: pf_meta_byte = fsm_meta_rd_data_5;
            3'd6: pf_meta_byte = fsm_meta_rd_data_6;
            default: pf_meta_byte = fsm_meta_rd_data_7;
        endcase
        pf_bit = pf_meta_byte[pf_bit_sel];
    end

    always @* begin
        case (pf_layer)
            3'd0: up_addr_mux = ptr_vals[0];
            3'd1: up_addr_mux = ptr_vals[1];
            3'd2: up_addr_mux = ptr_vals[2];
            3'd3: up_addr_mux = ptr_vals[3];
            3'd4: up_addr_mux = ptr_vals[4];
            3'd5: up_addr_mux = ptr_vals[5];
            3'd6: up_addr_mux = ptr_vals[6];
            default: up_addr_mux = ptr_vals[7];
        endcase
    end

    assign up_re_b   = (state == ST_READY) && (pf_state == PF_RUN) && pf_bit;
    assign up_addr_b = up_addr_mux;

    integer ui;
    always @(posedge clk) begin
        if (rst) begin
            for (ui = 0; ui < 8; ui = ui + 1) begin
                ptr_vals[ui]   <= 10'd0;
                upval_cur[ui]  <= 8'd0;
                upval_next[ui] <= 8'd0;
            end
            pf_state   <= PF_IDLE;
            pf_layer   <= 3'd0;
            pf_cell    <= 8'd0;
            pf_valid   <= 1'b0;
            cur_valid  <= 1'b0;
            rd_pending <= 1'b0;
            rd_layer   <= 3'd0;
        end else begin
            // Захват данных BRAM-чтения, выданного на предыдущем такте
            if (rd_pending)
                upval_next[rd_layer] <= bramL_rdata_b;

            // Запрос чтения текущего шага prefetch + инкремент ptr_vals
            rd_pending <= (state == ST_READY) && (pf_state == PF_RUN) && pf_bit;
            if ((state == ST_READY) && (pf_state == PF_RUN) && pf_bit) begin
                rd_layer <= pf_layer;
                ptr_vals[pf_layer] <= ptr_vals[pf_layer] + 10'd1;
            end

            // Защёлкнуть базовые addr_vals в момент завершения табличного
            // блока FSM (до replay-прохода, который сдвигает указатели)
            if (state == ST_RUN_FSM && fsm_done) begin
                ptr_vals[0] <= fsm_addr_vals0;
                ptr_vals[1] <= fsm_addr_vals1;
                ptr_vals[2] <= fsm_addr_vals2;
                ptr_vals[3] <= fsm_addr_vals3;
                ptr_vals[4] <= fsm_addr_vals4;
                ptr_vals[5] <= fsm_addr_vals5;
                ptr_vals[6] <= fsm_addr_vals6;
                ptr_vals[7] <= fsm_addr_vals7;
            end

            if (state != ST_READY) begin
                pf_state   <= PF_IDLE;
                pf_valid   <= 1'b0;
                cur_valid  <= 1'b0;
                rd_pending <= 1'b0;
                for (ui = 0; ui < 8; ui = ui + 1) begin
                    upval_cur[ui]  <= 8'd0;
                    upval_next[ui] <= 8'd0;
                end
            end else if (prev_state == ST_RUN_FSM) begin
                // Вход в ST_READY: запуск prefetch ячейки 0
                pf_state   <= PF_RUN;
                pf_layer   <= 3'd0;
                pf_cell    <= 8'd0;
                pf_valid   <= 1'b0;
                cur_valid  <= 1'b0;
                rd_pending <= 1'b0;
                for (ui = 0; ui < 8; ui = ui + 1) begin
                    upval_cur[ui]  <= 8'd0;
                    upval_next[ui] <= 8'd0;
                end
            end else begin
                case (pf_state)
                    PF_RUN: begin
                        if (pf_layer == 3'd7)
                            pf_state <= PF_DONE;
                        else
                            pf_layer <= pf_layer + 3'd1;
                    end
                    PF_DONE: begin
                        if (!rd_pending) begin
                            pf_valid <= 1'b1;
                            pf_state <= PF_IDLE;
                        end
                    end
                    default: ;
                endcase

                // Первая ячейка: загрузить prefetch в рабочий регистр
                if (!cur_valid && pf_valid) begin
                    for (ui = 0; ui < 8; ui = ui + 1)
                        upval_cur[ui] <= upval_next[ui];
                    cur_valid <= 1'b1;
                    pf_valid  <= 1'b0;
                    pf_cell   <= 8'd1;
                    pf_layer  <= 3'd0;
                    pf_state  <= PF_RUN;
                    rd_pending<= 1'b0;
                    for (ui = 0; ui < 8; ui = ui + 1)
                        upval_next[ui] <= 8'd0;
                end else if (data_accept && (byte_in_cell == 5'd31) && pf_valid) begin
                    // Граница ячейки: следующая ячейка уже prefetch'нута
                    for (ui = 0; ui < 8; ui = ui + 1)
                        upval_cur[ui] <= upval_next[ui];
                    pf_valid  <= 1'b0;
                    pf_cell   <= cell_idx + 8'd2;
                    pf_layer  <= 3'd0;
                    pf_state  <= PF_RUN;
                    rd_pending<= 1'b0;
                    for (ui = 0; ui < 8; ui = ui + 1)
                        upval_next[ui] <= 8'd0;
                end
            end
        end
    end

    // ------------------------------------------------------------
    // bsize -> активные слои маскирование (Task 26)
    // bsize 0..7: активны слои 0..bsize, остальные -> 0
    // bsize 8..10: все 8 слоёв активны
    // ------------------------------------------------------------
    reg [2:0] active_layers_max;  // максимальный активный слой (0..7)
    wire [7:0] reso_vadd_masked [0:7];

    always @(posedge clk) begin
        if (rst) begin
            active_layers_max <= 3'd7;
        end else if (prev_state == ST_RUN_FSM && state == ST_READY) begin
            // Зафиксировать при входе в READY
            if (bsize <= 4'd7)
                active_layers_max <= bsize[2:0];
            else
                active_layers_max <= 3'd7;
        end
    end

    // Маскирование неактивных слоёв (upval текущей ячейки)
    assign reso_vadd_masked[0] = (0 <= active_layers_max) ? upval_cur[0] : 8'd0;
    assign reso_vadd_masked[1] = (1 <= active_layers_max) ? upval_cur[1] : 8'd0;
    assign reso_vadd_masked[2] = (2 <= active_layers_max) ? upval_cur[2] : 8'd0;
    assign reso_vadd_masked[3] = (3 <= active_layers_max) ? upval_cur[3] : 8'd0;
    assign reso_vadd_masked[4] = (4 <= active_layers_max) ? upval_cur[4] : 8'd0;
    assign reso_vadd_masked[5] = (5 <= active_layers_max) ? upval_cur[5] : 8'd0;
    assign reso_vadd_masked[6] = (6 <= active_layers_max) ? upval_cur[6] : 8'd0;
    assign reso_vadd_masked[7] = (7 <= active_layers_max) ? upval_cur[7] : 8'd0;

    // ------------------------------------------------------------
    // Инстанцирование rdrop_reso_chain
    // reso_en=1 на всё время ST_READY (dummy-байты при data_accept=0),
    // чтобы конвейер гарантированно продвигался и выполнял drain
    // последних 8 байт после окончания потока. reso_byte/data_accept
    // комбинационные (без входного регистра), latency 8 тактов.
    // ------------------------------------------------------------
    wire        reso_en_w;
    wire [7:0]  reso_byte_w;
    wire [7:0]  reso_out;

    assign reso_en_w   = (state == ST_READY);
    assign reso_byte_w = data_accept ? data : 8'd0;

    rdrop_reso_chain u_reso_chain (
        .clk       (clk),
        .rst       (rst),
        .reso_vadd0 (reso_vadd_masked[0]),
        .reso_vadd1 (reso_vadd_masked[1]),
        .reso_vadd2 (reso_vadd_masked[2]),
        .reso_vadd3 (reso_vadd_masked[3]),
        .reso_vadd4 (reso_vadd_masked[4]),
        .reso_vadd5 (reso_vadd_masked[5]),
        .reso_vadd6 (reso_vadd_masked[6]),
        .reso_vadd7 (reso_vadd_masked[7]),
        .reso_en   (reso_en_w),
        .reso_byte (reso_byte_w),
        .reso_out  (reso_out)
    );

    // ------------------------------------------------------------
    // Pipeline для datawr (латентность 8 тактов)
    // ------------------------------------------------------------
    reg [7:0] datawr_pipe;

    // ------------------------------------------------------------
    // Block handshake для данных (ST_READY)
    // ------------------------------------------------------------
    localparam [1:0]
        DEC_WAIT_READY = 2'd0,  // ждём готовности к новому блоку
        DEC_IN_BLOCK   = 2'd1,  // принимаем байты блока
        DEC_BLOCK_END  = 2'd2;  // последний байт принят, проверяем ready для следующего

    reg [1:0] dec_state, dec_state_next;
    reg [10:0] byte_cnt;         // счётчик байт в текущем блоке (до 2048 = 11 бит)
    reg [10:0] block_size_bytes; // размер блока из bsize
    reg [3:0]  bsize_reg;        // зафиксированный bsize при входе в READY

    // Функция: bsize -> размер блока в байтах
    function automatic [10:0] bsize_to_bytes;
        input [3:0] bsize;
        begin
            case (bsize)
                4'd0:  bsize_to_bytes = 11'd2;
                4'd1:  bsize_to_bytes = 11'd4;
                4'd2:  bsize_to_bytes = 11'd8;
                4'd3:  bsize_to_bytes = 11'd16;
                4'd4:  bsize_to_bytes = 11'd32;
                4'd5:  bsize_to_bytes = 11'd64;
                4'd6:  bsize_to_bytes = 11'd128;
                4'd7:  bsize_to_bytes = 11'd256;
                4'd8:  bsize_to_bytes = 11'd512;
                4'd9:  bsize_to_bytes = 11'd1024;
                4'd10: bsize_to_bytes = 11'd2048;
                default: bsize_to_bytes = 11'd32;
            endcase
        end
    endfunction

    // Комбинационная логика под-FSM декодирования
    always @* begin
        dec_state_next = dec_state;
        case (dec_state)
            DEC_WAIT_READY: begin
                // Готовы к новому блоку, ждём принятый байт
                if (data_accept)
                    dec_state_next = DEC_IN_BLOCK;
            end
            DEC_IN_BLOCK: begin
                // Принимаем байты блока
                if (data_accept && byte_cnt == block_size_bytes - 11'd1)
                    dec_state_next = DEC_BLOCK_END;
            end
            DEC_BLOCK_END: begin
                // Последний байт блока принят. ready=1 в этом такте.
                // Если data_accept=1 сразу -> следующий блок начинается
                if (data_accept)
                    dec_state_next = DEC_IN_BLOCK;
                else
                    dec_state_next = DEC_WAIT_READY;
            end
            default: dec_state_next = DEC_WAIT_READY;
        endcase
    end

    // ------------------------------------------------------------
    // FSM: комбинационная логика переходов
    // ------------------------------------------------------------
    always @* begin
        next_state = state;
        case (state)
            ST_IDLE: begin
                if (clear)
                    next_state = ST_LOAD_TBL;
            end
            ST_LOAD_TBL: begin
                if (!clear)
                    next_state = ST_RUN_FSM;
                else if (load_addr >= 10'd1023 && datatblen)
                    next_state = ST_ERROR;
            end
            ST_RUN_FSM: begin
                // Переход в READY когда таблица полностью обработана
                // tbl_done пульсует 1 такт при завершении таблицы (overflow, err_code=2 после блока, или !fsm_busy)
                if (tbl_done) begin
                    next_state = ST_READY;
                end else if (fsm_done && tbl_processing) begin
                    if (fsm_err_code == 8'd3) begin  // ERR_TABLE_OVERFLOW = конец таблицы
                        // tbl_done будет установлен в последовательной логике
                    end else if (fsm_err_code != 8'd0) begin
                        next_state = ST_ERROR;
                    end
                    // Если err_code == 0 и busy == 1 -> продолжаем tbl_processing (nxt будет послан)
                    // Если err_code == 0 и busy == 0 -> таблица кончилась нормально
                    else if (!fsm_busy) begin
                        // tbl_done будет установлен в последовательной логике
                    end
                end
            end
            ST_READY: begin
                if (clear)
                    next_state = ST_LOAD_TBL;
            end
            ST_ERROR: begin
                if (clear)
                    next_state = ST_LOAD_TBL;
            end
            default: next_state = ST_ERROR;
        endcase
    end

    // ------------------------------------------------------------
    // Логика счётчика ячеек/байт (комбинационная)
    // ------------------------------------------------------------
    always @* begin
        cell_idx_next     = cell_idx;
        byte_in_cell_next = byte_in_cell;
        if (prev_state == ST_RUN_FSM && state == ST_READY) begin
            // Вход в READY: счётчики ячеек с нуля
            cell_idx_next     = 8'd0;
            byte_in_cell_next = 5'd0;
        end else if (data_accept) begin
            if (byte_in_cell == 5'd31) begin
                byte_in_cell_next = 5'd0;
                cell_idx_next     = cell_idx + 1'b1;
            end else begin
                byte_in_cell_next = byte_in_cell + 1'b1;
            end
        end
    end

    // ------------------------------------------------------------
    // FSM: последовательная логика состояний и выходов
    // ------------------------------------------------------------
    always @(posedge clk) begin
        if (rst) begin
            state           <= ST_IDLE;
            load_addr       <= 10'd0;
            clear_d         <= 1'b0;
            fsm_start       <= 1'b0;
            fsm_nxt_reg     <= 1'b0;
            ready           <= 1'b0;
            busy            <= 1'b0;
            done            <= 1'b0;
            err_code        <= 8'd0;
            dataout         <= 8'd0;
            datawr          <= 1'b0;
            fsm_started     <= 1'b0;
            tbl_processing  <= 1'b0;
            first_block_done<= 1'b0;
            tbl_done        <= 1'b0;
            datawr_pipe     <= 8'd0;
            cell_idx        <= 8'd0;
            byte_in_cell    <= 5'd0;
            dec_state       <= DEC_WAIT_READY;
            byte_cnt        <= 11'd0;
            block_size_bytes<= 11'd32;
            bsize_reg       <= 4'd4;
        end else begin
            prev_state     <= state;
            state          <= next_state;
            clear_d        <= clear;
            cell_idx       <= cell_idx_next;
            byte_in_cell   <= byte_in_cell_next;

            // fsm_nxt по умолчанию 0, установим в ST_RUN_FSM когда нужно
            fsm_nxt_reg <= 1'b0;

            // Управление загрузкой таблицы и выходами — по текущему состоянию
            case (state)
                ST_IDLE: begin
                    load_addr       <= 10'd0;
                    ready           <= 1'b0;
                    busy            <= 1'b0;
                    done            <= 1'b0;
                    err_code        <= 8'd0;
                    dataout         <= 8'd0;
                    datawr          <= 1'b0;
                    fsm_start       <= 1'b0;
                    fsm_started     <= 1'b0;
                    tbl_processing  <= 1'b0;
                    first_block_done<= 1'b0;
                    tbl_done        <= 1'b0;
                    datawr_pipe     <= 8'd0;
                    cell_idx        <= 8'd0;
                    byte_in_cell    <= 5'd0;
                end

                ST_LOAD_TBL: begin
                    busy         <= 1'b1;
                    ready        <= 1'b0;
                    done         <= 1'b0;
                    fsm_start    <= 1'b0;
                    fsm_started  <= 1'b0;
                    tbl_processing <= 1'b0;
                    first_block_done <= 1'b0;
                    tbl_done       <= 1'b0;
                    if (prev_state == ST_IDLE || prev_state == ST_ERROR)
                        load_addr <= 10'd0;
                    
                    if (datatblen && load_addr < 10'd1023) begin
                        load_addr <= load_addr + 1'b1;
                    end
                    if (load_addr == 10'd1023 && datatblen) begin
                        err_code <= 8'd3; // ERR_TABLE_OVERFLOW
                    end
                end

                ST_RUN_FSM: begin
                    busy  <= 1'b1;
                    ready <= 1'b0;
                    
                    if (!fsm_started && !fsm_busy) begin
                        // Первый блок: посылаем start
                        fsm_start      <= 1'b1;
                        fsm_started    <= 1'b1;
                        tbl_processing <= 1'b1;
                        first_block_done <= 1'b0;
                        fsm_nxt_reg    <= 1'b0;
                    end else if (tbl_processing) begin
                        // Последующие блоки: посылаем nxt после каждого done
                        fsm_start <= 1'b0;
                        
                        if (fsm_done) begin
                            if (fsm_err_code == 8'd3) begin
                                // ERR_TABLE_OVERFLOW = конец таблицы
                                tbl_processing <= 1'b0;
                                tbl_done       <= 1'b1;
                                err_code       <= 8'd0;
                                fsm_nxt_reg    <= 1'b0;
                            end else if (fsm_err_code != 8'd0) begin
                                // Реальная ошибка
                                tbl_processing <= 1'b0;
                                err_code       <= fsm_err_code;
                                fsm_nxt_reg    <= 1'b0;
                            end else begin
                                // Блок успешно обработан
                                first_block_done <= 1'b1;
                                if (!fsm_busy) begin
                                    // FSM сам ушёл в IDLE
                                    tbl_processing <= 1'b0;
                                    tbl_done       <= 1'b1;
                                    fsm_nxt_reg    <= 1'b0;
                                end else begin
                                    // Есть следующий блок - посылаем nxt
                                    fsm_nxt_reg <= 1'b1;
                                end
                            end
                        end else if (!fsm_busy && first_block_done && (fsm_err_code == 8'd2)) begin
                            // FSM ушёл в ERROR после успешного блока с ERR_LAYERS_TOO_MANY
                            // Это нормальное завершение для single-block таблиц
                            tbl_processing <= 1'b0;
                            tbl_done       <= 1'b1;
                            err_code       <= 8'd0;
                            fsm_nxt_reg    <= 1'b0;
                        end else begin
                            fsm_nxt_reg <= 1'b0;
                            tbl_done    <= 1'b0;
                            // Проброс ошибки FSM, если она возникла между done
                            if (fsm_err_code != 8'd0)
                                err_code <= fsm_err_code;
                        end
                    end else begin
                        // Не в tbl_processing (уже завершили)
                        fsm_start <= 1'b0;
                        fsm_nxt_reg <= 1'b0;
                    end

                    done <= fsm_done;
                end

                ST_READY: begin
                    busy         <= 1'b0;
                    done         <= 1'b0;
                    fsm_start    <= 1'b0;
                    fsm_started  <= 1'b0;
                    tbl_processing <= 1'b0;
                    fsm_nxt_reg  <= 1'b0;

                    // Зафиксировать bsize при входе в READY
                    if (prev_state == ST_RUN_FSM) begin
                        bsize_reg        <= bsize;
                        block_size_bytes <= bsize_to_bytes(bsize);
                        dec_state        <= DEC_WAIT_READY;
                        byte_cnt         <= 11'd0;
                    end else begin
                        dec_state <= dec_state_next;
                    end

                    // ready=1 только после загрузки upval первой ячейки;
                    // на последнем байте ячейки ждём готовности prefetch
                    // следующей ячейки.
                    if (clear)
                        ready <= 1'b0;
                    else
                        ready <= cur_valid && ((byte_in_cell != 5'd31) || pf_valid);
                end

                ST_ERROR: begin
                    busy         <= 1'b0;
                    ready        <= 1'b0;
                    fsm_start    <= 1'b0;
                    fsm_started  <= 1'b0;
                    tbl_processing <= 1'b0;
                    fsm_nxt_reg  <= 1'b0;
                end
            endcase

            // Выход fsm_nxt
            fsm_nxt <= fsm_nxt_reg;

            // Обновление счётчика байт в блоке
            if (state == ST_READY && dec_state == DEC_IN_BLOCK && data_accept) begin
                byte_cnt <= byte_cnt + 11'd1;
            end else if (state == ST_READY && dec_state == DEC_BLOCK_END && data_accept) begin
                // Начало следующего блока
                byte_cnt <= 11'd1;
            end else if (state == ST_READY && dec_state == DEC_WAIT_READY && data_accept) begin
                // Начало первого блока
                byte_cnt <= 11'd1;
            end else if (prev_state == ST_RUN_FSM && state == ST_READY) begin
                // Сброс при входе в READY
                byte_cnt <= 11'd0;
            end

            // Декодирование через rdrop_reso_chain в состоянии READY.
            // reso_en/reso_byte — комбинационные (см. wire выше);
            // datawr — задержанная на 8 тактов версия data_accept;
            // dataout регистрируется из reso_out каждый такт READY.
            if (state == ST_READY) begin
                datawr_pipe <= {datawr_pipe[6:0], data_accept};
                datawr      <= datawr_pipe[7];
                dataout     <= reso_out;
            end else begin
                datawr      <= datawr_pipe[7];  // продолжаем drain pipeline
                datawr_pipe <= {datawr_pipe[6:0], 1'b0};
            end
        end
    end

endmodule