`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_reso_chain_real_base — параметризованный тестбенч rdrop_reso_chain
// на реальных данных примеров из examples/.
//
// Загружает rdrp_out.bin, rdrp_src.bin и rdrp_out.bin_tbl_N.bin, для каждой
// 32-байтной ячейки подаёт байты через цепочку с upval = resotbl[lay][cell]
// и сверяет выход с rdrp_src.bin байт-в-байт.
//
// Параметры:
//   DUMPFILE — путь к VCD
//   DATA_DIR — папка rdrop с бинарными файлами примера
//   LAYERS   — число слоёв (4 или 8)
//   CELLS    — число 32-байтных ячеек
//
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_reso_chain_real_base #(
    parameter string DUMPFILE = "build/tb_rdrop_reso_chain_real.vcd",
    parameter string DATA_DIR = "examples/qwen3.5-0.8b-vec-1024/rdrop",
    parameter int    LAYERS   = 4,
    parameter int    CELLS    = 32
);

    localparam int BYTES = CELLS * 32;
    localparam int SLOT  = 40; // 32 байта ячейки + 8 тактов конвейера
    localparam int TOTAL = CELLS * SLOT;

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

    reg [7:0] in_data  [0:BYTES-1];
    reg [7:0] exp_data [0:BYTES-1];
    reg [7:0] tbl0     [0:255];
    reg [7:0] tbl1     [0:255];
    reg [7:0] tbl2     [0:255];
    reg [7:0] tbl3     [0:255];
    reg [7:0] tbl4     [0:255];
    reg [7:0] tbl5     [0:255];
    reg [7:0] tbl6     [0:255];
    reg [7:0] tbl7     [0:255];

    reg [8*256-1:0] fname;
    integer fd;
    integer n;
    integer i;
    integer t;
    integer c;
    integer r;
    integer checked;

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        $dumpfile(DUMPFILE);
        $dumpvars(0, tb_rdrop_reso_chain_real_base);
    end

    initial begin
        rst        = 1'b1;
        reso_en    = 1'b0;
        reso_byte  = 8'd0;
        reso_vadd0 = 8'd0;
        reso_vadd1 = 8'd0;
        reso_vadd2 = 8'd0;
        reso_vadd3 = 8'd0;
        reso_vadd4 = 8'd0;
        reso_vadd5 = 8'd0;
        reso_vadd6 = 8'd0;
        reso_vadd7 = 8'd0;

        // ---------------- Загрузка бинарных данных ----------------
        $sformat(fname, "%s/rdrp_out.bin", DATA_DIR);
        fd = $fopen(fname, "rb");
        if (fd == 0) $fatal(1, "не удалось открыть %0s", fname);
        n = $fread(in_data, fd);
        $fclose(fd);
        if (n != BYTES) begin
            $display("[FAIL] %0s: прочитано %0d, ожидалось %0d", fname, n, BYTES);
            $fatal(1, "неверный размер rdrp_out.bin");
        end

        $sformat(fname, "%s/rdrp_src.bin", DATA_DIR);
        fd = $fopen(fname, "rb");
        if (fd == 0) $fatal(1, "не удалось открыть %0s", fname);
        n = $fread(exp_data, fd);
        $fclose(fd);
        if (n != BYTES) begin
            $display("[FAIL] %0s: прочитано %0d, ожидалось %0d", fname, n, BYTES);
            $fatal(1, "неверный размер rdrp_src.bin");
        end

        $sformat(fname, "%s/rdrp_out.bin_tbl_0.bin", DATA_DIR);
        fd = $fopen(fname, "rb");
        if (fd == 0) $fatal(1, "не удалось открыть %0s", fname);
        n = $fread(tbl0, fd);
        $fclose(fd);
        if (n != 256) $fatal(1, "неверный размер tbl_0");

        if (LAYERS > 1) begin
            $sformat(fname, "%s/rdrp_out.bin_tbl_1.bin", DATA_DIR);
            fd = $fopen(fname, "rb");
            if (fd == 0) $fatal(1, "не удалось открыть %0s", fname);
            n = $fread(tbl1, fd);
            $fclose(fd);
            if (n != 256) $fatal(1, "неверный размер tbl_1");
        end else begin
            for (i = 0; i < 256; i = i + 1) tbl1[i] = 8'd0;
        end

        if (LAYERS > 2) begin
            $sformat(fname, "%s/rdrp_out.bin_tbl_2.bin", DATA_DIR);
            fd = $fopen(fname, "rb");
            if (fd == 0) $fatal(1, "не удалось открыть %0s", fname);
            n = $fread(tbl2, fd);
            $fclose(fd);
            if (n != 256) $fatal(1, "неверный размер tbl_2");
        end else begin
            for (i = 0; i < 256; i = i + 1) tbl2[i] = 8'd0;
        end

        if (LAYERS > 3) begin
            $sformat(fname, "%s/rdrp_out.bin_tbl_3.bin", DATA_DIR);
            fd = $fopen(fname, "rb");
            if (fd == 0) $fatal(1, "не удалось открыть %0s", fname);
            n = $fread(tbl3, fd);
            $fclose(fd);
            if (n != 256) $fatal(1, "неверный размер tbl_3");
        end else begin
            for (i = 0; i < 256; i = i + 1) tbl3[i] = 8'd0;
        end

        if (LAYERS > 4) begin
            $sformat(fname, "%s/rdrp_out.bin_tbl_4.bin", DATA_DIR);
            fd = $fopen(fname, "rb");
            if (fd == 0) $fatal(1, "не удалось открыть %0s", fname);
            n = $fread(tbl4, fd);
            $fclose(fd);
            if (n != 256) $fatal(1, "неверный размер tbl_4");
        end else begin
            for (i = 0; i < 256; i = i + 1) tbl4[i] = 8'd0;
        end

        if (LAYERS > 5) begin
            $sformat(fname, "%s/rdrp_out.bin_tbl_5.bin", DATA_DIR);
            fd = $fopen(fname, "rb");
            if (fd == 0) $fatal(1, "не удалось открыть %0s", fname);
            n = $fread(tbl5, fd);
            $fclose(fd);
            if (n != 256) $fatal(1, "неверный размер tbl_5");
        end else begin
            for (i = 0; i < 256; i = i + 1) tbl5[i] = 8'd0;
        end

        if (LAYERS > 6) begin
            $sformat(fname, "%s/rdrp_out.bin_tbl_6.bin", DATA_DIR);
            fd = $fopen(fname, "rb");
            if (fd == 0) $fatal(1, "не удалось открыть %0s", fname);
            n = $fread(tbl6, fd);
            $fclose(fd);
            if (n != 256) $fatal(1, "неверный размер tbl_6");
        end else begin
            for (i = 0; i < 256; i = i + 1) tbl6[i] = 8'd0;
        end

        if (LAYERS > 7) begin
            $sformat(fname, "%s/rdrp_out.bin_tbl_7.bin", DATA_DIR);
            fd = $fopen(fname, "rb");
            if (fd == 0) $fatal(1, "не удалось открыть %0s", fname);
            n = $fread(tbl7, fd);
            $fclose(fd);
            if (n != 256) $fatal(1, "неверный размер tbl_7");
        end else begin
            for (i = 0; i < 256; i = i + 1) tbl7[i] = 8'd0;
        end

        // ---------------- Сброс ----------------
        repeat (5) @(negedge clk);
        rst = 1'b0;
        repeat (10) @(posedge clk);

        $display("[TB] rdrop_reso_chain: %0s (layers=%0d, cells=%0d)",
                 DATA_DIR, LAYERS, CELLS);

        // ---------------- Потоковая подача ячеек ----------------
        checked = 0;
        for (t = 0; t < TOTAL; t = t + 1) begin
            @(posedge clk); #1;

            // Выход соответствует входу, поданному 8 тактов назад
            if (t >= 8) begin
                i = t - 8;
                c = i / SLOT;
                r = i % SLOT;
                if (r < 32) begin
                    if (reso_out !== exp_data[(c * 32) + r]) begin
                        $display("[FAIL] cell=%0d byte=%0d in=%h out=%h exp=%h",
                                 c, r, in_data[(c * 32) + r],
                                 reso_out, exp_data[(c * 32) + r]);
                        $fatal(1, "выход не совпал с rdrp_src.bin");
                    end
                    checked = checked + 1;
                end
            end

            // Вход текущего такта: слот ячейки = 32 байта + 8 тактов
            c = t / SLOT;
            r = t % SLOT;
            reso_en = 1'b1;
            if (r < 32)
                reso_byte = in_data[(c * 32) + r];
            else
                reso_byte = 8'h00;

            reso_vadd0 = tbl0[c];
            reso_vadd1 = tbl1[c];
            reso_vadd2 = tbl2[c];
            reso_vadd3 = tbl3[c];
            reso_vadd4 = tbl4[c];
            reso_vadd5 = tbl5[c];
            reso_vadd6 = tbl6[c];
            reso_vadd7 = tbl7[c];
        end

        if (checked != BYTES) begin
            $display("[FAIL] проверено %0d байт, ожидалось %0d", checked, BYTES);
            $fatal(1, "неполная проверка");
        end

        reso_en = 1'b0;
        $display("[PASS] %0d байт (%0d ячеек) совпали с rdrp_src.bin",
                 BYTES, CELLS);
        $display("[TB] Тесты rdrop_reso_chain (%0s) пройдены", DATA_DIR);
        repeat (10) @(posedge clk);
        $finish;
    end

    initial begin
        #5000000;
        $display("[ERROR] Тестбенч таймаут (watchdog)!");
        $finish;
    end

endmodule
