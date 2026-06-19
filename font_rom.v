`timescale 1ns/1ps
module font_rom(
    input  wire [11:0] addr,
    output wire [7:0]  data
);
    (* ram_init_file = "tools/fontrom.mif" *)
    reg [7:0] mem [0:4095];
    integer i;

    initial begin
        for (i = 0; i < 4096; i = i + 1) begin
            mem[i] = 8'h00;
        end
        $readmemh("tools/fontrom.hex", mem);
    end

    assign data = mem[addr];
endmodule
