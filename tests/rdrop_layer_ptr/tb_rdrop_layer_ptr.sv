module tb_rdrop_layer_ptr;

    logic clk;
    logic rst;

    logic [9:0] inaddr;
    logic       set_addr_pre;
    logic       set_addr_meta;
    logic       set_addr_vals;
    logic       incptr_pre;
    logic       incptr_meta;
    logic       incptr_vals;

    logic [9:0] addr_pre;
    logic [9:0] addr_meta;
    logic [9:0] addr_vals;

    rdrop_layer_ptr dut (
        .clk           (clk),
        .rst           (rst),
        .inaddr        (inaddr),
        .set_addr_pre  (set_addr_pre),
        .set_addr_meta (set_addr_meta),
        .set_addr_vals (set_addr_vals),
        .incptr_pre    (incptr_pre),
        .incptr_meta   (incptr_meta),
        .incptr_vals   (incptr_vals),
        .addr_pre      (addr_pre),
        .addr_meta     (addr_meta),
        .addr_vals     (addr_vals)
    );

    always #5 clk = ~clk;

    task automatic check_outputs(input logic [9:0] exp_pre, input logic [9:0] exp_meta, input logic [9:0] exp_vals, input string test_name);
        @(negedge clk);  // Check at negedge after DUT posedge update
        if (addr_pre !== exp_pre || addr_meta !== exp_meta || addr_vals !== exp_vals) begin
            $display("FAIL: %s - pre=%h (exp %h), meta=%h (exp %h), vals=%h (exp %h)",
                     test_name, addr_pre, exp_pre, addr_meta, exp_meta, addr_vals, exp_vals);
            $fatal;
        end
        $display("[PASS] %s", test_name);
    endtask

    // Drive inputs at negedge to avoid race with DUT posedge sampling
    task automatic drive_and_wait(input logic [9:0] next_inaddr,
                                   input logic next_set_pre, input logic next_set_meta, input logic next_set_vals,
                                   input logic next_inc_pre, input logic next_inc_meta, input logic next_inc_vals);
        @(negedge clk);
        inaddr = next_inaddr;
        set_addr_pre = next_set_pre;
        set_addr_meta = next_set_meta;
        set_addr_vals = next_set_vals;
        incptr_pre = next_inc_pre;
        incptr_meta = next_inc_meta;
        incptr_vals = next_inc_vals;
        @(posedge clk);  // Wait for DUT to sample
    endtask

    initial begin
        $dumpfile("build/rdrop_layer_ptr_tb.vcd");
        $dumpvars(0, tb_rdrop_layer_ptr);

        clk = 0;
        rst = 1;
        inaddr = 10'd0;
        set_addr_pre = 0;
        set_addr_meta = 0;
        set_addr_vals = 0;
        incptr_pre = 0;
        incptr_meta = 0;
        incptr_vals = 0;

        repeat (2) @(posedge clk);
        rst = 0;
        @(posedge clk);

        // Test 1: Reset check
        check_outputs(10'd0, 10'd0, 10'd0, "Reset");

        // Test 2: set_addr_pre
        drive_and_wait(10'd291, 1, 0, 0, 0, 0, 0);
        set_addr_pre = 0;
        check_outputs(10'd291, 10'd0, 10'd0, "set_addr_pre");

        // Test 3: set_addr_meta
        drive_and_wait(10'd564, 0, 1, 0, 0, 0, 0);
        set_addr_meta = 0;
        check_outputs(10'd291, 10'd564, 10'd0, "set_addr_meta");

        // Test 4: set_addr_vals
        drive_and_wait(10'd837, 0, 0, 1, 0, 0, 0);
        set_addr_vals = 0;
        check_outputs(10'd291, 10'd564, 10'd837, "set_addr_vals");

        // Test 5: incptr_pre
        drive_and_wait(10'd0, 0, 0, 0, 1, 0, 0);
        incptr_pre = 0;
        check_outputs(10'd292, 10'd564, 10'd837, "incptr_pre");

        // Test 6: incptr_meta
        drive_and_wait(10'd0, 0, 0, 0, 0, 1, 0);
        incptr_meta = 0;
        check_outputs(10'd292, 10'd565, 10'd837, "incptr_meta");

        // Test 7: incptr_vals
        drive_and_wait(10'd0, 0, 0, 0, 0, 0, 1);
        incptr_vals = 0;
        check_outputs(10'd292, 10'd565, 10'd838, "incptr_vals");

        // Test 8: Priority - set_addr over incptr (same cycle)
        drive_and_wait(10'd0, 1, 0, 0, 1, 0, 0);  // inaddr=0 (0x400 truncates)
        set_addr_pre = 0;
        incptr_pre = 0;
        check_outputs(10'd0, 10'd565, 10'd838, "Priority set_addr over incptr");

        // Test 9: Multiple increments
        repeat (5) begin
            drive_and_wait(10'd0, 0, 0, 0, 1, 0, 0);
            incptr_pre = 0;
        end
        check_outputs(10'd5, 10'd565, 10'd838, "Multiple increments");

        // Test 10: Wrap-around (10-bit overflow)
        drive_and_wait(10'd1023, 1, 0, 0, 0, 0, 0);
        set_addr_pre = 0;
        drive_and_wait(10'd0, 0, 0, 0, 1, 0, 0);
        incptr_pre = 0;
        check_outputs(10'd0, 10'd565, 10'd838, "Wrap-around (1023 + 1 = 0)");

        // Test 11: Independence - simultaneous ops on different channels
        drive_and_wait(10'd273, 1, 0, 1, 0, 1, 0);
        set_addr_pre = 0;
        incptr_meta = 0;
        set_addr_vals = 0;
        check_outputs(10'd273, 10'd566, 10'd273, "Independence - simultaneous ops");

        // Test 12: Hold value when no enable
        drive_and_wait(10'd0, 0, 0, 0, 0, 0, 0);
        drive_and_wait(10'd0, 0, 0, 0, 0, 0, 0);
        check_outputs(10'd273, 10'd566, 10'd273, "Hold - values stable");

        // Test 13: Reset during operation
        @(negedge clk);
        rst = 1;
        @(posedge clk);  // First posedge with rst=1 - DUT resets
        @(negedge clk);
        rst = 0;
        @(posedge clk);  // Second posedge with rst=0 - normal operation
        check_outputs(10'd0, 10'd0, 10'd0, "Reset during operation");

        $display("\n[PASS] ALL TESTS PASSED");
        $finish;
    end

endmodule