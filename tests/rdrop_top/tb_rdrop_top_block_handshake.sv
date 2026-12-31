`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_top_block_handshake — тест block handshake протокола
// Упрощенная версия для отладки
// ===========================================================================
module tb_rdrop_top_block_handshake #(
    parameter string DUMPFILE      = "build/tb_rdrop_top_block_handshake.vcd",
    parameter string TBL_HEX_FILE  = "tmp/qwen35_08b_1024_rdrp_tbl.hex",
    parameter int    BSIZE_VAL     = 4'd4,  // 32 байта
    parameter int    TIMEOUT_CYCLES = 2000000
);

    localparam int BLOCK_SIZE = (BSIZE_VAL == 0)  ? 2  :
                                (BSIZE_VAL == 1)  ? 4  :
                                (BSIZE_VAL == 2)  ? 8  :
                                (BSIZE_VAL == 3)  ? 16 :
                                (BSIZE_VAL == 4)  ? 32 :
                                (BSIZE_VAL == 5)  ? 64 :
                                (BSIZE_VAL == 6)  ? 128 :
                                (BSIZE_VAL == 7)  ? 256 :
                                (BSIZE_VAL == 8)  ? 512 :
                                (BSIZE_VAL == 9)  ? 1024 :
                                (BSIZE_VAL == 10) ? 2048 : 32;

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
    // DUT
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
    // Clock
    // ------------------------------------------------------------------
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // ------------------------------------------------------------------
    // Reset
    // ------------------------------------------------------------------
    initial begin
        rst = 1'b1;
        repeat (5) @(negedge clk);
        rst = 1'b0;
    end

    // ------------------------------------------------------------------
    // VCD
    // ------------------------------------------------------------------
    initial begin
        $dumpfile(DUMPFILE);
        $dumpvars(0, tb_rdrop_top_block_handshake);
    end

    // ------------------------------------------------------------------
    // Load table into BRAM
    // ------------------------------------------------------------------
    initial begin
        @(negedge rst);
        repeat (3) @(posedge clk);
        $display("[TB] Loading table %s into BRAM...", TBL_HEX_FILE);
        $readmemh(TBL_HEX_FILE, uut.u_bram_left.mem);
        $display("[TB] Table loaded into BRAM");
    end

    // ------------------------------------------------------------------
    // Monitor VAL stream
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
    // Test sequence
    // ------------------------------------------------------------------
    integer timeout_cnt;
    integer block_num;
    integer byte_in_block;
    integer total_bytes_sent;
    integer total_bytes_received;
    reg [7:0] received_data [0:4095];

    // Monitor ready changes
    reg ready_d;
    initial begin
        ready_d = 1'b0;
        forever @(posedge clk) begin
            ready_d <= ready;
            if (ready != ready_d) begin
                $display("[READY_CHANGE] ready: %b -> %b at time %0t", ready_d, ready, $time);
            end
        end
    end

    initial begin
        clear            = 1'b0;
        datatbl          = 8'd0;
        datatblen        = 1'b0;
        data             = 8'd0;
        dataen           = 1'b0;
        bsize            = BSIZE_VAL;
        timeout_cnt      = 0;
        block_num        = 0;
        byte_in_block    = 0;
        total_bytes_sent = 0;
        total_bytes_received = 0;

        repeat (10) @(posedge clk);

        // ===============================================================
        // PHASE 1: Load table and run FSM
        // ===============================================================
        $display("[TB] ===== PHASE 1: Load table and run FSM =====");
        clear = 1'b1;
        repeat (2) @(posedge clk);
        clear = 1'b0;
        $display("[TB] clear=0, starting FSM multi-block processing");

        while (!ready && err_code == 8'd0) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
            if (timeout_cnt > TIMEOUT_CYCLES) begin
                $fatal(1, "[ERROR] Timeout waiting for ready!");
            end
        end

        if (err_code != 8'd0) begin
            $fatal(1, "[FAIL] Error after FSM: err_code = %0d", err_code);
        end

        $display("[PASS] Table processed, ready=1, err_code=0");
        
        // Wait a few cycles for ready to stabilize
        repeat (5) @(posedge clk);

        // ===============================================================
        // PHASE 2: Send data with block handshake
        // ===============================================================
        $display("[TB] ===== PHASE 2: Block handshake data transfer =====");
        $display("[TB] Block size = %0d bytes (bsize=%0d)", BLOCK_SIZE, BSIZE_VAL);

        // Send 4 blocks (128 bytes) to test multiple block boundaries
        block_num = 0;
        byte_in_block = 0;
        total_bytes_sent = 0;

        while (block_num < 4) begin
            @(posedge clk);
            #1;
            
            // Wait for ready if not ready
            if (!ready) begin
                dataen = 1'b0;
            end else begin
                // ready=1, we can send data
                data = total_bytes_sent[7:0];
                dataen = 1'b1;
                byte_in_block = byte_in_block + 1;
                total_bytes_sent = total_bytes_sent + 1;

                $display("[TB] Block %0d, byte %0d/%0d: data=0x%02h, ready=%b, dataen=%b", 
                         block_num, byte_in_block, BLOCK_SIZE, data, ready, dataen);

                // Check if end of block
                if (byte_in_block == BLOCK_SIZE) begin
                    byte_in_block = 0;
                    block_num = block_num + 1;
                    $display("[TB] === End of block %0d, ready=%b ===", block_num, ready);
                end
            end
        end

        // Даём DUT защёлкнуть последний байт по фронту (драйвер выставляет
        // data/dataen после posedge), затем ждём pipeline drain (8 cycles latency)
        @(posedge clk);
        #1;
        dataen = 1'b0;
        timeout_cnt = 0;
        while (total_bytes_received < total_bytes_sent && timeout_cnt < 500) begin
            @(posedge clk);
            timeout_cnt = timeout_cnt + 1;
        end

        // ===============================================================
        // PHASE 3: Verify results
        // ===============================================================
        $display("[TB] ===== PHASE 3: Results =====");
        $display("[TB] Total bytes sent: %0d", total_bytes_sent);
        $display("[TB] Total bytes received: %0d", total_bytes_received);
        $display("[TB] Final err_code=%0d, busy=%b, ready=%b, done=%b", err_code, busy, ready, done);

        if (total_bytes_received == total_bytes_sent) begin
            $display("[PASS] Byte count matches");
        end else begin
            $fatal(1, "[FAIL] Byte count mismatch: sent=%0d, received=%0d", total_bytes_sent, total_bytes_received);
        end

        $display("[TB] Test completed.");
        $finish;
    end

    // ------------------------------------------------------------------
    // Capture output data
    // ------------------------------------------------------------------
    initial begin
        total_bytes_received = 0;
        forever @(posedge clk) begin
            if (!rst && datawr) begin
                received_data[total_bytes_received] = dataout;
                total_bytes_received = total_bytes_received + 1;
                $display("[TB] Received byte %0d: 0x%02h", total_bytes_received, dataout);
            end
        end
    end

    // ------------------------------------------------------------------
    // Watchdog
    // ------------------------------------------------------------------
    initial begin
        # (TIMEOUT_CYCLES * 100);
        $fatal(1, "[ERROR] Testbench timeout!");
    end

endmodule