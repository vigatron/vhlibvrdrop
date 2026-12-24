`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_reso_chain — базовый тестбенч для rdrop_reso_chain.
//
// Проверяет:
//   * цепочку x8 rdrop_reso в порядке слоёв 7 -> 6 -> ... -> 0
//   * latency цепочки 8 тактов
//   * обход неактивных слоёв через reso_vadd = 0 (конфигурация 4 слоёв)
//   * тождественность при всех vadd = 0
//   * удержание выхода при reso_en = 0, сброс
//
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_reso_chain;

    reg         clk        = 1'b0;
    reg         rst        = 1'b1;
    reg  [7:0]  reso_vadd0 = 8'd0;
    reg  [7:0]  reso_vadd1 = 8'd0;
    reg  [7:0]  reso_vadd2 = 8'd0;
    reg  [7:0]  reso_vadd3 = 8'd0;
    reg  [7:0]  reso_vadd4 = 8'd0;
    reg  [7:0]  reso_vadd5 = 8'd0;
    reg  [7:0]  reso_vadd6 = 8'd0;
    reg  [7:0]  reso_vadd7 = 8'd0;
    reg         reso_en    = 1'b0;
    reg  [7:0]  reso_byte  = 8'd0;

    wire [7:0]  reso_out;

    rdrop_reso_chain uut (
        .clk        (clk),
        .rst        (rst),
        .reso_vadd0 (reso_vadd0),
        .reso_vadd1 (reso_vadd1),
        .reso_vadd2 (reso_vadd2),
        .reso_vadd3 (reso_vadd3),
        .reso_vadd4 (reso_vadd4),
        .reso_vadd5 (reso_vadd5),
        .reso_vadd6 (reso_vadd6),
        .reso_vadd7 (reso_vadd7),
        .reso_en    (reso_en),
        .reso_byte  (reso_byte),
        .reso_out   (reso_out)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        $dumpfile("build/tb_rdrop_reso_chain.vcd");
        $dumpvars(0, tb_rdrop_reso_chain);
    end

    // ------------------------------------------------------------------
    // Референсная модель одного слоя
    // ------------------------------------------------------------------
    function [7:0] apply_lay;
        input [7:0] b;
        input [3:0] lay;
        input [7:0] v;
        begin
            if (b >= {4'd0, lay})
                apply_lay = b + v;
            else
                apply_lay = b;
        end
    endfunction

    // ------------------------------------------------------------------
    // Референсная модель цепочки: слои 7 -> 0
    // ------------------------------------------------------------------
    function [7:0] ref_chain;
        input [7:0] b;
        input [7:0] v0;
        input [7:0] v1;
        input [7:0] v2;
        input [7:0] v3;
        input [7:0] v4;
        input [7:0] v5;
        input [7:0] v6;
        input [7:0] v7;
        reg   [7:0] t;
        begin
            t = apply_lay(b, 4'd7, v7);
            t = apply_lay(t, 4'd6, v6);
            t = apply_lay(t, 4'd5, v5);
            t = apply_lay(t, 4'd4, v4);
            t = apply_lay(t, 4'd3, v3);
            t = apply_lay(t, 4'd2, v2);
            t = apply_lay(t, 4'd1, v1);
            t = apply_lay(t, 4'd0, v0);
            ref_chain = t;
        end
    endfunction

    // ------------------------------------------------------------------
    // Потоковая проверка n байт с постоянной конфигурацией vadd
    // ------------------------------------------------------------------
    task stream_and_check;
        input integer n;
        input [7:0] seed;
        input [7:0] v0;
        input [7:0] v1;
        input [7:0] v2;
        input [7:0] v3;
        input [7:0] v4;
        input [7:0] v5;
        input [7:0] v6;
        input [7:0] v7;
        integer t;
        integer idx;
        reg [7:0] din;
        reg [7:0] exp;
        begin
            for (t = 0; t < (n + 8); t = t + 1) begin
                @(posedge clk); #1;

                if ((t >= 8) && ((t - 8) < n)) begin
                    idx = t - 8;
                    din = seed + (idx * 37);
                    exp = ref_chain(din, v0, v1, v2, v3, v4, v5, v6, v7);
                    if (reso_out !== exp) begin
                        $display("[FAIL] idx=%0d din=%h out=%h exp=%h (v=%h %h %h %h %h %h %h %h)",
                                 idx, din, reso_out, exp,
                                 v0, v1, v2, v3, v4, v5, v6, v7);
                        $fatal(1, "rdrop_reso_chain: несовпадение результата");
                    end
                end

                reso_vadd0 = v0;
                reso_vadd1 = v1;
                reso_vadd2 = v2;
                reso_vadd3 = v3;
                reso_vadd4 = v4;
                reso_vadd5 = v5;
                reso_vadd6 = v6;
                reso_vadd7 = v7;
                reso_en    = 1'b1;

                if (t < n) begin
                    din       = seed + (t * 37);
                    reso_byte = din;
                end else begin
                    reso_byte = 8'h00;
                end
            end
        end
    endtask

    task do_reset;
        begin
            @(posedge clk); #1;
            rst     = 1'b1;
            reso_en = 1'b0;
            @(posedge clk); #1;
            @(posedge clk); #1;
            rst     = 1'b0;
            @(posedge clk); #1;
            if (reso_out !== 8'h00) begin
                $display("[FAIL] после сброса reso_out=%h", reso_out);
                $fatal(1, "сброс не обнулил выход цепочки");
            end
        end
    endtask

    integer k;
    reg [7:0] saved_out;

    initial begin
        rst = 1'b1;
        repeat (5) @(negedge clk);
        rst = 1'b0;
        repeat (10) @(posedge clk);

        $display("[TB] Начало тестов rdrop_reso_chain");

        #1;
        if (reso_out !== 8'h00) begin
            $display("[FAIL] после начального сброса reso_out=%h", reso_out);
            $fatal(1, "начальный сброс не обнулил выход");
        end
        $display("[PASS] начальный сброс: reso_out = 0");

        // 1) Все 8 слоёв активны
        stream_and_check(48, 8'h80,
                         8'h06, 8'h0A, 8'h13, 8'h01,
                         8'h02, 8'h05, 8'h11, 8'h07);
        $display("[PASS] 8 слоёв (7->0), 48 байт");

        // 2) Конфигурация 4 слоёв: старшие 4 стадии обходятся vadd = 0
        do_reset();
        stream_and_check(32, 8'h40,
                         8'h06, 8'h0A, 8'h13, 8'h01,
                         8'h00, 8'h00, 8'h00, 8'h00);
        $display("[PASS] 4 слоя (7..4 bypass через vadd=0), 32 байта");

        // 3) Все vadd = 0: цепочка тождественна, latency 8
        do_reset();
        stream_and_check(16, 8'hAA,
                         8'h00, 8'h00, 8'h00, 8'h00,
                         8'h00, 8'h00, 8'h00, 8'h00);
        $display("[PASS] vadd=0: тождественность и latency 8");

        // 4) Удержание выхода при reso_en = 0
        saved_out = reso_out;
        reso_en   = 1'b0;
        reso_byte = 8'hFF;
        reso_vadd0 = 8'h09;
        reso_vadd1 = 8'h09;
        for (k = 0; k < 3; k = k + 1) begin
            @(posedge clk); #1;
            if (reso_out !== saved_out) begin
                $display("[FAIL] удержание при en=0: out=%h exp=%h",
                         reso_out, saved_out);
                $fatal(1, "reso_out не удерживается при reso_en=0");
            end
        end
        $display("[PASS] удержание при reso_en = 0");

        // 5) Сброс имеет приоритет над reso_en
        @(posedge clk); #1;
        rst     = 1'b1;
        reso_en = 1'b1;
        reso_byte = 8'hFF;
        @(posedge clk); #1;
        if (reso_out !== 8'h00) begin
            $display("[FAIL] сброс при en=1: out=%h", reso_out);
            $fatal(1, "сброс не имеет приоритета над reso_en");
        end
        rst     = 1'b0;
        reso_en = 1'b0;
        $display("[PASS] сброс имеет приоритет над reso_en");

        $display("[TB] Все тесты rdrop_reso_chain пройдены");
        repeat (10) @(posedge clk);
        $finish;
    end

    initial begin
        #5000000;
        $display("[ERROR] Тестбенч таймаут (watchdog)!");
        $finish;
    end

endmodule
