`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_fsm_qwen35_9b_4096 — тестбенч для примера qwen3.5-9b-vec-4096.
//
// Ожидаемые значения (из docs/exampledump/qwen3.5-9b-vec-4096.md):
//   * layers          = 8
//   * total bytes     = 286
// ===========================================================================
module tb_rdrop_fsm_qwen35_9b_4096;

    tb_rdrop_fsm_base #(
        .DUMPFILE           ("build/tb_rdrop_fsm_qwen35_9b_4096.vcd"),
        .HEX_FILE           ("tmp/qwen35_9b_4096_rdrp_tbl.hex"),
        .EXPECTED_LAYERS    (8),
        .EXPECTED_TOTAL_BYTES(286)
    ) u_base ();

endmodule
