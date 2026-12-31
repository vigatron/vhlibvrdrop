module rdrop_layer_ptr (
    input  wire         clk,
    input  wire         rst,

    input  wire [9:0]   inaddr,
    input  wire         set_addr_pre,
    input  wire         set_addr_meta,
    input  wire         set_addr_vals,
    input  wire         incptr_pre,
    input  wire         incptr_meta,
    input  wire         incptr_vals,

    output wire [9:0]   addr_pre,
    output wire [9:0]   addr_meta,
    output wire [9:0]   addr_vals
);

    reg [9:0] mem_ptr_pre;
    reg [9:0] mem_ptr_meta;
    reg [9:0] mem_ptr_vals;

    assign addr_pre  = mem_ptr_pre;
    assign addr_meta = mem_ptr_meta;
    assign addr_vals = mem_ptr_vals;

    always @(posedge clk) begin
        if (rst) begin
            mem_ptr_pre  <= 10'd0;
            mem_ptr_meta <= 10'd0;
            mem_ptr_vals <= 10'd0;
        end else begin
            if (set_addr_pre)
                mem_ptr_pre <= inaddr;
            else if (incptr_pre)
                mem_ptr_pre <= mem_ptr_pre + 10'd1;

            if (set_addr_meta)
                mem_ptr_meta <= inaddr;
            else if (incptr_meta)
                mem_ptr_meta <= mem_ptr_meta + 10'd1;

            if (set_addr_vals)
                mem_ptr_vals <= inaddr;
            else if (incptr_vals)
                mem_ptr_vals <= mem_ptr_vals + 10'd1;
        end
    end

endmodule