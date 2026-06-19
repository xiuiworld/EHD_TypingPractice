`timescale 1ns/1ps
module target_rom #(
    parameter integer TEXT_LEN = 3000
)(
    input  wire [15:0] addr,
    output wire [7:0]  ascii
);
    (* ram_init_file = "tools/story_text.mif" *)
    reg [7:0] mem [0:TEXT_LEN-1];
    integer i;

    initial begin
        for (i = 0; i < TEXT_LEN; i = i + 1) begin
            mem[i] = 8'h20;
        end
    end

`ifndef SYNTHESIS
    initial begin
        $readmemh("tools/story_text.hex", mem);
    end
`endif

    assign ascii = (addr < TEXT_LEN[15:0]) ? mem[addr] : 8'h20;
endmodule
