`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_top_qwen35_4b_2560 — тестбенч для примера qwen3.5-4b-vec-2560.
// Проверяет полный цикл: загрузка таблицы -> FSM -> upval на лету -> rdrop_reso_chain.
//
// Ожидаемые значения:
//   * bsize = 8 (512 байт блок) или 9 (1K)
// ===========================================================================
module tb_rdrop_top_qwen35_4b_2560;

    tb_rdrop_top_base #(
        .DUMPFILE      ("build/tb_rdrop_top_qwen35_4b_2560.vcd"),
        .TBL_BIN_FILE  ("examples/qwen3.5-4b-vec-2560/rdrop/rdrp_tbl.bin"),
        .OUT_BIN_FILE  ("examples/qwen3.5-4b-vec-2560/rdrop/rdrp_out.bin"),
        .SRC_BIN_FILE  ("examples/qwen3.5-4b-vec-2560/rdrop/rdrp_src.bin"),
        .BSIZE_VAL     (4'd8),  // 512 байт блок (или 9=1K), 4 активных слоёв (0..3)
        .MAX_TBL_BYTES (1024),
        .TIMEOUT_CYCLES(100000)
    ) u_base ();

endmodule