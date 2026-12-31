`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_top_qwen35_08b_1024 — тестбенч для примера qwen3.5-0.8b-vec-1024.
// Проверяет полный цикл: загрузка таблицы -> FSM -> upval на лету -> rdrop_reso_chain.
//
// Ожидаемые значения:
//   * bsize = 7 (256 байт блок)
//   * tbl_size = 77 байт (из rdrp_tbl.bin)
// ===========================================================================
module tb_rdrop_top_qwen35_08b_1024;

    tb_rdrop_top_base #(
        .DUMPFILE      ("build/tb_rdrop_top_qwen35_08b_1024.vcd"),
        .TBL_BIN_FILE  ("examples/qwen3.5-0.8b-vec-1024/rdrop/rdrp_tbl.bin"),
        .OUT_BIN_FILE  ("examples/qwen3.5-0.8b-vec-1024/rdrop/rdrp_out.bin"),
        .SRC_BIN_FILE  ("examples/qwen3.5-0.8b-vec-1024/rdrop/rdrp_src.bin"),
        .BSIZE_VAL     (4'd7),  // 256 байт блок, 4 активных слоёв (0..3)
        .MAX_TBL_BYTES (1024),
        .TIMEOUT_CYCLES(50000)
    ) u_base ();

endmodule