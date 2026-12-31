`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_top_qwen35_2b_2048 — тестбенч для примера qwen3.5-2b-vec-2048.
// Проверяет полный цикл: загрузка таблицы -> FSM -> upval на лету -> rdrop_reso_chain.
//
// Ожидаемые значения:
//   * bsize = 8 (512 байт блок)
// ===========================================================================
module tb_rdrop_top_qwen35_2b_2048;

    tb_rdrop_top_base #(
        .DUMPFILE      ("build/tb_rdrop_top_qwen35_2b_2048.vcd"),
        .TBL_BIN_FILE  ("examples/qwen3.5-2b-vec-2048/rdrop/rdrp_tbl.bin"),
        .OUT_BIN_FILE  ("examples/qwen3.5-2b-vec-2048/rdrop/rdrp_out.bin"),
        .SRC_BIN_FILE  ("examples/qwen3.5-2b-vec-2048/rdrop/rdrp_src.bin"),
        .BSIZE_VAL     (4'd8),  // 512 байт блок, 8 активных слоёв (0..7)
        .MAX_TBL_BYTES (1024),
        .TIMEOUT_CYCLES(100000)
    ) u_base ();

endmodule