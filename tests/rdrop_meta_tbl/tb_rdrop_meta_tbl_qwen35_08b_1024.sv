`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_meta_tbl_qwen35_08b_1024 — тестбенч rdrop_meta_tbl на реальных
// данных примера qwen3.5-0.8b-vec-1024.
//
// Источник данных: examples/qwen3.5-0.8b-vec-1024/rdrop/rdrp_out.bin.rdrop_log.txt
// (строки LAY #0..#3 с premeta и meta).
//
// Для каждого слоя:
//   1. сброс таблицы
//   2. запись всех пар (meta_idx, data_val) слоя
//   3. проверка readback записанных позиций и контрольных нулевых позиций
//
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_meta_tbl_qwen35_08b_1024;

    reg         clk   = 1'b0;
    reg         rst   = 1'b1;
    reg         meta_wr  = 1'b0;
    reg  [7:0]  meta_idx = 8'd0;
    reg         data_wr  = 1'b0;
    reg  [7:0]  data_val = 8'd0;
    reg  [4:0]  rd_idx   = 5'd0;

    wire [7:0]  rd_data;

    rdrop_meta_tbl uut (
        .clk      (clk),
        .rst      (rst),
        .meta_wr  (meta_wr),
        .meta_idx (meta_idx),
        .data_wr  (data_wr),
        .data_val (data_val),
        .rd_idx   (rd_idx),
        .rd_data  (rd_data)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        rst = 1'b1;
        repeat (5) @(negedge clk);
        rst = 1'b0;
    end

    initial begin
        $dumpfile("build/tb_rdrop_meta_tbl_qwen35_08b_1024.vcd");
        $dumpvars(0, tb_rdrop_meta_tbl_qwen35_08b_1024);
    end

    // ------------------------------------------------------------------
    // Задача: записать по индексу и проверить readback
    // ------------------------------------------------------------------
    task write_and_check;
        input [4:0] idx;
        input [7:0] val;
        begin
            @(posedge clk); #1;
            meta_wr  = 1'b1;
            meta_idx = {3'd0, idx};
            data_wr  = 1'b1;
            data_val = val;
            @(posedge clk); #1;
            meta_wr  = 1'b0;
            data_wr  = 1'b0;

            rd_idx = idx;
            #1;
            if (rd_data !== val) begin
                $display("[FAIL] write_and_check: idx=%0d val=%h rd_data=%h",
                         idx, val, rd_data);
                $fatal(1, "readback не совпал");
            end
        end
    endtask

    // ------------------------------------------------------------------
    // Задача: проверить одну позицию на ожидаемое значение
    // ------------------------------------------------------------------
    task check_pos;
        input [4:0] pos;
        input [7:0] exp_val;
        begin
            rd_idx = pos;
            #1;
            if (rd_data !== exp_val) begin
                $display("[FAIL] check_pos: pos=%0d exp=%h got=%h",
                         pos, exp_val, rd_data);
                $fatal(1, "проверка позиции не прошла");
            end
        end
    endtask

    // ------------------------------------------------------------------
    // Тестовая процедура
    // ------------------------------------------------------------------
    initial begin
        repeat (10) @(posedge clk);

        $display("[TB] Начало тестов rdrop_meta_tbl (qwen3.5-0.8b-vec-1024)");

        // ---------- Слой #0: premeta=F0 00 00 00, meta=FF FF FF FF ----------
        // Индексы MSB-first: [0,1,2,3]
        begin
            rst = 1'b1;
            repeat (2) @(negedge clk);
            rst = 1'b0;

            write_and_check(5'd0, 8'hFF);
            write_and_check(5'd1, 8'hFF);
            write_and_check(5'd2, 8'hFF);
            write_and_check(5'd3, 8'hFF);

            check_pos(5'd0, 8'hFF);
            check_pos(5'd1, 8'hFF);
            check_pos(5'd2, 8'hFF);
            check_pos(5'd3, 8'hFF);
            check_pos(5'd4, 8'h00);
            check_pos(5'd31, 8'h00);
            $display("[PASS] слой #0 (F0 00 00 00): мета-буфер совпадает");
        end

        // ---------- Слой #1: premeta=F0 00 00 00, meta=F8 D6 09 C2 ----------
        begin
            rst = 1'b1;
            repeat (2) @(negedge clk);
            rst = 1'b0;

            write_and_check(5'd0, 8'hF8);
            write_and_check(5'd1, 8'hD6);
            write_and_check(5'd2, 8'h09);
            write_and_check(5'd3, 8'hC2);

            check_pos(5'd0, 8'hF8);
            check_pos(5'd1, 8'hD6);
            check_pos(5'd2, 8'h09);
            check_pos(5'd3, 8'hC2);
            check_pos(5'd4, 8'h00);
            check_pos(5'd31, 8'h00);
            $display("[PASS] слой #1 (F0 00 00 00): мета-буфер совпадает");
        end

        // ---------- Слой #2: premeta=80 00 00 00, meta=0A ----------
        // Индекс MSB-first: [0]
        begin
            rst = 1'b1;
            repeat (2) @(negedge clk);
            rst = 1'b0;

            write_and_check(5'd0, 8'h0A);

            check_pos(5'd0, 8'h0A);
            check_pos(5'd1, 8'h00);
            check_pos(5'd31, 8'h00);
            $display("[PASS] слой #2 (80 00 00 00): мета-буфер совпадает");
        end

        // ---------- Слой #3: premeta=20 00 00 00, meta=00 00 10 00 ----------
        // Индекс MSB-first: [2]
        begin
            rst = 1'b1;
            repeat (2) @(negedge clk);
            rst = 1'b0;

            write_and_check(5'd2, 8'h10);

            check_pos(5'd2, 8'h10);
            check_pos(5'd0, 8'h00);
            check_pos(5'd1, 8'h00);
            check_pos(5'd31, 8'h00);
            $display("[PASS] слой #3 (20 00 00 00): мета-буфер совпадает");
        end

        $display("[TB] Все тесты rdrop_meta_tbl (qwen3.5-0.8b-vec-1024) пройдены");
        repeat (10) @(posedge clk);
        $finish;
    end

    initial begin
        #5000000;
        $display("[ERROR] Тестбенч таймаут (watchdog)!");
        $finish;
    end

endmodule
