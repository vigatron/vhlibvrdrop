// ===========================================================================
// Testbench for rdrop_dval
// SystemVerilog-2012 (IEEE 1800-2012)
// Compile: iverilog -g2012 -o build/tb_rdrop_dval.vvp tests/rdrop_dval/tb_rdrop_dval.sv src/rdrop_dval/rdrop_dval.v
// Run:     vvp build/tb_rdrop_dval.vvp
// Wave:    gtkwave build/tb_rdrop_dval.vcd
// ===========================================================================
module tb_rdrop_dval;

    // -------------------------------------------------------------------------
    // Parameters
    // -------------------------------------------------------------------------
    localparam int CLK_PERIOD = 10; // ns

    // -------------------------------------------------------------------------
    // Signals
    // -------------------------------------------------------------------------
    logic         clk;
    logic         rst;
    logic [7:0]   inval;
    logic         wr;
    logic         update;
    logic [7:0]   outval;

    // -------------------------------------------------------------------------
    // DUT instance
    // -------------------------------------------------------------------------
    rdrop_dval dut (
        .clk    (clk),
        .rst    (rst),
        .inval  (inval),
        .wr     (wr),
        .update (update),
        .outval (outval)
    );

    // -------------------------------------------------------------------------
    // Clock generator
    // -------------------------------------------------------------------------
    initial clk = 0;
    always #(CLK_PERIOD/2) clk = ~clk;

    // -------------------------------------------------------------------------
    // Task: wait for N clock cycles
    // -------------------------------------------------------------------------
    task automatic wait_cycles(int n);
        repeat (n) @(posedge clk);
    endtask

    // -------------------------------------------------------------------------
    // Task: apply reset
    // -------------------------------------------------------------------------
    task automatic apply_reset();
        rst = 1;
        wr  = 0;
        update = 0;
        inval = 0;
        wait_cycles(2);
        rst = 0;
        wait_cycles(1);
    endtask

    // -------------------------------------------------------------------------
    // Checker task
    // -------------------------------------------------------------------------
    task automatic check_outval(input logic [7:0] expected, input string msg);
        if (outval !== expected) begin
            $display("[FAIL] %s | time=%0t | outval=0x%02h expected=0x%02h", msg, $time, outval, expected);
            $fatal(1, "Check failed");
        end else begin
            $display("[PASS] %s | time=%0t | outval=0x%02h", msg, $time, outval);
        end
    endtask

    // -------------------------------------------------------------------------
    // Main stimulus
    // -------------------------------------------------------------------------
    initial begin
        logic [7:0] seq_vals [0:4];

        $display("=== tb_rdrop_dval started ===");
        $dumpfile("build/tb_rdrop_dval.vcd");
        $dumpvars(0, tb_rdrop_dval);

        // ---------------------------------------------------------------------
        // Test 1: Reset
        // ---------------------------------------------------------------------
        $display("\n--- Test 1: Reset ---");
        apply_reset();
        check_outval(8'h00, "After reset");

        // ---------------------------------------------------------------------
        // Test 2: Write only (wr=1, update=0) -> outval should not change
        // ---------------------------------------------------------------------
        $display("\n--- Test 2: Write only ---");
        inval = 8'hAA;
        wr = 1;
        @(posedge clk);
        wr = 0;
        check_outval(8'h00, "After wr=1 (val still 0)");

        inval = 8'hBB;
        wr = 1;
        @(posedge clk);
        wr = 0;
        check_outval(8'h00, "After second wr (val still 0)");

        // ---------------------------------------------------------------------
        // Test 3: Update only (wr=0, update=1) -> copies val_buff to val
        // ---------------------------------------------------------------------
        $display("\n--- Test 3: Update only ---");
        update = 1;
        @(posedge clk);
        update = 0;
        check_outval(8'hBB, "After update (val_buff=BB)");

        // ---------------------------------------------------------------------
        // Test 4: Simultaneous wr + update
        // ---------------------------------------------------------------------
        $display("\n--- Test 4: Simultaneous wr + update ---");
        inval = 8'hCC;
        wr = 1;
        update = 1;
        @(posedge clk);
        wr = 0;
        update = 0;
        // val_buff gets CC, val gets old val_buff (BB)
        check_outval(8'hBB, "After simultaneous wr+update (val=old val_buff=BB)");

        // Next update should bring CC to val
        update = 1;
        @(posedge clk);
        update = 0;
        check_outval(8'hCC, "After second update (val=CC)");

        // ---------------------------------------------------------------------
        // Test 5: Sequence of writes and updates
        // ---------------------------------------------------------------------
        $display("\n--- Test 5: Sequence ---");
        seq_vals[0] = 8'h11;
        seq_vals[1] = 8'h22;
        seq_vals[2] = 8'h33;
        seq_vals[3] = 8'h44;
        seq_vals[4] = 8'h55;

        for (int i = 0; i < 5; i++) begin
            inval = seq_vals[i];
            wr = 1;
            @(posedge clk);
            wr = 0;

            update = 1;
            @(posedge clk);
            update = 0;

            check_outval(seq_vals[i], "Sequence step");
        end

        // ---------------------------------------------------------------------
        // Test 6: Reset in middle of operation
        // ---------------------------------------------------------------------
        $display("\n--- Test 6: Reset during operation ---");
        inval = 8'hFF;
        wr = 1;
        @(posedge clk);
        wr = 0;

        update = 1;
        @(posedge clk);
        update = 0;
        check_outval(8'hFF, "Before reset");

        apply_reset();
        check_outval(8'h00, "After mid-operation reset");

        // ---------------------------------------------------------------------
        // Done
        // ---------------------------------------------------------------------
        $display("\n[PASS] ALL TESTS PASSED");
        $finish;
    end

    // -------------------------------------------------------------------------
    // Timeout watchdog
    // -------------------------------------------------------------------------
    initial begin
        #100000;
        $display("[ERROR] TIMEOUT: simulation took too long");
        $fatal(1, "Timeout");
    end

endmodule