`timescale 1ns/1ps
module vga_sync_gen(
    input  wire       clk_25,
    input  wire       rst_n,
    output wire [9:0] px,
    output wire [9:0] py,
    output reg        hsync,
    output reg        vsync,
    output wire       video_on
);
    localparam integer HD = 640;
    localparam integer HB = 16;
    localparam integer HR = 96;
    localparam integer HF = 48;
    localparam integer VD = 480;
    localparam integer VB = 10;
    localparam integer VR = 2;
    localparam integer VF = 33;
    localparam integer HSIZE = HD + HB + HR + HF;
    localparam integer VSIZE = VD + VB + VR + VF;
    localparam integer HS_B = HD + HB;
    localparam integer HS_E = HD + HB + HR;
    localparam integer VS_B = VD + VB;
    localparam integer VS_E = VD + VB + VR;

    reg [9:0] hcnt;
    reg [9:0] vcnt;

    always @(posedge clk_25 or negedge rst_n) begin
        if (!rst_n) hcnt <= 10'd0;
        else if (hcnt == HSIZE-1) hcnt <= 10'd0;
        else hcnt <= hcnt + 10'd1;
    end

    always @(posedge clk_25 or negedge rst_n) begin
        if (!rst_n) vcnt <= 10'd0;
        else if (hcnt == HSIZE-1) begin
            if (vcnt == VSIZE-1) vcnt <= 10'd0;
            else vcnt <= vcnt + 10'd1;
        end
    end

    always @(posedge clk_25 or negedge rst_n) begin
        if (!rst_n) hsync <= 1'b1;
        else if (hcnt == HS_B-1) hsync <= 1'b0;
        else if (hcnt == HS_E-1) hsync <= 1'b1;
    end

    always @(posedge clk_25 or negedge rst_n) begin
        if (!rst_n) vsync <= 1'b1;
        else if (vcnt == VS_B-1) vsync <= 1'b0;
        else if (vcnt == VS_E-1) vsync <= 1'b1;
    end

    assign px = hcnt;
    assign py = vcnt;
    assign video_on = (hcnt < HD) && (vcnt < VD);
endmodule
