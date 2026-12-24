`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_fsm_base — параметризованный базовый тестбенч для rdrop_fsm.
//
// Проверяет:
//   * FSM проходит все состояния и достигает DONE
//   * err_code == 0
//   * количество слоёв (uut.layers) совпадает с EXPECTED_LAYERS
//   * общее число прочитанных байт (uut.rd_addr в DONE) совпадает с
//     EXPECTED_TOTAL_BYTES
//
// Параметры:
//   DUMPFILE           — путь к VCD-файлу дампа
//   HEX_FILE           — путь к .hex с rdrp_tbl.bin
//   EXPECTED_LAYERS    — ожидаемое число слоёв (из docs/exampledump)
//   EXPECTED_TOTAL_BYTES — ожидаемый общий размер (из docs/exampledump)
//
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_fsm_base #(
    parameter string DUMPFILE           = "build/tb_rdrop_fsm.vcd",
    parameter string HEX_FILE           = "tmp/rdrp_tbl_08b.hex",
    parameter int    EXPECTED_LAYERS    = 4,
    parameter int    EXPECTED_TOTAL_BYTES = 77
);

    // ------------------------------------------------------------------
    // Сигналы
    // ------------------------------------------------------------------
    reg         clk   = 1'b0;
    reg         rst   = 1'b1;
    reg         start = 1'b0;

    wire        busy;
    wire        done;
    wire [7:0]  err_code;

    // Левая BRAM (источник rdrp_tbl.bin)
    wire        bramL_we_a;
    wire [9:0]  bramL_addr_a;
    wire [7:0]  bramL_wdata_a;
    wire        bramL_re_b;
    wire [9:0]  bramL_addr_b;
    wire [7:0]  bramL_rdata_b;

    // Правая BRAM (не используется на этом этапе)
    wire        bramR_we_a;
    wire [9:0]  bramR_addr_a;
    wire [7:0]  bramR_wdata_a;
    wire        bramR_re_b;
    wire [9:0]  bramR_addr_b;
    wire [7:0]  bramR_rdata_b = 8'h00;

    // ------------------------------------------------------------------
    // Экземпляр левой BRAM
    // ------------------------------------------------------------------
    DPORT_RAM_1024x8 bramL (
        .clk       (clk),
        .we_a      (bramL_we_a),
        .addr_a    (bramL_addr_a),
        .wdata_a   (bramL_wdata_a),
        .re_b      (bramL_re_b),
        .addr_b    (bramL_addr_b),
        .rdata_b   (bramL_rdata_b)
    );

    // ------------------------------------------------------------------
    // Экземпляр DUT
    // ------------------------------------------------------------------
    rdrop_fsm uut (
        .clk          (clk),
        .rst          (rst),
        .start        (start),
        .busy         (busy),
        .done         (done),
        .err_code     (err_code),
        .bramL_we_a   (bramL_we_a),
        .bramL_addr_a (bramL_addr_a),
        .bramL_wdata_a(bramL_wdata_a),
        .bramL_re_b   (bramL_re_b),
        .bramL_addr_b (bramL_addr_b),
        .bramL_rdata_b(bramL_rdata_b),
        .bramR_we_a   (bramR_we_a),
        .bramR_addr_a (bramR_addr_a),
        .bramR_wdata_a(bramR_wdata_a),
        .bramR_re_b   (bramR_re_b),
        .bramR_addr_b (bramR_addr_b),
        .bramR_rdata_b(bramR_rdata_b)
    );

    // ------------------------------------------------------------------
    // Генерация тактового сигнала (100 МГц)
    // ------------------------------------------------------------------
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // ------------------------------------------------------------------
    // Сброс: удерживаем 5 тактов, затем снимаем
    // ------------------------------------------------------------------
    initial begin
        rst = 1'b1;
        repeat (5) @(negedge clk);
        rst = 1'b0;
    end

    // ------------------------------------------------------------------
    // VCD дамп
    // ------------------------------------------------------------------
    initial begin
        $dumpfile(DUMPFILE);
        $dumpvars(0, tb_rdrop_fsm_base);
    end

    // ------------------------------------------------------------------
    // Контроль временных контрактов busy/done
    // ------------------------------------------------------------------
    always @(negedge clk) begin
        if (!rst) begin
            if (busy !== ((uut.state == 3'd1) || (uut.state == 3'd2) ||
                          (uut.state == 3'd3) || (uut.state == 3'd4))) begin
                $display("[FAIL] busy=%b не соответствует state=%0d", busy, uut.state);
                $fatal(1, "Нарушение контракта busy");
            end
            if (done !== (uut.state == 3'd5)) begin
                $display("[FAIL] done=%b не соответствует state=%0d", done, uut.state);
                $fatal(1, "Нарушение контракта done");
            end
        end
    end

    // ------------------------------------------------------------------
    // Тестовая процедура
    // ------------------------------------------------------------------
    integer timeout_cnt;
    reg  [7:0] err_code_captured;
    reg  [2:0] prev_state;
    reg  [2:0] final_state;
    reg  [7:0] layers_captured;
    reg  [9:0] total_bytes_captured;

    initial begin
        // Инициализация
        start           = 1'b0;
        timeout_cnt     = 0;
        err_code_captured = 8'h00;
        prev_state      = 3'd0;
        final_state     = 3'd0;
        layers_captured = 8'h00;
        total_bytes_captured = 10'd0;

        // Ожидаем сброс + 10 тактов после сброса
        repeat (10) @(posedge clk);

        // Загружаем rdrp_tbl.bin в левую BRAM (имитируем внешний загрузчик
        // через порт A до start)
        $display("[TB] Загрузка %s в левую BRAM...", HEX_FILE);
        $readmemh(HEX_FILE, bramL.mem);
        $display("[TB] Загружено байт в bramL.mem");

        // Несколько тактов для установления памяти
        repeat (3) @(posedge clk);

        // Подаём start на 1 такт
        @(posedge clk); #1;
        start = 1'b1;
        @(posedge clk); #1;
        start = 1'b0;
        $display("[TB] start подан");

        // Ждём состояния DONE или ERROR
        prev_state = uut.state;
        while (uut.state != 3'd5 && uut.state != 3'd6) begin  // ST_DONE=5, ST_ERROR=6
            @(posedge clk); #1;
            if (uut.state != prev_state) begin
                $display("[TB] состояние: %0d (bcnt=%0d, rd_addr=%0d, layers=%0d, meta_len=%0d, vals_len=%0d)",
                         uut.state, uut.bcnt, uut.rd_addr, uut.layers, uut.meta_len, uut.vals_len);
                prev_state = uut.state;
            end
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 10000) begin
                $display("[ERROR] Таймаут ожидания DONE/ERROR!");
                $finish;
            end
        end

        // Запоминаем итоговое состояние, err_code, layers и total bytes
        final_state        = uut.state;
        err_code_captured  = err_code;
        layers_captured    = uut.layers;
        total_bytes_captured = uut.rd_addr;

        // ------------------------------------------------------------------
        // Проверка результата
        // ------------------------------------------------------------------
        if (final_state == 3'd5) begin  // ST_DONE
            if (done && err_code_captured == 8'h00) begin
                $display("[PASS] FSM достиг DONE, err_code = 0");
            end else begin
                $display("[FAIL] FSM в DONE, но done=%b err_code=%0d",
                         done, err_code_captured);
            end

            // Сверка количества слоёв
            if (layers_captured == EXPECTED_LAYERS) begin
                $display("[PASS] layers = %0d (ожидалось %0d)",
                         layers_captured, EXPECTED_LAYERS);
            end else begin
                $display("[FAIL] layers = %0d (ожидалось %0d)",
                         layers_captured, EXPECTED_LAYERS);
            end

            // Сверка общего числа прочитанных байт
            if (total_bytes_captured == EXPECTED_TOTAL_BYTES) begin
                $display("[PASS] total_bytes = %0d (ожидалось %0d)",
                         total_bytes_captured, EXPECTED_TOTAL_BYTES);
            end else begin
                $display("[FAIL] total_bytes = %0d (ожидалось %0d)",
                         total_bytes_captured, EXPECTED_TOTAL_BYTES);
            end
        end else begin  // ST_ERROR
            $display("[FAIL] FSM достиг ERROR, err_code = %0d",
                     err_code_captured);
        end

        // Финальная часть: 10 пустых тактов
        repeat (10) @(posedge clk);

        $display("[TB] Тест завершён.");
        $finish;
    end

    // ------------------------------------------------------------------
    // Watchdog timeout
    // ------------------------------------------------------------------
    initial begin
        #2000000;
        $display("[ERROR] Тестбенч таймаут (watchdog)!");
        $finish;
    end

endmodule
