`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_meta_tbl — базовый тестбенч для rdrop_meta_tbl.
//
// Проверяет:
//   * запись data_val в metatbl[meta_idx] при meta_wr && data_wr
//   * readback через rd_idx / rd_data
//   * сброс очищает всю таблицу в 0
//   * запись не выполняется, если только один из стробов активен
//
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_meta_tbl;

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
        $dumpfile("build/tb_rdrop_meta_tbl.vcd");
        $dumpvars(0, tb_rdrop_meta_tbl);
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
            $display("[PASS] write_and_check: idx=%0d val=%h rd_data=%h",
                     idx, val, rd_data);
        end
    endtask

    // ------------------------------------------------------------------
    // Тестовая процедура
    // ------------------------------------------------------------------
    initial begin
        repeat (10) @(posedge clk);

        $display("[TB] Начало тестов rdrop_meta_tbl");

        // Проверка сброса: все 0
        rd_idx = 5'd0;
        #1;
        if (rd_data !== 8'h00) begin
            $display("[FAIL] после сброса rd_data=%h (ожидалось 00)", rd_data);
            $fatal(1, "сброс не очистил таблицу");
        end
        $display("[PASS] после сброса таблица очищена");

        // Запись по индексу 0
        write_and_check(5'd0, 8'hFF);

        // Запись по индексу 5
        write_and_check(5'd5, 8'hA5);

        // Запись по индексу 31
        write_and_check(5'd31, 8'h5A);

        // Проверка, что запись не выполняется при только meta_wr
        @(posedge clk); #1;
        meta_wr  = 1'b1;
        meta_idx = 8'd2;
        data_wr  = 1'b0;
        data_val = 8'hEE;
        @(posedge clk); #1;
        meta_wr  = 1'b0;

        rd_idx = 5'd2;
        #1;
        if (rd_data !== 8'd0) begin
            $display("[FAIL] запись без data_wr изменила idx=2: %h", rd_data);
            $fatal(1, "запись без data_wr");
        end
        $display("[PASS] запись не выполнена без data_wr");

        // Проверка, что запись не выполняется при только data_wr
        @(posedge clk); #1;
        meta_wr  = 1'b0;
        meta_idx = 8'd3;
        data_wr  = 1'b1;
        data_val = 8'hEE;
        @(posedge clk); #1;
        data_wr  = 1'b0;

        rd_idx = 5'd3;
        #1;
        if (rd_data !== 8'd0) begin
            $display("[FAIL] запись без meta_wr изменила idx=3: %h", rd_data);
            $fatal(1, "запись без meta_wr");
        end
        $display("[PASS] запись не выполнена без meta_wr");

        $display("[TB] Все тесты rdrop_meta_tbl пройдены");
        repeat (10) @(posedge clk);
        $finish;
    end

    initial begin
        #5000000;
        $display("[ERROR] Тестбенч таймаут (watchdog)!");
        $finish;
    end

endmodule
