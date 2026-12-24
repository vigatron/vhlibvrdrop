`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_reso_chain_qwen35_08b_1024 — тестбенч rdrop_reso_chain на реальных
// данных примера qwen3.5-0.8b-vec-1024 (4 слоя, 32 ячейки).
// ===========================================================================
module tb_rdrop_reso_chain_qwen35_08b_1024;

    tb_rdrop_reso_chain_real_base #(
        .DUMPFILE ("build/tb_rdrop_reso_chain_qwen35_08b_1024.vcd"),
        .DATA_DIR ("examples/qwen3.5-0.8b-vec-1024/rdrop"),
        .LAYERS   (4),
        .CELLS    (32)
    ) u_base ();

endmodule
