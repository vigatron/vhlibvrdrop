`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_fsm_overflow — проверка выхода за пределы BRAM 1024 байта.
//
// Таблица: layers = 4, каждый слой максимальный (292 байта):
//   premeta = 0xFFFFFFFF, meta = 32 × 0xFF, reso = 256 байт.
// Полный размер = 1 + 4×292 = 1169 байт > 1024.
// В BRAM помещаются байты 0..1023; после чтения адреса 1023 FSM должен
// не выдавать чтение по адресу 1024, а перейти в ERROR с err_code=3.
//
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_fsm_overflow;

    localparam [2:0] ST_DONE  = 3'd5;
    localparam [2:0] ST_ERROR = 3'd6;
    localparam [7:0] ERR_TABLE_OVERFLOW = 8'd3;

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
        $dumpfile("build/tb_rdrop_fsm_overflow.vcd");
        $dumpvars(0, tb_rdrop_fsm_overflow);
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

    initial begin
        start = 1'b0;
        timeout_cnt = 0;
        err_code_captured = 8'h00;
        rd_addr_captured = 11'd0;

        rst = 1'b1;
        repeat (5) @(negedge clk);
        rst = 1'b0;

        repeat (10) @(posedge clk);

        // Заполняем BRAM: layers=4, далее все байты FF — 4 максимальных слоя
        bramL.mem[0] = 8'd4;
        for (i = 1; i < 1024; i = i + 1)
            bramL.mem[i] = 8'hFF;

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

        if (uut.state != ST_ERROR)
            $fatal(1, "[FAIL] ожидалось ERROR, получено state=%0d", uut.state);
        if (err_code_captured != ERR_TABLE_OVERFLOW)
            $fatal(1, "[FAIL] err_code=%0d, ожидалось %0d",
                   err_code_captured, ERR_TABLE_OVERFLOW);
        if (rd_addr_captured != 11'd1024)
            $fatal(1, "[FAIL] rd_addr=%0d, ожидалось 1024", rd_addr_captured);
        if (busy !== 1'b0 || done !== 1'b0)
            $fatal(1, "[FAIL] busy=%b done=%b в ERROR (ожидалось 0/0)", busy, done);

        $display("[PASS] overflow: state=ERROR, err_code=%0d, rd_addr=%0d",
                 err_code_captured, rd_addr_captured);
        $finish;
    end

endmodule
