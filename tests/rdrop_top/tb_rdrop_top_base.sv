`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_top_base — параметризованный базовый тестбенч для rdrop_top.
// Проверяет загрузку таблицы, запуск multi-block FSM, движок upval на лету,
// мониторинг VAL-стрима через dval_out и реальное декодирование через
// rdrop_reso_chain с block handshake протоколом (ready на границе каждого
// блока bsize).
//
// Входной поток подаётся непрерывно блоками по bsize байт.
// ready=1 на границе блока означает, что можно начать следующий блок.
// ready=0 — нужно ждать перед первым байтом следующего блока.
//
// Параметры:
//   DUMPFILE            — путь к VCD-файлу дампа
//   TBL_BIN_FILE        — путь к бинарному файлу rdrp_tbl.bin (загрузка через datatbl/datatblen)
//   OUT_BIN_FILE        — путь к бинарному файлу rdrp_out.bin (входной поток)
//   SRC_BIN_FILE        — путь к бинарному файлу rdrp_src.bin (эталонный выход)
//   BSIZE_VAL           — значение bsize (0=2, 1=4, 2=8, 3=16, 4=32, 5=64, 6=128, 7=256, 8=512, 9=1K, 10=2K)
//   MAX_TBL_BYTES       — максимальное ожидаемое число байт таблицы (<=1024)
//   TIMEOUT_CYCLES      — таймаут в тактах для watchdog
//
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_top_base #(
    parameter string DUMPFILE      = "build/tb_rdrop_top.vcd",
    parameter string TBL_BIN_FILE  = "examples/qwen3.5-0.8b-vec-1024/rdrop/rdrp_tbl.bin",
    parameter string OUT_BIN_FILE  = "examples/qwen3.5-0.8b-vec-1024/rdrop/rdrp_out.bin",
    parameter string SRC_BIN_FILE  = "examples/qwen3.5-0.8b-vec-1024/rdrop/rdrp_src.bin",
    parameter int    BSIZE_VAL     = 4'd4,
    parameter int    MAX_TBL_BYTES = 1024,
    parameter int    TIMEOUT_CYCLES = 200000
);

    // ------------------------------------------------------------------
    // Функция: bsize -> размер блока в байтах
    // ------------------------------------------------------------------
    function automatic int bsize_to_bytes(input int bsize);
        case (bsize)
            0:  bsize_to_bytes = 2;
            1:  bsize_to_bytes = 4;
            2:  bsize_to_bytes = 8;
            3:  bsize_to_bytes = 16;
            4:  bsize_to_bytes = 32;
            5:  bsize_to_bytes = 64;
            6:  bsize_to_bytes = 128;
            7:  bsize_to_bytes = 256;
            8:  bsize_to_bytes = 512;
            9:  bsize_to_bytes = 1024;
            10: bsize_to_bytes = 2048;
            default: bsize_to_bytes = 32;
        endcase
    endfunction

    localparam int BLOCK_SIZE = bsize_to_bytes(BSIZE_VAL);

    // ------------------------------------------------------------------
    // Сигналы
    // ------------------------------------------------------------------
    reg         clk       = 1'b0;
    reg         rst       = 1'b1;
    reg         clear     = 1'b0;
    reg  [3:0]  bsize     = BSIZE_VAL;
    reg  [7:0]  datatbl   = 8'd0;
    reg         datatblen = 1'b0;
    reg  [7:0]  data      = 8'd0;
    reg         dataen    = 1'b0;

    wire [7:0]  dataout;
    wire        datawr;
    wire        ready;
    wire        busy;
    wire        done;
    wire [7:0]  err_code;

    // ------------------------------------------------------------------
    // Экземпляр DUT
    // ------------------------------------------------------------------
    rdrop_top uut (
        .clk      (clk),
        .rst      (rst),
        .clear    (clear),
        .bsize    (bsize),
        .datatbl  (datatbl),
        .datatblen(datatblen),
        .data     (data),
        .dataen   (dataen),
        .dataout  (dataout),
        .datawr   (datawr),
        .ready    (ready),
        .busy     (busy),
        .done     (done),
        .err_code (err_code)
    );

    // ------------------------------------------------------------------
    // Генерация тактового сигнала (100 МГц, T=10ns)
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
        $dumpvars(0, tb_rdrop_top_base);
    end

    // ------------------------------------------------------------------
    // Мониторинг VAL-стрима
    // ------------------------------------------------------------------
    integer val_count;
    initial begin
        val_count = 0;
        forever @(posedge clk) begin
            if (!rst && uut.fsm_valwr) begin
                $display("[VAL] #%0d: layn=%0d val=0x%02h", val_count, uut.fsm_layn, uut.fsm_val);
                val_count = val_count + 1;
            end
        end
    end

    // ------------------------------------------------------------------
    // Мониторинг dval_out (VAL-байты по слоям)
    // ------------------------------------------------------------------
    initial begin
        forever @(posedge clk) begin
            if (!rst && uut.fsm_valwr && uut.fsm_layn <= 3'd7) begin
                case (uut.fsm_layn)
                    3'd0: $display("[RESO_VADD] layn=0 <= 0x%02h (было 0x%02h)", uut.fsm_val, uut.dval_out[0]);
                    3'd1: $display("[RESO_VADD] layn=1 <= 0x%02h (было 0x%02h)", uut.fsm_val, uut.dval_out[1]);
                    3'd2: $display("[RESO_VADD] layn=2 <= 0x%02h (было 0x%02h)", uut.fsm_val, uut.dval_out[2]);
                    3'd3: $display("[RESO_VADD] layn=3 <= 0x%02h (было 0x%02h)", uut.fsm_val, uut.dval_out[3]);
                    3'd4: $display("[RESO_VADD] layn=4 <= 0x%02h (было 0x%02h)", uut.fsm_val, uut.dval_out[4]);
                    3'd5: $display("[RESO_VADD] layn=5 <= 0x%02h (было 0x%02h)", uut.fsm_val, uut.dval_out[5]);
                    3'd6: $display("[RESO_VADD] layn=6 <= 0x%02h (было 0x%02h)", uut.fsm_val, uut.dval_out[6]);
                    3'd7: $display("[RESO_VADD] layn=7 <= 0x%02h (было 0x%02h)", uut.fsm_val, uut.dval_out[7]);
                endcase
            end
        end
    end

    // ------------------------------------------------------------------
    // Массивы для хранения данных из файлов
    // ------------------------------------------------------------------
    reg [7:0] out_mem   [0:16383];
    reg [7:0] src_mem   [0:16383];
    reg [7:0] tbl_mem   [0:1023];
    integer   out_size;
    integer   src_size;
    integer   tbl_size;

    // ------------------------------------------------------------------
    // Загрузка бинарных файлов
    // ------------------------------------------------------------------
    initial begin
        integer fd;
        fd = $fopen(OUT_BIN_FILE, "rb");
        if (fd == 0) begin
            $fatal(1, "[ERROR] [TB] не удалось открыть %s", OUT_BIN_FILE);
        end
        out_size = $fread(out_mem, fd);
        $fclose(fd);
        if (out_size < 0) begin
            $fatal(1, "[ERROR] [TB] не удалось прочитать %s", OUT_BIN_FILE);
        end
        $display("[TB] Загружен входной поток %s: %0d байт", OUT_BIN_FILE, out_size);

        fd = $fopen(SRC_BIN_FILE, "rb");
        if (fd == 0) begin
            $fatal(1, "[ERROR] [TB] не удалось открыть %s", SRC_BIN_FILE);
        end
        src_size = $fread(src_mem, fd);
        $fclose(fd);
        if (src_size < 0) begin
            $fatal(1, "[ERROR] [TB] не удалось прочитать %s", SRC_BIN_FILE);
        end
        $display("[TB] Загружен эталонный выход %s: %0d байт", SRC_BIN_FILE, src_size);
    end

    // ------------------------------------------------------------------
    // Чтение таблицы rdrp_tbl.bin (затем передаётся через datatbl/datatblen)
    // ------------------------------------------------------------------
    initial begin
        integer fd;
        if (MAX_TBL_BYTES > 1024) begin
            $fatal(1, "[ERROR] [TB] MAX_TBL_BYTES=%0d превышает размер BRAM 1024", MAX_TBL_BYTES);
        end
        fd = $fopen(TBL_BIN_FILE, "rb");
        if (fd == 0) begin
            $fatal(1, "[ERROR] [TB] не удалось открыть %s", TBL_BIN_FILE);
        end
        tbl_size = $fread(tbl_mem, fd);
        $fclose(fd);
        if (tbl_size <= 0) begin
            $fatal(1, "[ERROR] [TB] не удалось прочитать таблицу %s", TBL_BIN_FILE);
        end
        if (tbl_size > MAX_TBL_BYTES) begin
            $fatal(1, "[ERROR] [TB] таблица %s: %0d байт > MAX_TBL_BYTES=%0d",
                   TBL_BIN_FILE, tbl_size, MAX_TBL_BYTES);
        end
        $display("[TB] Загружена таблица %s: %0d байт", TBL_BIN_FILE, tbl_size);
    end

    // ------------------------------------------------------------------
    // Тестовая процедура: block handshake
    // ------------------------------------------------------------------
    integer timeout_cnt;
    integer match_cnt;
    integer total_bytes_sent;
    integer total_bytes_received;
    integer fail_flag;
    reg [7:0] captured_out [0:16383];

    initial begin
        integer byte_in_block;
        
        clear            = 1'b0;
        datatbl          = 8'd0;
        datatblen        = 1'b0;
        data             = 8'd0;
        dataen           = 1'b0;
        bsize            = BSIZE_VAL;
        timeout_cnt      = 0;
        total_bytes_sent = 0;
        total_bytes_received = 0;
        match_cnt        = 0;
        fail_flag        = 0;
        byte_in_block    = 0;

        repeat (10) @(posedge clk);

        // ===============================================================
        // ФАЗА 1: Загрузка таблицы через datatbl/datatblen и запуск FSM
        // ===============================================================
        $display("[TB] ===== ФАЗА 1: Загрузка таблицы через datatbl/datatblen =====");
        clear = 1'b1;
        @(posedge clk);
        @(negedge clk);
        for (int ti = 0; ti < tbl_size; ti = ti + 1) begin
            datatbl   = tbl_mem[ti];
            datatblen = 1'b1;
            @(negedge clk);
        end
        datatbl   = 8'd0;
        datatblen = 1'b0;
        clear     = 1'b0;
        $display("[TB] Таблица загружена (%0d байт), clear=0, запуск multi-block FSM", tbl_size);

        while (!ready && err_code == 8'd0) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt % 5000 == 0) begin
                $display("[TB] Ожидание ready... timeout_cnt=%0d, busy=%b, done=%b, err_code=%0d", 
                         timeout_cnt, busy, done, err_code);
            end
            if (timeout_cnt > TIMEOUT_CYCLES) begin
                $fatal(1, "[ERROR] Таймаут ожидания ready!");
            end
        end

        if (err_code != 8'd0) begin
            $fatal(1, "[FAIL] Ошибка после запуска FSM: err_code = %0d", err_code);
        end

        $display("[PASS] Таблица полностью обработана, ready=1, err_code=0");

        // Ждём стабилизации ready
        repeat (5) @(posedge clk);

        $display("[TB] Финальные reso_vadd (dval_out) после обработки таблицы:");
        $display("[TB]   dval_out[0] = 0x%02h", uut.dval_out[0]);
        $display("[TB]   dval_out[1] = 0x%02h", uut.dval_out[1]);
        $display("[TB]   dval_out[2] = 0x%02h", uut.dval_out[2]);
        $display("[TB]   dval_out[3] = 0x%02h", uut.dval_out[3]);
        $display("[TB]   dval_out[4] = 0x%02h", uut.dval_out[4]);
        $display("[TB]   dval_out[5] = 0x%02h", uut.dval_out[5]);
        $display("[TB]   dval_out[6] = 0x%02h", uut.dval_out[6]);
        $display("[TB]   dval_out[7] = 0x%02h", uut.dval_out[7]);

        // ===============================================================
        // ФАЗА 2: Декодирование с block handshake
        // Подаём данные блоками по BLOCK_SIZE байт.
        // ready=1 на границе блока = можно начать следующий блок.
        // ready=0 = ждать перед первым байтом следующего блока.
        // ===============================================================
        $display("[TB] ===== ФАЗА 2: Block handshake декодирование =====");
        $display("[TB] Block size = %0d байт (bsize=%0d), всего байт: %0d", BLOCK_SIZE, BSIZE_VAL, out_size);

        while (total_bytes_sent < out_size) begin
            @(posedge clk);
            #1;

            // Ждём ready если не готов к новому блоку
            if (!ready) begin
                dataen = 1'b0;
            end else begin
                // ready=1 — можно передавать данные
                data   = out_mem[total_bytes_sent];
                dataen = 1'b1;
                byte_in_block = byte_in_block + 1;
                total_bytes_sent = total_bytes_sent + 1;

                // Лог каждого N-го байта для отладки
                if (total_bytes_sent % 256 == 0 || byte_in_block == 1 || byte_in_block == BLOCK_SIZE) begin
                    $display("[TB] Блок %0d, байт %0d/%0d: sent=%0d/%0d, data=0x%02h, ready=%b", 
                             total_bytes_sent / BLOCK_SIZE, byte_in_block, BLOCK_SIZE,
                             total_bytes_sent, out_size, data, ready);
                end

                // Проверка конца блока
                if (byte_in_block == BLOCK_SIZE) begin
                    byte_in_block = 0;
                    $display("[TB] === Граница блока %0d: ready=%b (должно быть 1 для продолжения) ===", 
                             total_bytes_sent / BLOCK_SIZE, ready);
                end
            end
        end

        // Все байты отправлены — даём DUT защёлкнуть последний байт по фронту
        // (драйвер выставляет data/dataen после posedge, поэтому нужен ещё один фронт),
        // затем ждём pipeline drain (8 тактов латентность + запас)
        @(posedge clk);
        #1;
        $display("[TB] Все %0d байт отправлены, ожидание pipeline drain...", total_bytes_sent);
        dataen = 1'b0;
        timeout_cnt = 0;
        while (total_bytes_received < total_bytes_sent && timeout_cnt < 500) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
        end
        if (total_bytes_received < total_bytes_sent) begin
            $display("[WARN] Захвачено только %0d из %0d байт за %0d тактов drain", 
                     total_bytes_received, total_bytes_sent, timeout_cnt);
        end

        // ===============================================================
        // Итоговая проверка
        // ===============================================================
        $display("[TB] ===== ИТОГИ =====");
        $display("[TB] Отправлено байт:  %0d", total_bytes_sent);
        $display("[TB] Получено байт:    %0d", total_bytes_received);
        $display("[TB] Ожидалось байт:   %0d", src_size);

        if (total_bytes_received == src_size) begin
            $display("[PASS] Количество выходных байт совпадает: %0d", total_bytes_received);
        end else begin
            $display("[FAIL] Количество выходных байт: %0d (ожидалось %0d)", 
                     total_bytes_received, src_size);
            fail_flag = 1;
        end

        match_cnt = 0;
        for (int i = 0; i < total_bytes_received && i < src_size; i = i + 1) begin
            if (captured_out[i] == src_mem[i])
                match_cnt = match_cnt + 1;
            else
                $display("[MISMATCH] [%0d]: got=%02x, expected=%02x", i, captured_out[i], src_mem[i]);
        end

        if (match_cnt == total_bytes_received && match_cnt == src_size) begin
            $display("[PASS] Все байты декодирования совпадают (%0d/%0d)", match_cnt, src_size);
        end else begin
            $display("[FAIL] Совпало байт: %0d/%0d", match_cnt, total_bytes_received);
            fail_flag = 1;
        end

        $display("[TB] err_code=%0d, busy=%b, ready=%b, done=%b", err_code, busy, ready, done);
        $display("[TB] Тест завершён.");
        if (fail_flag != 0)
            $fatal(1, "[FAIL] Тест rdrop_top завершён с ошибками");
        $finish;
    end

    // ------------------------------------------------------------------
    // Захват выходных данных при datawr (побайтово, все байты)
    // ------------------------------------------------------------------
    initial begin
        total_bytes_received = 0;
        forever @(posedge clk) begin
            if (!rst && datawr) begin
                captured_out[total_bytes_received] = dataout;
                total_bytes_received = total_bytes_received + 1;
            end
        end
    end

    // ------------------------------------------------------------------
    // Watchdog timeout
    // ------------------------------------------------------------------
    initial begin
        # (TIMEOUT_CYCLES * 100);
        $fatal(1, "[ERROR] Тестбенч таймаут (watchdog)!");
    end

endmodule