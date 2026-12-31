`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_meta_idxs_base — параметризованный базовый тестбенч для
// rdrop_meta_idxs.
//
// Проверяет один premeta:
//   * meta_size == EXPECTED_SIZE
//   * первые EXPECTED_NIDX индексов в meta_idx совпадают с EXPECTED_IDX0..3
//   * байты meta_idx[j] для j >= EXPECTED_NIDX (первые 8) равны 0
//
// Параметры:
//   PREMETA          — значение premeta (32 бита, MSB-first)
//   EXPECTED_SIZE    — ожидаемое popcount (0..32; 32→0 при переполнении 5 бит)
//   EXPECTED_IDX0..3 — ожидаемые первые 4 индекса
//   EXPECTED_NIDX    — число валидных индексов для проверки (0..8)
//
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_meta_idxs_base #(
    parameter [31:0] PREMETA          = 32'd0,
    parameter [4:0]  EXPECTED_SIZE    = 5'd0,
    parameter [7:0]  EXPECTED_IDX0    = 8'd0,
    parameter [7:0]  EXPECTED_IDX1    = 8'd0,
    parameter [7:0]  EXPECTED_IDX2    = 8'd0,
    parameter [7:0]  EXPECTED_IDX3    = 8'd0,
    parameter [7:0]  EXPECTED_NIDX    = 8'd0,
    parameter string DUMPFILE         = "build/tb_rdrop_meta_idxs_base.vcd"
);

    // ------------------------------------------------------------------
    // Сигналы
    // ------------------------------------------------------------------
    reg         clk   = 1'b0;
    reg         rst   = 1'b1;
    reg         premeta_wr = 1'b0;
    reg  [31:0] premeta    = PREMETA;

    wire [4:0]  meta_size;
    wire        meta_wr;
    wire [255:0] meta_idx;

    // ------------------------------------------------------------------
    // Экземпляр DUT
    // ------------------------------------------------------------------
    rdrop_meta_idxs uut (
        .clk        (clk),
        .rst        (rst),
        .premeta_wr (premeta_wr),
        .premeta    (premeta),
        .meta_size  (meta_size),
        .meta_wr    (meta_wr),
        .meta_idx   (meta_idx)
    );

    // ------------------------------------------------------------------
    // Генерация тактового сигнала (100 МГц)
    // ------------------------------------------------------------------
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // ------------------------------------------------------------------
    // Сброс: удерживаем 5 тактов, затем снимаем
    // ------------------------------------------------------------------
    initial begin
        rst = 1'b1;
        repeat (5) @(negedge clk);
        rst = 1'b0;
    end

    // ------------------------------------------------------------------
    // VCD дамп
    // ------------------------------------------------------------------
    initial begin
        $dumpfile(DUMPFILE);
        $dumpvars(0, tb_rdrop_meta_idxs_base);
    end

    // ------------------------------------------------------------------
    // Тестовая процедура: один premeta
    // ------------------------------------------------------------------
    initial begin
        // Ждём сброс + 10 тактов после сброса
        repeat (10) @(posedge clk);

        $display("[TB] premeta=%h: ожидается size=%0d nidx=%0d",
                 PREMETA, EXPECTED_SIZE, EXPECTED_NIDX);

        // Подаём premeta_wr на 1 такт
        @(posedge clk); #1;
        premeta_wr = 1'b1;
        @(posedge clk); #1;

        // meta_wr должно быть 1 (результат готов на premeta_reg)
        if (meta_wr !== 1'b1) begin
            $display("[FAIL] premeta=%h: meta_wr=%b (ожидалось 1)",
                     PREMETA, meta_wr);
            $fatal(1, "meta_wr не установлен");
        end

        // Проверка meta_size
        if (meta_size !== EXPECTED_SIZE) begin
            $display("[FAIL] premeta=%h: meta_size=%0d (ожидалось %0d)",
                     PREMETA, meta_size, EXPECTED_SIZE);
            $fatal(1, "meta_size не совпал");
        end

        // Проверка первых EXPECTED_NIDX индексов
        if (EXPECTED_NIDX > 0 && meta_idx[7:0] !== EXPECTED_IDX0) begin
            $display("[FAIL] premeta=%h: meta_idx[0]=%0d (ожидалось %0d)",
                     PREMETA, meta_idx[7:0], EXPECTED_IDX0);
            $fatal(1, "meta_idx[0] не совпал");
        end
        if (EXPECTED_NIDX > 1 && meta_idx[15:8] !== EXPECTED_IDX1) begin
            $display("[FAIL] premeta=%h: meta_idx[1]=%0d (ожидалось %0d)",
                     PREMETA, meta_idx[15:8], EXPECTED_IDX1);
            $fatal(1, "meta_idx[1] не совпал");
        end
        if (EXPECTED_NIDX > 2 && meta_idx[23:16] !== EXPECTED_IDX2) begin
            $display("[FAIL] premeta=%h: meta_idx[2]=%0d (ожидалось %0d)",
                     PREMETA, meta_idx[23:16], EXPECTED_IDX2);
            $fatal(1, "meta_idx[2] не совпал");
        end
        if (EXPECTED_NIDX > 3 && meta_idx[31:24] !== EXPECTED_IDX3) begin
            $display("[FAIL] premeta=%h: meta_idx[3]=%0d (ожидалось %0d)",
                     PREMETA, meta_idx[31:24], EXPECTED_IDX3);
            $fatal(1, "meta_idx[3] не совпал");
        end

        // Проверка неиспользуемых байт (первые 8)
        if (EXPECTED_NIDX < 8) begin
            integer j;
            for (j = EXPECTED_NIDX; j < 8; j = j + 1) begin
                if (meta_idx[j*8 +: 8] !== 8'd0) begin
                    $display("[FAIL] premeta=%h: meta_idx[%0d]=%0d (ожидалось 0)",
                             PREMETA, j, meta_idx[j*8 +: 8]);
                    $fatal(1, "неиспользуемый байт != 0");
                end
            end
        end

        $display("[PASS] premeta=%h: size=%0d idx=[%0d,%0d,%0d,%0d]",
                 PREMETA, meta_size,
                 meta_idx[7:0], meta_idx[15:8], meta_idx[23:16], meta_idx[31:24]);

        // Финальная часть: 10 пустых тактов
        repeat (10) @(posedge clk);
        $finish;
    end

    // ------------------------------------------------------------------
    // Watchdog timeout
    // ------------------------------------------------------------------
    initial begin
        #5000000;
        $display("[ERROR] Тестбенч таймаут (watchdog)!");
        $finish;
    end

endmodule
