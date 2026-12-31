`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_top_qwen35_9b_4096 — тестбенч для примера qwen3.5-9b-vec-4096.
// Проверяет полный цикл: загрузка таблицы -> FSM -> upval на лету -> rdrop_reso_chain.
//
// Ожидаемые значения:
//   * bsize = 9 (1K блок) или 10 (2K)
// ===========================================================================
module tb_rdrop_top_qwen35_9b_4096;

    tb_rdrop_top_base #(
        .DUMPFILE      ("build/tb_rdrop_top_qwen35_9b_4096.vcd"),
        .TBL_BIN_FILE  ("examples/qwen3.5-9b-vec-4096/rdrop/rdrp_tbl.bin"),
        .OUT_BIN_FILE  ("examples/qwen3.5-9b-vec-4096/rdrop/rdrp_out.bin"),
        .SRC_BIN_FILE  ("examples/qwen3.5-9b-vec-4096/rdrop/rdrp_src.bin"),
        .BSIZE_VAL     (4'd9),  // 1K блок (или 10=2K), 8 активных слоёв (0..7)
        .MAX_TBL_BYTES (1024),
        .TIMEOUT_CYCLES(150000)
    ) u_base ();

endmodule