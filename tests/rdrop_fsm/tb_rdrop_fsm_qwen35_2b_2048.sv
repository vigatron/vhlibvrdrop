`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_fsm_qwen35_2b_2048 — тестбенч для примера qwen3.5-2b-vec-2048.
//
// Ожидаемые значения (из docs/exampledump/qwen3.5-2b-vec-2048.md):
//   * layers          = 8
//   * total bytes     = 173
// ===========================================================================
module tb_rdrop_fsm_qwen35_2b_2048;

    tb_rdrop_fsm_base #(
        .DUMPFILE           ("build/tb_rdrop_fsm_qwen35_2b_2048.vcd"),
        .HEX_FILE           ("tmp/qwen35_2b_2048_rdrp_tbl.hex"),
        .EXPECTED_LAYERS    (8),
        .EXPECTED_TOTAL_BYTES(173)
    ) u_base ();

endmodule
