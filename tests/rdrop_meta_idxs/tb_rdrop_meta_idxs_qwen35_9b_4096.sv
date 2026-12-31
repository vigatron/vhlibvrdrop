`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_meta_idxs_qwen35_9b_4096 — тестбенч с реальными premeta из
// examples/qwen3.5-9b-vec-4096/rdrop/rdrp_tbl.bin (8 слоев).
//
// premeta по слоям:
//   слой 0: ff ff 00 00 -> size 16, idx [0..15]
//   слой 1: ff ff 00 00 -> size 16, idx [0..15]
//   слой 2: 75 53 00 00 -> size 9, idx [1,2,3,5,7,9,11,14,15]
//   слой 3: 80 80 00 00 -> size 2, idx [0,8]
//   слой 4: 00 00 00 00 -> size 0
//   слой 5: 10 00 00 00 -> size 1, idx [3]
//   слой 6: 21 02 00 00 -> size 3, idx [2,7,14]
//   слой 7: 01 04 00 00 -> size 2, idx [7,13]
//
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_meta_idxs_qwen35_9b_4096;

    reg         clk   = 1'b0;
    reg         rst   = 1'b1;
    reg         premeta_wr = 1'b0;
    reg  [31:0] premeta    = 32'd0;

    wire [4:0]  meta_size;
    wire        meta_wr;
    wire [7:0]  meta_idx;

    rdrop_meta_idxs uut (
        .clk        (clk),
        .rst        (rst),
        .premeta_wr (premeta_wr),
        .premeta    (premeta),
        .meta_size  (meta_size),
        .meta_wr    (meta_wr),
        .meta_idx   (meta_idx)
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
        $dumpfile("build/tb_rdrop_meta_idxs_qwen35_9b_4096.vcd");
        $dumpvars(0, tb_rdrop_meta_idxs_qwen35_9b_4096);
    end

    task run_case;
        input [31:0] pm;
        input [4:0]  exp_size;
        input [7:0]  exp_idx0;
        input [7:0]  exp_idx1;
        input [7:0]  exp_idx2;
        input [7:0]  exp_idx3;
        input [7:0]  exp_nidx;
        integer      k;
        begin
            @(posedge clk); #1;
            premeta    = pm;
            premeta_wr = 1'b1;
            @(posedge clk); #1;
            premeta_wr = 1'b0;

            if (meta_size !== exp_size) begin
                $display("[FAIL] premeta=%h: meta_size=%0d (ожидалось %0d)",
                         pm, meta_size, exp_size);
                $fatal(1, "meta_size не совпал");
            end

            @(posedge clk); #1;

            for (k = 0; k < exp_nidx; k = k + 1) begin
                if (meta_wr !== 1'b1) begin
                    $display("[FAIL] premeta=%h: шаг %0d: meta_wr=%b", pm, k, meta_wr);
                    $fatal(1, "meta_wr не установлен");
                end
                case (k)
                    0: if (meta_idx !== exp_idx0) begin
                        $display("[FAIL] premeta=%h: шаг %0d: meta_idx=%0d (ожидалось %0d)",
                                 pm, k, meta_idx, exp_idx0);
                        $fatal(1, "несовпадение");
                    end
                    1: if (meta_idx !== exp_idx1) begin
                        $display("[FAIL] premeta=%h: шаг %0d: meta_idx=%0d (ожидалось %0d)",
                                 pm, k, meta_idx, exp_idx1);
                        $fatal(1, "несовпадение");
                    end
                    2: if (meta_idx !== exp_idx2) begin
                        $display("[FAIL] premeta=%h: шаг %0d: meta_idx=%0d (ожидалось %0d)",
                                 pm, k, meta_idx, exp_idx2);
                        $fatal(1, "несовпадение");
                    end
                    3: if (meta_idx !== exp_idx3) begin
                        $display("[FAIL] premeta=%h: шаг %0d: meta_idx=%0d (ожидалось %0d)",
                                 pm, k, meta_idx, exp_idx3);
                        $fatal(1, "несовпадение");
                    end
                endcase
                $display("[PASS] premeta=%h: шаг %0d/%0d: meta_idx=%0d",
                         pm, k+1, exp_nidx, meta_idx);
                @(posedge clk); #1;
            end

            if (meta_wr !== 1'b0) begin
                $display("[FAIL] premeta=%h: после всех выдач meta_wr=%b", pm, meta_wr);
                $fatal(1, "meta_wr не сбросился");
            end

            premeta_wr = 1'b0;
            repeat (2) @(posedge clk);
        end
    endtask

    initial begin
        repeat (10) @(posedge clk);
        $display("[TB] Тесты rdrop_meta_idxs с примером qwen3.5-9b-vec-4096");

        run_case(32'hffff0000, 5'd16, 8'd0, 8'd1, 8'd2, 8'd3, 8'd16); // слой 0
        run_case(32'hffff0000, 5'd16, 8'd0, 8'd1, 8'd2, 8'd3, 8'd16); // слой 1
        run_case(32'h75530000, 5'd9, 8'd1, 8'd2, 8'd3, 8'd5, 8'd9);  // слой 2
        run_case(32'h80800000, 5'd2, 8'd0, 8'd8, 8'd0, 8'd0, 8'd2);  // слой 3
        run_case(32'h00000000, 5'd0, 8'd0, 8'd0, 8'd0, 8'd0, 8'd0);  // слой 4
        run_case(32'h10000000, 5'd1, 8'd3, 8'd0, 8'd0, 8'd0, 8'd1);  // слой 5
        run_case(32'h21020000, 5'd3, 8'd2, 8'd7, 8'd14, 8'd0, 8'd3); // слой 6
        run_case(32'h01040000, 5'd2, 8'd7, 8'd13, 8'd0, 8'd0, 8'd2); // слой 7

        $display("[TB] Все тесты qwen3.5-9b-vec-4096 пройдены");
        repeat (10) @(posedge clk);
        $finish;
    end

    initial begin
        #5000000;
        $display("[ERROR] Тестбенч таймаут (watchdog)!");
        $finish;
    end

endmodule
