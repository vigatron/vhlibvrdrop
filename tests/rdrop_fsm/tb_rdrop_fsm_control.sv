`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_fsm_control — ошибки layers и повторный запуск rdrop_fsm.
//
// Сценарии:
//   1) layers=0  -> ERROR, err_code=1;
//   2) layers=17 -> ERROR, err_code=2;
//   3) минимальная валидная таблица (1 слой, 7 байт) -> DONE;
//   4) повторный start после DONE -> снова DONE, rd_addr и layers корректны.
//
// Также контролируется контракт busy/done на каждом такте.
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_fsm_control;

    localparam [2:0] ST_IDLE  = 3'd0;
    localparam [2:0] ST_DONE  = 3'd5;
    localparam [2:0] ST_ERROR = 3'd6;

    reg         clk   = 1'b0;
    reg         rst   = 1'b1;
    reg         start = 1'b0;

    wire        busy;
    wire        done;
    wire [7:0]  err_code;

    wire        bramL_we_a;
    wire [9:0]  bramL_addr_a;
    wire [7:0]  bramL_wdata_a;
    wire        bramL_re_b;
    wire [9:0]  bramL_addr_b;
    wire [7:0]  bramL_rdata_b;

    wire        bramR_we_a;
    wire [9:0]  bramR_addr_a;
    wire [7:0]  bramR_wdata_a;
    wire        bramR_re_b;
    wire [9:0]  bramR_addr_b;
    wire [7:0]  bramR_rdata_b = 8'h00;

    DPORT_RAM_1024x8 bramL (
        .clk       (clk),
        .we_a      (bramL_we_a),
        .addr_a    (bramL_addr_a),
        .wdata_a   (bramL_wdata_a),
        .re_b      (bramL_re_b),
        .addr_b    (bramL_addr_b),
        .rdata_b   (bramL_rdata_b)
    );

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

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        $dumpfile("build/tb_rdrop_fsm_control.vcd");
        $dumpvars(0, tb_rdrop_fsm_control);
    end

    // Контроль временных контрактов busy/done
    always @(negedge clk) begin
        if (!rst) begin
            if (busy !== ((uut.state == 3'd1) || (uut.state == 3'd2) ||
                          (uut.state == 3'd3) || (uut.state == 3'd4))) begin
                $display("[FAIL] busy=%b не соответствует state=%0d", busy, uut.state);
                $fatal(1, "Нарушение контракта busy");
            end
            if (done !== (uut.state == ST_DONE)) begin
                $display("[FAIL] done=%b не соответствует state=%0d", done, uut.state);
                $fatal(1, "Нарушение контракта done");
            end
        end
    end

    task wait_state(input [2:0] target);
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
            @(posedge clk); #1;
            start = 1'b1;
            @(posedge clk); #1;
            start = 1'b0;
        end
    endtask

    integer i;
    reg [7:0] err_captured;
    reg [7:0] layers_captured;
    reg [10:0] rd_addr_captured;

    initial begin
        start = 1'b0;

        rst = 1'b1;
        repeat (5) @(negedge clk);
        rst = 1'b0;
        repeat (5) @(posedge clk);

        for (i = 0; i < 1024; i = i + 1)
            bramL.mem[i] = 8'h00;

        // --------------------------------------------------------------
        // 1) layers = 0 -> ERROR 1
        // --------------------------------------------------------------
        bramL.mem[0] = 8'd0;
        pulse_start();
        wait_state(ST_ERROR);
        err_captured = err_code;
        if (err_captured != 8'd1)
            $fatal(1, "[FAIL] layers=0: err_code=%0d, ожидалось 1", err_captured);
        if (busy !== 1'b0 || done !== 1'b0)
            $fatal(1, "[FAIL] layers=0: busy=%b done=%b", busy, done);
        wait_state(ST_IDLE);
        if (err_code != 8'd0)
            $fatal(1, "[FAIL] err_code не сброшен в IDLE: %0d", err_code);
        $display("[PASS] layers=0 -> ERROR, err_code=1");

        // --------------------------------------------------------------
        // 2) layers = 17 -> ERROR 2
        // --------------------------------------------------------------
        bramL.mem[0] = 8'd17;
        pulse_start();
        wait_state(ST_ERROR);
        err_captured = err_code;
        if (err_captured != 8'd2)
            $fatal(1, "[FAIL] layers=17: err_code=%0d, ожидалось 2", err_captured);
        if (busy !== 1'b0 || done !== 1'b0)
            $fatal(1, "[FAIL] layers=17: busy=%b done=%b", busy, done);
        wait_state(ST_IDLE);
        if (err_code != 8'd0)
            $fatal(1, "[FAIL] err_code не сброшен в IDLE: %0d", err_code);
        $display("[PASS] layers=17 -> ERROR, err_code=2");

        // --------------------------------------------------------------
        // 3) Минимальная валидная таблица: 1 слой, 7 байт
        //    layers=1, premeta=80 00 00 00, meta=01, reso=AA
        // --------------------------------------------------------------
        bramL.mem[0] = 8'd1;
        bramL.mem[1] = 8'h80;
        bramL.mem[2] = 8'h00;
        bramL.mem[3] = 8'h00;
        bramL.mem[4] = 8'h00;
        bramL.mem[5] = 8'h01;
        bramL.mem[6] = 8'hAA;

        pulse_start();
        wait_state(ST_DONE);
        err_captured      = err_code;
        layers_captured   = uut.layers;
        rd_addr_captured  = uut.rd_addr;
        if (err_captured != 8'd0)
            $fatal(1, "[FAIL] valid: err_code=%0d", err_captured);
        if (layers_captured != 8'd1)
            $fatal(1, "[FAIL] valid: layers=%0d, ожидалось 1", layers_captured);
        if (rd_addr_captured != 11'd7)
            $fatal(1, "[FAIL] valid: rd_addr=%0d, ожидалось 7", rd_addr_captured);
        if (!done || busy !== 1'b0)
            $fatal(1, "[FAIL] valid: done=%b busy=%b", done, busy);
        wait_state(ST_IDLE);
        if (err_code != 8'd0)
            $fatal(1, "[FAIL] err_code не сброшен в IDLE: %0d", err_code);
        $display("[PASS] valid table: DONE, layers=1, rd_addr=7");

        // --------------------------------------------------------------
        // 4) Повторный start после DONE без перезагрузки памяти
        // --------------------------------------------------------------
        pulse_start();
        wait_state(ST_DONE);
        err_captured      = err_code;
        layers_captured   = uut.layers;
        rd_addr_captured  = uut.rd_addr;
        if (err_captured != 8'd0)
            $fatal(1, "[FAIL] repeat: err_code=%0d", err_captured);
        if (layers_captured != 8'd1)
            $fatal(1, "[FAIL] repeat: layers=%0d, ожидалось 1", layers_captured);
        if (rd_addr_captured != 11'd7)
            $fatal(1, "[FAIL] repeat: rd_addr=%0d, ожидалось 7", rd_addr_captured);
        if (!done || busy !== 1'b0)
            $fatal(1, "[FAIL] repeat: done=%b busy=%b", done, busy);
        wait_state(ST_IDLE);
        $display("[PASS] retrigger after DONE: DONE, layers=1, rd_addr=7");

        $finish;
    end

endmodule
