`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_fsm_max_layer — проверка максимального слоя формата rdrp_tbl.bin (multi-block).
//
// Данные:
//   байт 0      : layers = 1
//   байты 1..4  : premeta = 0xFFFFFFFF (32 установленных бита)
//   байты 5..36 : meta = 32 × 0xFF (popcount = 256)
//   байты 37..292: reso = 256 байт
// Общий размер файла = 1 + 4 + 32 + 256 = 293 байта.
//
// Проверяет:
//   * meta_len == 32;
//   * vals_len == 256 и bcnt доходит до 256;
//   * rd_addr в BLOCK_DONE == 293;
//   * err_code == 0, done выставлен.
//
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_fsm_max_layer;

    localparam [3:0] ST_IDLE           = 4'd0;
    localparam [3:0] ST_LOAD_BLOCK_PTRS = 4'd1;
    localparam [3:0] ST_PROCESS_LAYERS  = 4'd2;
    localparam [3:0] ST_BLOCK_DONE      = 4'd3;
    localparam [3:0] ST_ERROR           = 4'd4;

    localparam integer EXPECTED_TOTAL_BYTES = 293;

    reg         clk   = 1'b0;
    reg         rst   = 1'b1;
    reg         start = 1'b0;
    reg         nxt   = 1'b0;

    wire        busy;
    wire        done;
    wire [7:0]  err_code;
    wire [7:0]  blocknr;

    wire        bramL_we_a;
    wire [9:0]  bramL_addr_a;
    wire [7:0]  bramL_wdata_a;
    wire        bramL_re_b;
    wire [9:0]  bramL_addr_b;
    wire [7:0]  bramL_rdata_b;

    wire        valwr;
    wire [2:0]  layn;
    wire [7:0]  val;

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

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        $dumpfile("build/tb_rdrop_fsm_max_layer.vcd");
        $dumpvars(0, tb_rdrop_fsm_max_layer);
    end

    // ------------------------------------------------------------------
    // Контроль временных контрактов busy/done/valwr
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
    // Мониторинг VAL-стрима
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

    integer i;
    integer timeout_cnt;
    reg [8:0] max_bcnt_vals;
    reg [7:0] err_code_captured;
    reg [9:0] total_bytes_captured;
    reg [7:0] layers_captured;

    initial begin
        start           = 1'b0;
        nxt             = 1'b0;
        timeout_cnt     = 0;
        max_bcnt_vals   = 9'd0;
        err_code_captured = 8'h00;
        total_bytes_captured = 10'd0;
        layers_captured = 8'h00;

        // Сброс: 5 тактов
        rst = 1'b1;
        repeat (5) @(negedge clk);
        rst = 1'b0;

        repeat (10) @(posedge clk);

        // Формируем максимальный слой напрямую в левой BRAM
        for (i = 0; i < 1024; i = i + 1)
            bramL.mem[i] = 8'h00;

        bramL.mem[0] = 8'd1;              // layers = 1
        for (i = 1; i <= 4; i = i + 1)
            bramL.mem[i] = 8'hFF;         // premeta = 32 бита единиц
        for (i = 5; i <= 36; i = i + 1)
            bramL.mem[i] = 8'hFF;         // meta = 32 × 0xFF -> popcount 256
        for (i = 37; i <= 292; i = i + 1)
            bramL.mem[i] = 8'hA5;         // reso = 256 байт

        repeat (3) @(posedge clk);

        // Импульс start на 1 такт
        @(posedge clk);
        start = 1'b1;
        @(posedge clk);
        start = 1'b0;

        // Ожидаем BLOCK_DONE или ERROR, контролируя внутренние длины/счётчик
        while (uut.state != ST_BLOCK_DONE && uut.state != ST_ERROR) begin
            @(posedge clk); #1;

            if (uut.state == ST_PROCESS_LAYERS && uut.sub_state == 3'd4 && uut.meta_len !== 8'd32)  // SUB_WRITE_META
                $fatal(1, "[FAIL] meta_len=%0d, ожидалось 32", uut.meta_len);

            if (uut.state == ST_PROCESS_LAYERS && uut.sub_state == 3'd5) begin  // SUB_READ_VALS
                if (uut.vals_len !== 9'd256)
                    $fatal(1, "[FAIL] vals_len=%0d, ожидалось 256", uut.vals_len);
                if (uut.bcnt > max_bcnt_vals)
                    max_bcnt_vals = uut.bcnt;
            end

            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > 5000)
                $fatal(1, "[FAIL] Таймаут ожидания BLOCK_DONE/ERROR");
        end

        total_bytes_captured = uut.rd_addr;
        layers_captured      = uut.layers;
        err_code_captured    = err_code;

        if (uut.state == ST_ERROR || err_code_captured != 8'h00)
            $fatal(1, "[FAIL] FSM в ERROR, err_code=%0d", err_code_captured);
        if (layers_captured != 8'd1)
            $fatal(1, "[FAIL] layers=%0d, ожидалось 1", layers_captured);
        if (max_bcnt_vals != 9'd256)
            $fatal(1, "[FAIL] максимальный bcnt в VALS=%0d, ожидалось 256", max_bcnt_vals);
        if (total_bytes_captured != EXPECTED_TOTAL_BYTES)
            $fatal(1, "[FAIL] rd_addr=%0d, ожидалось %0d",
                   total_bytes_captured, EXPECTED_TOTAL_BYTES);
        if (!done)
            $fatal(1, "[FAIL] done не выставлен");

        $display("[PASS] max layer: meta_len=32, vals_len=256, bcnt=256, rd_addr=%0d",
                 total_bytes_captured);
        $finish;
    end

endmodule