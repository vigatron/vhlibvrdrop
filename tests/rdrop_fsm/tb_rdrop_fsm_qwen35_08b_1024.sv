`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_fsm_qwen35_08b_1024 — тестбенч для примера qwen3.5-0.8b-vec-1024.
// Регрессионный тест (базовый tb_rdrop_fsm.sv оставлен без изменений).
//
// Ожидаемые значения (из docs/exampledump/qwen3.5-0.8b-vec-1024.md):
//   * layers          = 4
//   * total bytes     = 77
// ===========================================================================
module tb_rdrop_fsm_qwen35_08b_1024;

    tb_rdrop_fsm_base #(
        .DUMPFILE           ("build/tb_rdrop_fsm_qwen35_08b_1024.vcd"),
        .HEX_FILE           ("tmp/qwen35_08b_1024_rdrp_tbl.hex"),
        .EXPECTED_LAYERS    (4),
        .EXPECTED_TOTAL_BYTES(77)
    ) u_base ();

endmodule
