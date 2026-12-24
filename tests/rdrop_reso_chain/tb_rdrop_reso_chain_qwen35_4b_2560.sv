`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_reso_chain_qwen35_4b_2560 — тестбенч rdrop_reso_chain на реальных
// данных примера qwen3.5-4b-vec-2560 (4 слоя, 80 ячеек).
// ===========================================================================
module tb_rdrop_reso_chain_qwen35_4b_2560;

    tb_rdrop_reso_chain_real_base #(
        .DUMPFILE ("build/tb_rdrop_reso_chain_qwen35_4b_2560.vcd"),
        .DATA_DIR ("examples/qwen3.5-4b-vec-2560/rdrop"),
        .LAYERS   (4),
        .CELLS    (80)
    ) u_base ();

endmodule
