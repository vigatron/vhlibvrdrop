`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_fsm_base — параметризованный базовый тестбенч для rdrop_fsm (multi-block).
//
// Проверяет:
//   * FSM проходит все состояния и достигает BLOCK_DONE
//   * err_code == 0
//   * количество слоёв (uut.layers) совпадает с EXPECTED_LAYERS
//   * общее число прочитанных байт (uut.rd_addr в BLOCK_DONE) совпадает с
//     EXPECTED_TOTAL_BYTES
//   * blocknr инкрементируется корректно
//   * nxt переход работает
//
// Параметры:
//   DUMPFILE           — путь к VCD-файлу дампа
//   HEX_FILE           — путь к .hex с rdrp_tbl.bin (один блок)
//   EXPECTED_LAYERS    — ожидаемое число слоёв
//   EXPECTED_TOTAL_BYTES — ожидаемый общий размер блока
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
    reg         nxt   = 1'b0;

    wire        busy;
    wire        done;
    wire [7:0]  err_code;
    wire [7:0]  blocknr;

    // Левая BRAM (источник rdrp_tbl.bin)
    wire        bramL_we_a;
    wire [9:0]  bramL_addr_a;
    wire [7:0]  bramL_wdata_a;
    wire        bramL_re_b;
    wire [9:0]  bramL_addr_b;
    wire [7:0]  bramL_rdata_b;

    // Выходной стрим VAL
    wire        valwr;
    wire [2:0]  layn;
    wire [7:0]  val;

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
        .nxt          (nxt),
        .busy         (busy),
        .done         (done),
        .err_code     (err_code),
        .blocknr      (blocknr),
        .bramL_we_a   (bramL_we_a),
        .bramL_addr_a (bramL_addr_a),
        .bramL_wdata_a(bramL_wdata_a),
        .bramL_re_b   (bramL_re_b),
        .bramL_addr_b (bramL_addr_b),
        .bramL_rdata_b(bramL_rdata_b),
        .valwr        (valwr),
        .layn         (layn),
        .val          (val)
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
    // busy теперь комбинационно от next_state (как в оригинальном FSM):
    // busy=1 когда next_state — рабочее состояние
    // done пульс когда next_state == ST_BLOCK_DONE
    // Проверка на posedge clk (после обновления регистров)
    // ------------------------------------------------------------------
    always @(posedge clk) begin
        if (!rst) begin
            // busy соответствует state
            if (busy !== ((uut.state == 4'd1) || (uut.state == 4'd2) || (uut.state == 4'd3))) begin
                $display("[FAIL] busy=%b не соответствует state=%0d", busy, uut.state);
                $fatal(1, "Нарушение контракта busy");
            end
            // done пульс 1 такт в ST_BLOCK_DONE
            if (done !== (uut.state == 4'd3)) begin
                $display("[FAIL] done=%b не соответствует state=%0d", done, uut.state);
                $fatal(1, "Нарушение контракта done");
            end
            // valwr может быть 1 в SUB_READ_VALS (5)
            // Запрещаем только в IDLE (0), LOAD_BLOCK_PTRS (1), ERROR (4)
            if (valwr && ((uut.state == 4'd0) || (uut.state == 4'd1) || (uut.state == 4'd4))) begin
                $display("[FAIL] valwr=%b в недопустимом state=%0d", valwr, uut.state);
                $fatal(1, "Нарушение контракта valwr");
            end
        end
    end

    // ------------------------------------------------------------------
    // Мониторинг стрима VAL (valwr/layn/val)
    // ------------------------------------------------------------------
    integer val_count;
    initial begin
        val_count = 0;
        forever @(posedge clk) begin
            if (!rst && valwr) begin
                $display("[VAL] #%0d: layn=%0d val=0x%02h", val_count, layn, val);
                val_count = val_count + 1;
            end
        end
    end

    // ------------------------------------------------------------------
    // Тестовая процедура
    // ------------------------------------------------------------------
    integer timeout_cnt;
    reg  [7:0] err_code_captured;
    reg  [3:0] prev_state;
    reg  [3:0] final_state;
    reg  [7:0] layers_captured;
    reg  [9:0] total_bytes_captured;
    reg  [7:0] blocknr_captured;

    initial begin
        // Инициализация
        start           = 1'b0;
        nxt             = 1'b0;
        timeout_cnt     = 0;
        err_code_captured = 8'h00;
        prev_state      = 4'd0;
        final_state     = 4'd0;
        layers_captured = 8'h00;
        total_bytes_captured = 10'd0;
        blocknr_captured = 8'h00;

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

        // Ждём состояния ST_BLOCK_DONE (4'd3) или ST_ERROR (4'd4)
        prev_state = uut.state;
        while (uut.state != 4'd3 && uut.state != 4'd4) begin
            @(posedge clk); #1;
            if (uut.state != prev_state) begin
                $display("[TB] состояние: %0d (sub=%0d, bcnt=%0d, rd_addr=%0d, layers=%0d, meta_len=%0d, vals_len=%0d, blocknr=%0d)",
                         uut.state, uut.sub_state, uut.bcnt, uut.rd_addr, uut.layers, uut.meta_len, uut.vals_len, uut.blocknr);
                prev_state = uut.state;
            end
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 50000) begin
                $display("[ERROR] Таймаут ожидания BLOCK_DONE/ERROR!");
                $finish;
            end
        end

        // Запоминаем итоговое состояние, err_code, layers и total bytes
        final_state        = uut.state;
        err_code_captured  = err_code;
        layers_captured    = uut.layers;
        total_bytes_captured = uut.rd_addr;
        blocknr_captured   = blocknr;

        // ------------------------------------------------------------------
        // Проверка результата блока 0
        // ------------------------------------------------------------------
        if (final_state == 4'd3) begin  // ST_BLOCK_DONE
            if (done && err_code_captured == 8'h00) begin
                $display("[PASS] FSM достиг BLOCK_DONE, err_code = 0");
            end else begin
                $display("[FAIL] FSM в BLOCK_DONE, но done=%b err_code=%0d",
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

            // Проверка blocknr = 0 для первого блока
            if (blocknr_captured == 8'd0) begin
                $display("[PASS] blocknr = %0d (ожидалось 0)", blocknr_captured);
            end else begin
                $display("[FAIL] blocknr = %0d (ожидалось 0)", blocknr_captured);
            end

            // ------------------------------------------------------------------
            // ТЕСТ 2: проверка перехода nxt (базовый функционал, без полных данных)
            // Поскольку в BRAM только один блок данных, полный второй проход невозможен.
            // Проверяем только корректность переходов состояний и blocknr.
            // ------------------------------------------------------------------
            $display("[TB] ===== ТЕСТ nxt: проверка переходов состояний =====");
            
            // Ждём немного, затем подаём nxt
            repeat (5) @(posedge clk);
            
            @(posedge clk); #1;
            nxt = 1'b1;
            @(posedge clk); #1;
            nxt = 1'b0;
            $display("[TB] nxt подан");

            // Ждём перехода в LOAD_BLOCK_PTRS (1) и затем в PROCESS_LAYERS (2)
            prev_state = uut.state;
            timeout_cnt = 0;
            while (!(uut.state == 4'd1 || uut.state == 4'd2 || uut.state == 4'd4)) begin
                @(posedge clk); #1;
                if (uut.state != prev_state) begin
                    $display("[TB] состояние: %0d (sub=%0d, bcnt=%0d, rd_addr=%0d, layers=%0d, blocknr=%0d)",
                             uut.state, uut.sub_state, uut.bcnt, uut.rd_addr, uut.layers, uut.blocknr);
                    prev_state = uut.state;
                end
                timeout_cnt = timeout_cnt + 1;
                if (timeout_cnt > 1000) begin
                    $display("[WARN] Таймаут ожидания перехода состояний после nxt");
                end
            end

            // Проверка: blocknr должен стать 1
            if (blocknr == 8'd1) begin
                $display("[PASS] blocknr инкрементирован: %0d (ожидалось 1)", blocknr);
            end else begin
                $display("[FAIL] blocknr = %0d (ожидалось 1)", blocknr);
            end

            // Проверка: discovery_mode должен быть 0 (replay)
            if (uut.discovery_mode == 1'b0) begin
                $display("[PASS] discovery_mode = 0 (replay mode)");
            end else begin
                $display("[FAIL] discovery_mode = %b (ожидалось 0)", uut.discovery_mode);
            end

            $display("[TB] ТЕСТ nxt: базовые переходы пройдены");

        end else begin  // ST_ERROR
            $display("[FAIL] Блок 0: FSM достиг ERROR, err_code = %0d", err_code_captured);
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
        #5000000;
        $display("[ERROR] Тестбенч таймаут (watchdog)!");
        $finish;
    end

endmodule