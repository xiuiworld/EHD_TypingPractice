`timescale 1ns/1ps
module de2_typing_system_top(
    input  wire        CLOCK_50,
    input  wire        KEY3,
    input  wire        PS2_CLK,
    input  wire        PS2_DAT,
    output wire        LCD_BLON,
    output wire [7:0]  LCD_DATA,
    output wire        LCD_EN,
    output wire        LCD_ON,
    output wire        LCD_RS,
    output wire        LCD_RW,
    output wire [7:0]  VGA_B,
    output wire        VGA_BLANK_N,
    output wire        VGA_CLK,
    output wire [7:0]  VGA_G,
    output wire        VGA_HS,
    output wire [7:0]  VGA_R,
    output wire        VGA_SYNC_N,
    output wire        VGA_VS,
    output wire [6:0]  HEX0,
    output wire [6:0]  HEX1,
    output wire [6:0]  HEX2,
    output wire [6:0]  HEX3,
    output wire [6:0]  HEX4,
    output wire [6:0]  HEX5
);
    wire [7:0] seg_data;
    wire [5:0] seg_sel;
    wire [7:0] lcd_data;
    wire       lcd_rs;
    wire       lcd_rw;
    wire       lcd_en;
    wire       vga_hsync;
    wire       vga_vsync;
    wire       vga_video_on;
    wire       vga_clk;
    wire [3:0] vga_r4;
    wire [3:0] vga_g4;
    wire [3:0] vga_b4;

    // VGA timing compatibility switch for monitor setup:
    // - USE_COMPOSITE_SYNC = 1 : use hsync&vsync on VGA_SYNC_N
    // - USE_COMPOSITE_SYNC = 0 : use separate HSYNC/VSYNC (SYNC_N held high)
    localparam USE_COMPOSITE_SYNC = 1'b0;

    top_typing_system u_top (
        .clk_50mhz(CLOCK_50),
        .rst_n(KEY3),
        .ps2_clk(PS2_CLK),
        .ps2_data(PS2_DAT),
        .vga_hsync(vga_hsync),
        .vga_vsync(vga_vsync),
        .vga_clk(vga_clk),
        .vga_video_on(vga_video_on),
        .vga_r(vga_r4),
        .vga_g(vga_g4),
        .vga_b(vga_b4),
        .lcd_data(lcd_data),
        .lcd_rs(lcd_rs),
        .lcd_rw(lcd_rw),
        .lcd_en(lcd_en),
        .seg_data(seg_data),
        .seg_sel(seg_sel)
    );

    assign VGA_HS = vga_hsync;
    assign VGA_VS = vga_vsync;
    assign VGA_R  = {vga_r4, vga_r4};
    assign VGA_G  = {vga_g4, vga_g4};
    assign VGA_B  = {vga_b4, vga_b4};

    assign LCD_DATA = lcd_data;
    assign LCD_RS   = lcd_rs;
    assign LCD_RW   = lcd_rw;
    assign LCD_EN   = lcd_en;
    assign LCD_ON   = 1'b1;
    assign LCD_BLON = 1'b1;

    assign VGA_BLANK_N = 1'b1;
    assign VGA_SYNC_N  = USE_COMPOSITE_SYNC ? (vga_hsync & vga_vsync) : 1'b1;
    assign VGA_CLK     = vga_clk;

    // Route six digits from custom mux output.
    reg [6:0] hex0_reg;
    reg [6:0] hex1_reg;
    reg [6:0] hex2_reg;
    reg [6:0] hex3_reg;
    reg [6:0] hex4_reg;
    reg [6:0] hex5_reg;
    assign HEX0 = hex0_reg;
    assign HEX1 = hex1_reg;
    assign HEX2 = hex2_reg;
    assign HEX3 = hex3_reg;
    assign HEX4 = hex4_reg;
    assign HEX5 = hex5_reg;

    always @(*) begin
        hex0_reg = 7'h7F;
        hex1_reg = 7'h7F;
        hex2_reg = 7'h7F;
        hex3_reg = 7'h7F;
        hex4_reg = 7'h7F;
        hex5_reg = 7'h7F;
        case (seg_sel)
            6'b111110: hex0_reg = seg_data[6:0];
            6'b111101: hex1_reg = seg_data[6:0];
            6'b111011: hex2_reg = seg_data[6:0];
            6'b110111: hex3_reg = seg_data[6:0];
            6'b101111: hex4_reg = seg_data[6:0];
            6'b011111: hex5_reg = seg_data[6:0];
            default: begin
                hex0_reg = 7'h7F;
                hex1_reg = 7'h7F;
                hex2_reg = 7'h7F;
                hex3_reg = 7'h7F;
                hex4_reg = 7'h7F;
                hex5_reg = 7'h7F;
            end
        endcase
    end

endmodule
