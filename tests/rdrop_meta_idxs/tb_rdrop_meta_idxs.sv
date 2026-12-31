`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_meta_idxs — тестбенч для rdrop_meta_idxs (последовательный интерфейс).
//
// Проверяет:
//   * meta_size == popcount(premeta) после premeta_wr
//   * индексы выдаются последовательно по одному за такт при meta_wr=1
//   * индексы в порядке MSB-first (байт значения индекса 0..31)
//   * количество выдач == meta_size
//   * после последнего индекса meta_wr = 0
//
// Тестовые случаи:
//   * 0x00000000 -> size 0 (никаких выдач)
//   * 0x80000000 -> size 1, idx [0]
//   * 0xf0000000 -> size 4, idx [0,1,2,3]
//   * 0x20000000 -> size 1, idx [2]
//   * 0x00000001 -> size 1, idx [31]
//   * 0x80402010 -> size 4, idx [0,9,18,27] (MSB-first)
//   * 0xFFFFFFFF -> size 0 (переполнение 5 бит), никаких выдач
//
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_meta_idxs;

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
        $dumpfile("build/tb_rdrop_meta_idxs.vcd");
        $dumpvars(0, tb_rdrop_meta_idxs);
    end

    // ------------------------------------------------------------------
    // Задача: проверить один тестовый случай (последовательная выдача)
    // ------------------------------------------------------------------
    task run_case;
        input [31:0] pm;
        input [4:0]  exp_size;
        input [7:0]  exp_idx0;
        input [7:0]  exp_idx1;
        input [7:0]  exp_idx2;
        input [7:0]  exp_idx3;
        input [7:0]  exp_nidx;  // реальное число валидных индексов
        integer      k;
        begin
            // Подаём premeta_wr на 1 такт
            @(posedge clk); #1;
            premeta    = pm;
            premeta_wr = 1'b1;
            @(posedge clk); #1;
            premeta_wr = 1'b0;

            // meta_size должно быть актуальным на следующем такте
            if (meta_size !== exp_size) begin
                $display("[FAIL] premeta=%h: meta_size=%0d (ожидалось %0d)",
                         pm, meta_size, exp_size);
                $fatal(1, "meta_size не совпал");
            end

            // Ожидаем первый такт с meta_wr=1
            @(posedge clk); #1;

            // Выдаём exp_nidx индексов подряд
            for (k = 0; k < exp_nidx; k = k + 1) begin
                if (meta_wr !== 1'b1) begin
                    $display("[FAIL] premeta=%h: шаг %0d: meta_wr=%b (ожидалось 1)",
                             pm, k, meta_wr);
                    $fatal(1, "meta_wr не установлен на шаге");
                end
                case (k)
                    0: begin
                        if (meta_idx !== exp_idx0) begin
                            $display("[FAIL] premeta=%h: шаг %0d: meta_idx=%0d (ожидалось %0d)",
                                     pm, k, meta_idx, exp_idx0);
                            $fatal(1, "meta_idx[0] не совпал");
                        end
                    end
                    1: begin
                        if (meta_idx !== exp_idx1) begin
                            $display("[FAIL] premeta=%h: шаг %0d: meta_idx=%0d (ожидалось %0d)",
                                     pm, k, meta_idx, exp_idx1);
                            $fatal(1, "meta_idx[1] не совпал");
                        end
                    end
                    2: begin
                        if (meta_idx !== exp_idx2) begin
                            $display("[FAIL] premeta=%h: шаг %0d: meta_idx=%0d (ожидалось %0d)",
                                     pm, k, meta_idx, exp_idx2);
                            $fatal(1, "meta_idx[2] не совпал");
                        end
                    end
                    3: begin
                        if (meta_idx !== exp_idx3) begin
                            $display("[FAIL] premeta=%h: шаг %0d: meta_idx=%0d (ожидалось %0d)",
                                     pm, k, meta_idx, exp_idx3);
                            $fatal(1, "meta_idx[3] не совпал");
                        end
                    end
                endcase
                $display("[PASS] premeta=%h: шаг %0d/%0d: meta_idx=%0d",
                         pm, k+1, exp_nidx, meta_idx);
                @(posedge clk); #1;
            end

            // После всех выдач meta_wr должно быть 0
            if (meta_wr !== 1'b0) begin
                $display("[FAIL] premeta=%h: после всех выдач meta_wr=%b (ожидалось 0)",
                         pm, meta_wr);
                $fatal(1, "meta_wr не сбросился");
            end

            $display("[PASS] premeta=%h: size=%0d, выдано %0d индексов",
                     pm, meta_size, exp_nidx);

            // Пауза между тестами
            repeat (2) @(posedge clk);
        end
    endtask

    // ------------------------------------------------------------------
    // Тестовая процедура
    // ------------------------------------------------------------------
    initial begin
        repeat (10) @(posedge clk);

        $display("[TB] Начало тестов rdrop_meta_idxs");

        // 1. premeta = 0 -> size 0
        run_case(32'h00000000, 5'd0,  8'd0, 8'd0, 8'd0, 8'd0, 8'd0);

        // 2. premeta = 0x80000000 -> size 1, idx [0]
        run_case(32'h80000000, 5'd1,  8'd0, 8'd0, 8'd0, 8'd0, 8'd1);

        // 3. premeta = 0xf0000000 -> size 4, idx [0,1,2,3]
        run_case(32'hf0000000, 5'd4,  8'd0, 8'd1, 8'd2, 8'd3, 8'd4);

        // 4. premeta = 0x20000000 -> size 1, idx [2]
        run_case(32'h20000000, 5'd1,  8'd2, 8'd0, 8'd0, 8'd0, 8'd1);

        // 5. premeta = 0x00000001 -> size 1, idx [31]
        run_case(32'h00000001, 5'd1,  8'd31, 8'd0, 8'd0, 8'd0, 8'd1);

        // 6. premeta = 0x80402010 -> size 4, idx [0,9,18,27]
        run_case(32'h80402010, 5'd4,  8'd0, 8'd9, 8'd18, 8'd27, 8'd4);

        // 7. premeta = 0xFFFFFFFF -> size 0 (переполнение 5 бит)
        run_case(32'hffffffff, 5'd0,  8'd0, 8'd0, 8'd0, 8'd0, 8'd0);

        $display("[TB] Все тесты rdrop_meta_idxs пройдены");

        repeat (10) @(posedge clk);
        $finish;
    end

    initial begin
        #5000000;
        $display("[ERROR] Тестбенч таймаут (watchdog)!");
        $finish;
    end

endmodule
