`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_meta_tbl_qwen35_9b_4096 — тестбенч rdrop_meta_tbl на реальных
// данных примера qwen3.5-9b-vec-4096.
//
// Источник данных: examples/qwen3.5-9b-vec-4096/rdrop/rdrp_out.bin.rdrop_log.txt
// (строки LAY #0..#7 с premeta и meta).
//
// Для каждого слоя:
//   1. сброс таблицы
//   2. запись всех пар (meta_idx, data_val) слоя
//   3. проверка readback записанных позиций и контрольных нулевых позиций
//
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_meta_tbl_qwen35_9b_4096;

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
        $dumpfile("build/tb_rdrop_meta_tbl_qwen35_9b_4096.vcd");
        $dumpvars(0, tb_rdrop_meta_tbl_qwen35_9b_4096);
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

        $display("[TB] Начало тестов rdrop_meta_tbl (qwen3.5-9b-vec-4096)");

        // ---------- Слой #0: premeta=FF FF 00 00, meta=FF×16 ----------
        // Индексы MSB-first: [0..15]
        begin
            rst = 1'b1;
            repeat (2) @(negedge clk);
            rst = 1'b0;

            write_and_check(5'd0,  8'hFF);
            write_and_check(5'd1,  8'hFF);
            write_and_check(5'd2,  8'hFF);
            write_and_check(5'd3,  8'hFF);
            write_and_check(5'd4,  8'hFF);
            write_and_check(5'd5,  8'hFF);
            write_and_check(5'd6,  8'hFF);
            write_and_check(5'd7,  8'hFF);
            write_and_check(5'd8,  8'hFF);
            write_and_check(5'd9,  8'hFF);
            write_and_check(5'd10, 8'hFF);
            write_and_check(5'd11, 8'hFF);
            write_and_check(5'd12, 8'hFF);
            write_and_check(5'd13, 8'hFF);
            write_and_check(5'd14, 8'hFF);
            write_and_check(5'd15, 8'hFF);

            check_pos(5'd0,  8'hFF);
            check_pos(5'd1,  8'hFF);
            check_pos(5'd2,  8'hFF);
            check_pos(5'd3,  8'hFF);
            check_pos(5'd4,  8'hFF);
            check_pos(5'd5,  8'hFF);
            check_pos(5'd6,  8'hFF);
            check_pos(5'd7,  8'hFF);
            check_pos(5'd8,  8'hFF);
            check_pos(5'd9,  8'hFF);
            check_pos(5'd10, 8'hFF);
            check_pos(5'd11, 8'hFF);
            check_pos(5'd12, 8'hFF);
            check_pos(5'd13, 8'hFF);
            check_pos(5'd14, 8'hFF);
            check_pos(5'd15, 8'hFF);
            check_pos(5'd16, 8'h00);
            check_pos(5'd31, 8'h00);
            $display("[PASS] слой #0 (FF FF 00 00): мета-буфер совпадает");
        end

        // ---------- Слой #1: premeta=FF FF 00 00, meta=12 DE E8 45 83 5D 30 F2 5C 48 69 C0 84 D8 AF C2 ----------
        begin
            rst = 1'b1;
            repeat (2) @(negedge clk);
            rst = 1'b0;

            write_and_check(5'd0,  8'h12);
            write_and_check(5'd1,  8'hDE);
            write_and_check(5'd2,  8'hE8);
            write_and_check(5'd3,  8'h45);
            write_and_check(5'd4,  8'h83);
            write_and_check(5'd5,  8'h5D);
            write_and_check(5'd6,  8'h30);
            write_and_check(5'd7,  8'hF2);
            write_and_check(5'd8,  8'h5C);
            write_and_check(5'd9,  8'h48);
            write_and_check(5'd10, 8'h69);
            write_and_check(5'd11, 8'hC0);
            write_and_check(5'd12, 8'h84);
            write_and_check(5'd13, 8'hD8);
            write_and_check(5'd14, 8'hAF);
            write_and_check(5'd15, 8'hC2);

            check_pos(5'd0,  8'h12);
            check_pos(5'd1,  8'hDE);
            check_pos(5'd2,  8'hE8);
            check_pos(5'd3,  8'h45);
            check_pos(5'd4,  8'h83);
            check_pos(5'd5,  8'h5D);
            check_pos(5'd6,  8'h30);
            check_pos(5'd7,  8'hF2);
            check_pos(5'd8,  8'h5C);
            check_pos(5'd9,  8'h48);
            check_pos(5'd10, 8'h69);
            check_pos(5'd11, 8'hC0);
            check_pos(5'd12, 8'h84);
            check_pos(5'd13, 8'hD8);
            check_pos(5'd14, 8'hAF);
            check_pos(5'd15, 8'hC2);
            check_pos(5'd16, 8'h00);
            check_pos(5'd31, 8'h00);
            $display("[PASS] слой #1 (FF FF 00 00): мета-буфер совпадает");
        end

        // ---------- Слой #2: premeta=75 53 00 00, meta=00 10 22 01 00 04 00 10 ----------
        // premeta=0x75 = 0111 0101 => биты [0,2,4,5,6]
        // premeta=0x53 = 0101 0011 => биты [8,10,11]
        // Индексы: [0,2,4,5,6,8,10,11]
        begin
            rst = 1'b1;
            repeat (2) @(negedge clk);
            rst = 1'b0;

            write_and_check(5'd0,  8'h00);
            write_and_check(5'd2,  8'h10);
            write_and_check(5'd4,  8'h22);
            write_and_check(5'd5,  8'h01);
            write_and_check(5'd6,  8'h00);
            write_and_check(5'd8,  8'h04);
            write_and_check(5'd10, 8'h00);
            write_and_check(5'd11, 8'h10);

            check_pos(5'd0,  8'h00);
            check_pos(5'd2,  8'h10);
            check_pos(5'd4,  8'h22);
            check_pos(5'd5,  8'h01);
            check_pos(5'd6,  8'h00);
            check_pos(5'd8,  8'h04);
            check_pos(5'd10, 8'h00);
            check_pos(5'd11, 8'h10);
            check_pos(5'd1,  8'h00);
            check_pos(5'd31, 8'h00);
            $display("[PASS] слой #2 (75 53 00 00): мета-буфер совпадает");
        end

        // ---------- Слой #3: premeta=80 80 00 00, meta=04 00 ----------
        // premeta=0x80 => бит [0]
        // premeta=0x80 (второй байт) => бит [8]
        // Индексы: [0,8]
        begin
            rst = 1'b1;
            repeat (2) @(negedge clk);
            rst = 1'b0;

            write_and_check(5'd0, 8'h04);
            write_and_check(5'd8, 8'h00);

            check_pos(5'd0,  8'h04);
            check_pos(5'd8,  8'h00);
            check_pos(5'd1,  8'h00);
            check_pos(5'd31, 8'h00);
            $display("[PASS] слой #3 (80 80 00 00): мета-буфер совпадает");
        end

        // ---------- Слой #4: premeta=00 00 00 00 (пусто) ----------
        begin
            rst = 1'b1;
            repeat (2) @(negedge clk);
            rst = 1'b0;

            check_pos(5'd0,  8'h00);
            check_pos(5'd15, 8'h00);
            check_pos(5'd31, 8'h00);
            $display("[PASS] слой #4 (00 00 00 00): мета-буфер совпадает");
        end

        // ---------- Слой #5: premeta=10 00 00 00, meta=00 ----------
        // premeta=0x10 = 0001 0000 => бит [3]
        begin
            rst = 1'b1;
            repeat (2) @(negedge clk);
            rst = 1'b0;

            write_and_check(5'd3, 8'h00);

            check_pos(5'd3,  8'h00);
            check_pos(5'd0,  8'h00);
            check_pos(5'd31, 8'h00);
            $display("[PASS] слой #5 (10 00 00 00): мета-буфер совпадает");
        end

        // ---------- Слой #6: premeta=21 02 00 00, meta=00 00 10 ----------
        // premeta=0x21 = 0010 0001 => биты [0,5]
        // premeta=0x02 = 0000 0010 => бит [14]
        // Индексы: [0,5,14]
        begin
            rst = 1'b1;
            repeat (2) @(negedge clk);
            rst = 1'b0;

            write_and_check(5'd0,  8'h00);
            write_and_check(5'd5,  8'h00);
            write_and_check(5'd14, 8'h10);

            check_pos(5'd0,  8'h00);
            check_pos(5'd5,  8'h00);
            check_pos(5'd14, 8'h10);
            check_pos(5'd1,  8'h00);
            check_pos(5'd31, 8'h00);
            $display("[PASS] слой #6 (21 02 00 00): мета-буфер совпадает");
        end

        // ---------- Слой #7: premeta=01 04 00 00, meta=00 00 ----------
        // premeta=0x01 = 0000 0001 => бит [7]
        // premeta=0x04 = 0000 0100 => бит [12]
        // Индексы: [7,12]
        begin
            rst = 1'b1;
            repeat (2) @(negedge clk);
            rst = 1'b0;

            write_and_check(5'd7,  8'h00);
            write_and_check(5'd12, 8'h00);

            check_pos(5'd7,  8'h00);
            check_pos(5'd12, 8'h00);
            check_pos(5'd0,  8'h00);
            check_pos(5'd31, 8'h00);
            $display("[PASS] слой #7 (01 04 00 00): мета-буфер совпадает");
        end

        $display("[TB] Все тесты rdrop_meta_tbl (qwen3.5-9b-vec-4096) пройдены");
        repeat (10) @(posedge clk);
        $finish;
    end

    initial begin
        #5000000;
        $display("[ERROR] Тестбенч таймаут (watchdog)!");
        $finish;
    end

endmodule
