`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_reso_chain_qwen35_2b_2048 — тестбенч rdrop_reso_chain на реальных
// данных примера qwen3.5-2b-vec-2048 (8 слоёв, 64 ячейки).
// ===========================================================================
module tb_rdrop_reso_chain_qwen35_2b_2048;

    tb_rdrop_reso_chain_real_base #(
        .DUMPFILE ("build/tb_rdrop_reso_chain_qwen35_2b_2048.vcd"),
        .DATA_DIR ("examples/qwen3.5-2b-vec-2048/rdrop"),
        .LAYERS   (8),
        .CELLS    (64)
    ) u_base ();

endmodule
