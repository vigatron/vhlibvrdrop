`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_fsm_qwen35_4b_2560 — тестбенч для примера qwen3.5-4b-vec-2560.
//
// Ожидаемые значения (из docs/exampledump/qwen3.5-4b-vec-2560.md):
//   * layers          = 4
//   * total bytes     = 161
// ===========================================================================
module tb_rdrop_fsm_qwen35_4b_2560;

    tb_rdrop_fsm_base #(
        .DUMPFILE           ("build/tb_rdrop_fsm_qwen35_4b_2560.vcd"),
        .HEX_FILE           ("tmp/qwen35_4b_2560_rdrp_tbl.hex"),
        .EXPECTED_LAYERS    (4),
        .EXPECTED_TOTAL_BYTES(161)
    ) u_base ();

endmodule
