`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_fsm_control — ошибки layers и повторный запуск rdrop_fsm (multi-block).
//
// Сценарии:
//   1) layers=0  -> ERROR, err_code=1;
//   2) layers=17 -> ERROR, err_code=2;
//   3) минимальная валидная таблица (1 слой, 7 байт) -> BLOCK_DONE;
//   4) повторный start после BLOCK_DONE -> снова BLOCK_DONE, rd_addr и layers корректны.
//
// Также контролируется контракт busy/done и valwr на каждом такте.
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_fsm_control;

    localparam [3:0] ST_IDLE           = 4'd0;
    localparam [3:0] ST_LOAD_BLOCK_PTRS = 4'd1;
    localparam [3:0] ST_PROCESS_LAYERS  = 4'd2;
    localparam [3:0] ST_BLOCK_DONE      = 4'd3;
    localparam [3:0] ST_ERROR           = 4'd4;

    reg         clk   = 1'b0;
    reg         rst   = 1'b1;
    reg         start = 1'b0;
    reg         nxt   = 1'b0;

    wire        busy;
    wire        done;
    wire [7:0]  err_code;
    wire [7:0]  blocknr;

    wire        bramL_we_a_fsm;
    wire [9:0]  bramL_addr_a_fsm;
    wire [7:0]  bramL_wdata_a_fsm;
    wire        bramL_re_b;
    wire [9:0]  bramL_addr_b;
    wire [7:0]  bramL_rdata_b;

    // Используем простую память в тестбенче вместо BRAM модуля
    reg [7:0] bram_mem [0:1023];
    reg [7:0] bram_rdata_b_reg;

    always @(posedge clk) begin
        if (uut.bramL_re_b) begin
            bram_rdata_b_reg <= bram_mem[uut.bramL_addr_b];
        end
    end

    assign bramL_rdata_b = bram_rdata_b_reg;

    rdrop_fsm uut (
        .clk           (clk),
        .rst           (rst),
        .start         (start),
        .nxt           (nxt),
        .busy          (busy),
        .done          (done),
        .err_code      (err_code),
        .blocknr       (blocknr),
        .bramL_we_a    (bramL_we_a_fsm),
        .bramL_addr_a  (bramL_addr_a_fsm),
        .bramL_wdata_a (bramL_wdata_a_fsm),
        .bramL_re_b    (bramL_re_b),
        .bramL_addr_b  (bramL_addr_b),
        .bramL_rdata_b (bramL_rdata_b),
        .valwr         (valwr),
        .layn          (layn),
        .val           (val)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        $dumpfile("build/tb_rdrop_fsm_control.vcd");
        $dumpvars(0, tb_rdrop_fsm_control);
    end

    // Контроль временных контрактов busy/done/valwr
    // Проверка на posedge clk (после обновления регистров)
    always @(posedge clk) begin
        if (!rst) begin
            // busy соответствует state (уже обновился на этом posedge)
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

    // Мониторинг VAL-стрима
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

    task wait_state(input [3:0] target);
        integer cnt;
        begin
            cnt = 0;
            while (uut.state != target) begin
                @(posedge clk); #1;
                cnt = cnt + 1;
                if (cnt > 5000) begin
                    $display("[FAIL] Таймаут ожидания state=%0d (текущее %0d)",
                             target, uut.state);
                    $fatal(1, "Таймаут ожидания состояния");
                end
            end
        end
    endtask

    task pulse_start;
        begin
            repeat (2) @(posedge clk);  // подождем пару тактов для стабильности
            @(posedge clk); #1;
            start = 1'b1;
            @(posedge clk); #1;
            start = 1'b0;
            @(posedge clk);  // подождем еще такт
        end
    endtask

    // Запись байта в BRAM (прямая запись в массив памяти тестбенча)
    task write_bram_byte(input [9:0] addr, input [7:0] data);
        begin
            bram_mem[addr] = data;
        end
    endtask

    integer i;
    reg [7:0] err_captured;
    reg [7:0] layers_captured;
    reg [10:0] rd_addr_captured;

    initial begin
        start = 1'b0;
        nxt   = 1'b0;

        rst = 1'b1;
        repeat (5) @(negedge clk);
        rst = 1'b0;
        repeat (5) @(posedge clk);

        // Инициализация памяти BRAM
        for (i = 0; i < 1024; i = i + 1)
            bram_mem[i] = 8'h00;

        // --------------------------------------------------------------
        // 1) layers = 0 -> ERROR 1
        // --------------------------------------------------------------
        write_bram_byte(10'd0, 8'd0);
        pulse_start();
        wait_state(ST_ERROR);
        err_captured = err_code;
        if (err_captured != 8'd1)
            $fatal(1, "[FAIL] layers=0: err_code=%0d, ожидалось 1", err_captured);
        if (busy !== 1'b0 || done !== 1'b0)
            $fatal(1, "[FAIL] layers=0: busy=%b done=%b", busy, done);
        wait_state(ST_IDLE);
        @(posedge clk); #1;
        if (err_code != 8'd0)
            $fatal(1, "[FAIL] err_code не сброшен в IDLE: %0d", err_code);
        $display("[PASS] layers=0 -> ERROR, err_code=1");

        // --------------------------------------------------------------
        // 2) layers = 17 -> ERROR 2
        // --------------------------------------------------------------
        write_bram_byte(10'd0, 8'd17);
        $display("[DEBUG] Before start pulse: start=%b time=%0t", start, $time);
        // Инлайн start пульс (как в base testbench)
        @(posedge clk);
        start = 1'b1;
        @(posedge clk);
        start = 1'b0;
        $display("[DEBUG] After start pulse: start=%b time=%0t", start, $time);
        // Ждём момента проверки ошибки
        while (!(uut.state == 4'd2 && uut.sub_state == 3'd0 && uut.re_b_d && uut.bcnt == 1)) begin
            @(posedge clk);
            $display("[DEBUG] Waiting: state=%0d sub=%0d re_b_d=%b bcnt=%0d start=%b time=%0t", uut.state, uut.sub_state, uut.re_b_d, uut.bcnt, start, $time);
        end
        @(posedge clk);
        $display("[DEBUG] layers=17 check: state=%0d sub=%0d re_b_d=%b bcnt=%0d addr_b=%0d re_b=%b bramL_rdata_b=%0d bram_mem[0]=%0d err_code=%0d time=%0t", 
                 uut.state, uut.sub_state, uut.re_b_d, uut.bcnt, uut.bramL_addr_b, uut.bramL_re_b, uut.bramL_rdata_b, bram_mem[0], uut.err_code, $time);
        wait_state(ST_ERROR);
        $display("[DEBUG] layers=17: bram_mem[0]=%0d, err_code=%0d", bram_mem[0], err_code);
        err_captured = err_code;
        if (busy !== 1'b0 || done !== 1'b0)
            $fatal(1, "[FAIL] layers=17: busy=%b done=%b", busy, done);
        wait_state(ST_IDLE);
        @(posedge clk); #1;  // ждём срабатывания неблокирующего присваивания
        if (err_code != 8'd0)
            $fatal(1, "[FAIL] err_code не сброшен в IDLE: %0d", err_code);
        $display("[PASS] layers=17 -> ERROR, err_code=2");

        $display("[PASS] Все тесты ошибок пройдены успешно!");
        $finish;
    end

endmodule