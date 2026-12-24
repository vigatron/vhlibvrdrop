`timescale 1ns/1ps

// ===========================================================================
// tb_rdrop_reso — базовый тестбенч для rdrop_reso.
//
// Проверяет:
//   * формулу слоя: (byte >= layn) ? byte + vadd : byte
//   * граничные случаи byte < lay, byte == lay, byte > lay
//   * vadd = 0, 0xFF, переполнение 8-битного сложения
//   * сброс, удержание reso_out при reso_en = 0, latency 1 такт
//
// Стандарт: SystemVerilog-2012, компиляция через iverilog -g2012.
// ===========================================================================
module tb_rdrop_reso;

    reg         clk       = 1'b0;
    reg         rst       = 1'b1;
    reg  [3:0]  reso_layn = 4'd0;
    reg  [7:0]  reso_vadd = 8'd0;
    reg         reso_en   = 1'b0;
    reg  [7:0]  reso_byte = 8'd0;

    wire [7:0]  reso_out;

    rdrop_reso uut (
        .clk       (clk),
        .rst       (rst),
        .reso_layn (reso_layn),
        .reso_vadd (reso_vadd),
        .reso_en   (reso_en),
        .reso_byte (reso_byte),
        .reso_out  (reso_out)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        $dumpfile("build/tb_rdrop_reso.vcd");
        $dumpvars(0, tb_rdrop_reso);
    end

    // ------------------------------------------------------------------
    // Проверка одного значения (latency 1 такт)
    // ------------------------------------------------------------------
    task check_one;
        input [3:0] layn;
        input [7:0] vadd;
        input [7:0] din;
        reg   [7:0] exp;
        begin
            exp = (din >= {4'd0, layn}) ? (din + vadd) : din;

            @(posedge clk); #1;
            reso_layn = layn;
            reso_vadd = vadd;
            reso_en   = 1'b1;
            reso_byte = din;

            @(posedge clk); #1;
            if (reso_out !== exp) begin
                $display("[FAIL] layn=%0d vadd=%h din=%h: out=%h exp=%h",
                         layn, vadd, din, reso_out, exp);
                $fatal(1, "rdrop_reso: несовпадение результата");
            end
        end
    endtask

    integer li;
    integer vi;
    integer k;
    reg [7:0] b_lt;
    reg [7:0] b_eq;
    reg [7:0] b_gt;
    reg [7:0] vv;
    reg [7:0] saved_out;

    initial begin
        rst = 1'b1;
        repeat (5) @(negedge clk);
        rst = 1'b0;
        repeat (10) @(posedge clk);

        $display("[TB] Начало тестов rdrop_reso");

        // После сброса выход = 0
        #1;
        if (reso_out !== 8'h00) begin
            $display("[FAIL] после сброса reso_out=%h", reso_out);
            $fatal(1, "сброс не обнулил выход");
        end
        $display("[PASS] сброс: reso_out = 0");

        // Граничные значения по всем слоям 0..15 и vadd 0/1/3C/FF
        for (li = 0; li < 16; li = li + 1) begin
            b_eq = li[7:0];
            b_lt = (li == 0) ? 8'h00 : (li[7:0] - 8'd1);
            b_gt = (li == 15) ? 8'hFF : (li[7:0] + 8'd1);

            for (vi = 0; vi < 4; vi = vi + 1) begin
                case (vi)
                    0: vv = 8'h00;
                    1: vv = 8'h01;
                    2: vv = 8'h3C;
                    default: vv = 8'hFF;
                endcase

                check_one(li[3:0], vv, b_lt);
                check_one(li[3:0], vv, b_eq);
                check_one(li[3:0], vv, b_gt);
                check_one(li[3:0], vv, 8'hFF);
                check_one(li[3:0], vv, 8'h00);
            end
        end
        $display("[PASS] граничные случаи и переполнение (320 проверок)");

        // Удержание выхода при reso_en = 0
        saved_out = reso_out;
        reso_en   = 1'b0;
        reso_byte = 8'hAA;
        reso_vadd = 8'h55;
        reso_layn = 4'd0;
        for (k = 0; k < 3; k = k + 1) begin
            @(posedge clk); #1;
            if (reso_out !== saved_out) begin
                $display("[FAIL] удержание при en=0: out=%h exp=%h",
                         reso_out, saved_out);
                $fatal(1, "reso_out не удерживается при reso_en=0");
            end
        end
        $display("[PASS] удержание при reso_en = 0");

        // Сброс имеет приоритет над reso_en
        @(posedge clk); #1;
        rst       = 1'b1;
        reso_en   = 1'b1;
        reso_byte = 8'hFF;
        reso_layn = 4'd0;
        reso_vadd = 8'h01;
        @(posedge clk); #1;
        if (reso_out !== 8'h00) begin
            $display("[FAIL] сброс при en=1: out=%h", reso_out);
            $fatal(1, "сброс не имеет приоритета над reso_en");
        end
        rst     = 1'b0;
        reso_en = 1'b0;
        $display("[PASS] сброс имеет приоритет над reso_en");

        $display("[TB] Все тесты rdrop_reso пройдены");
        repeat (10) @(posedge clk);
        $finish;
    end

    initial begin
        #5000000;
        $display("[ERROR] Тестбенч таймаут (watchdog)!");
        $finish;
    end

endmodule
