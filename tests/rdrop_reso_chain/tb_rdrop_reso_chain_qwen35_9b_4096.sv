`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_reso_chain_qwen35_9b_4096 — тестбенч rdrop_reso_chain на реальных
// данных примера qwen3.5-9b-vec-4096 (8 слоёв, 128 ячеек).
// ===========================================================================
module tb_rdrop_reso_chain_qwen35_9b_4096;

    tb_rdrop_reso_chain_real_base #(
        .DUMPFILE ("build/tb_rdrop_reso_chain_qwen35_9b_4096.vcd"),
        .DATA_DIR ("examples/qwen3.5-9b-vec-4096/rdrop"),
        .LAYERS   (8),
        .CELLS    (128)
    ) u_base ();

endmodule
