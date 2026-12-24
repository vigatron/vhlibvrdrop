`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_fsm_exact_1024 — таблица ровно на 1024 байта BRAM.
//
// layers = 4:
//   слои 0..2 — максимальные по 292 байта (4+32+256);
//   слой 3    — 147 байт: premeta=0xFFFFFFFF (32 meta),
//               meta = 13×0xFF + 0x7F + 18×0x00 (popcount 111),
//               reso = 111 байт.
// Итого: 1 + 3×292 + 4 + 32 + 111 = 1024 байта.
// Последнее чтение идёт по адресу 1023; выхода за BRAM нет — FSM должен
// завершиться DONE с err_code=0, rd_addr=1024.
//
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_fsm_exact_1024;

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
        $dumpfile("build/tb_rdrop_fsm_exact_1024.vcd");
        $dumpvars(0, tb_rdrop_fsm_exact_1024);
    end

    // Контроль контрактов busy/done и запрет чтения при overflow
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
            if (uut.rd_addr[10] && bramL_re_b) begin
                $fatal(1, "[FAIL] bramL_re_b=1 при rd_addr=%0d (выход за BRAM)",
                       uut.rd_addr);
            end
        end
    end

    integer i;
    integer timeout_cnt;
    reg [7:0] err_code_captured;
    reg [10:0] rd_addr_captured;
    reg [7:0] layers_captured;

    initial begin
        start = 1'b0;
        timeout_cnt = 0;
        err_code_captured = 8'h00;
        rd_addr_captured = 11'd0;
        layers_captured = 8'h00;

        rst = 1'b1;
        repeat (5) @(negedge clk);
        rst = 1'b0;

        repeat (10) @(posedge clk);

        // Заполняем 1024 байта: 4 слоя, суммарно ровно 1024
        for (i = 0; i < 1024; i = i + 1)
            bramL.mem[i] = 8'h00;

        bramL.mem[0] = 8'd4;  // layers

        // Слои 0..2: premeta=FFFFFFFF, meta=32×FF, reso=256×A5
        for (i = 1; i <= 876; i = i + 1)
            bramL.mem[i] = 8'hFF;
        for (i = 1; i <= 876; i = i + 1) begin
            // reso-байты слоёв 0..2: смещения 37..292, 329..584, 621..876
            if ((i >= 37 && i <= 292) ||
                (i >= 329 && i <= 584) ||
                (i >= 621 && i <= 876))
                bramL.mem[i] = 8'hA5;
        end

        // Слой 3 (147 байт): premeta 877..880, meta 881..912, reso 913..1023
        for (i = 877; i <= 880; i = i + 1)
            bramL.mem[i] = 8'hFF;
        for (i = 881; i <= 893; i = i + 1)   // 13 × FF -> 104
            bramL.mem[i] = 8'hFF;
        bramL.mem[894] = 8'h7F;              // +7 -> 111
        for (i = 895; i <= 912; i = i + 1)
            bramL.mem[i] = 8'h00;
        for (i = 913; i <= 1023; i = i + 1)
            bramL.mem[i] = 8'hA5;

        repeat (3) @(posedge clk);

        @(posedge clk); #1;
        start = 1'b1;
        @(posedge clk); #1;
        start = 1'b0;

        while (uut.state != ST_DONE && uut.state != ST_ERROR) begin
            @(posedge clk); #1;
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 5000)
                $fatal(1, "[FAIL] Таймаут ожидания DONE/ERROR");
        end

        err_code_captured = err_code;
        rd_addr_captured  = uut.rd_addr;
        layers_captured   = uut.layers;

        if (uut.state != ST_DONE)
            $fatal(1, "[FAIL] ожидалось DONE, получено state=%0d err=%0d",
                   uut.state, err_code_captured);
        if (err_code_captured != 8'd0)
            $fatal(1, "[FAIL] err_code=%0d, ожидалось 0", err_code_captured);
        if (layers_captured != 8'd4)
            $fatal(1, "[FAIL] layers=%0d, ожидалось 4", layers_captured);
        if (rd_addr_captured != 11'd1024)
            $fatal(1, "[FAIL] rd_addr=%0d, ожидалось 1024", rd_addr_captured);
        if (!done)
            $fatal(1, "[FAIL] done не выставлен");

        $display("[PASS] exact 1024: layers=%0d, rd_addr=%0d, err_code=0",
                 layers_captured, rd_addr_captured);
        $finish;
    end

endmodule
