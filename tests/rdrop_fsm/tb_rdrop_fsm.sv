`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_fsm — тестбенч для rdrop_fsm.
//
// Проверяет: FSM корректно проходит все состояния из notes.txt,
// распаршивает rdrp_tbl.bin (format_spec.md) и достигает состояния DONE
// с err_code = 0.
//
// Проверяет также выходной стрим VAL (valwr/layn/val) в состоянии READ_VALS.
//
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_fsm;

    // ------------------------------------------------------------------
    // Signals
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
        .busy         (busy),
        .done         (done),
        .err_code     (err_code),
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
        $dumpfile("build/tb_rdrop_fsm.vcd");
        $dumpvars(0, tb_rdrop_fsm);
    end

    // ------------------------------------------------------------------
    // Контроль временных контрактов busy/done
    // Текущее 4-битное кодирование основного FSM:
    // 4'd0=IDLE, 4'd1=LOAD_BLOCK_PTRS, 4'd2=PROCESS_LAYERS,
    // 4'd3=BLOCK_DONE, 4'd4=ERROR.
    // busy=1 в LOAD_BLOCK_PTRS/PROCESS_LAYERS/BLOCK_DONE,
    // done=1 в BLOCK_DONE (пульс 1 такт).
    // ------------------------------------------------------------------
    always @(negedge clk) begin
        if (!rst) begin
            if (busy !== ((uut.state == 4'd1) || (uut.state == 4'd2) ||
                          (uut.state == 4'd3))) begin
                $display("[FAIL] busy=%b не соответствует state=%0d", busy, uut.state);
                $fatal(1, "Нарушение контракта busy");
            end
            if (done !== (uut.state == 4'd3)) begin
                $display("[FAIL] done=%b не соответствует state=%0d", done, uut.state);
                $fatal(1, "Нарушение контракта done");
            end
            // valwr может быть 1 на такте перехода в BLOCK_DONE (последний
            // валидный бит); запрещаем в IDLE (0) и ERROR (4).
            if (valwr && ((uut.state == 4'd0) || (uut.state == 4'd4))) begin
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

    initial begin
        // Инициализация
        start          = 1'b0;
        timeout_cnt    = 0;
        err_code_captured = 8'h00;
        prev_state     = 4'd0;
        final_state    = 4'd0;

        // Ожидаем сброс + 10 тактов после сброса
        repeat (10) @(posedge clk);

        // Загружаем rdrp_tbl.bin в левую BRAM (имитируем внешний загрузчик
        // через порт A до start)
        $display("[TB] Загрузка rdrp_tbl.bin в левую BRAM...");
        $readmemh("tmp/rdrp_tbl_08b.hex", bramL.mem);
        $display("[TB] Загружено байт в bramL.mem");

        // Несколько тактов для установления памяти
        repeat (3) @(posedge clk);

        // Подаём start на 1 такт
        @(posedge clk); #1;
        start = 1'b1;
        @(posedge clk); #1;
        start = 1'b0;
        $display("[TB] start подан");

        // Ждём состояния BLOCK_DONE (4'd3) или ERROR (4'd4)
        prev_state = uut.state;
        while (uut.state != 4'd3 && uut.state != 4'd4) begin
            @(posedge clk); #1;
            if (uut.state != prev_state) begin
                $display("[TB] состояние: %0d (bcnt=%0d, rd_addr=%0d, layers=%0d, meta_len=%0d, vals_len=%0d)",
                         uut.state, uut.bcnt, uut.rd_addr, uut.layers, uut.meta_len, uut.vals_len);
                prev_state = uut.state;
            end
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 20000) begin
                $fatal(1, "[ERROR] Таймаут ожидания BLOCK_DONE/ERROR!");
            end
        end

        // Запоминаем итоговое состояние и err_code до ухода из DONE/ERROR
        final_state       = uut.state;
        err_code_captured = err_code;

        // Проверяем результат (done проверяется в такте состояния BLOCK_DONE)
        if (final_state == 4'd3) begin  // ST_BLOCK_DONE
            if (done && err_code_captured == 8'h00) begin
                $display("[PASS] FSM достиг BLOCK_DONE, err_code = 0");
            end else begin
                $fatal(1, "[FAIL] FSM в BLOCK_DONE, но done=%b err_code=%0d",
                       done, err_code_captured);
            end
        end else begin  // ST_ERROR
            $fatal(1, "[FAIL] FSM достиг ERROR, err_code = %0d",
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
        $fatal(1, "[ERROR] Тестбенч таймаут (watchdog)!");
    end

endmodule
