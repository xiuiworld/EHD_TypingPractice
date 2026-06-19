`timescale 1ns/1ps
module vga_text_renderer(
    input  wire       clk,
    input  wire       rst_n,
    input  wire [9:0] px_in,
    input  wire [9:0] py_in,
    input  wire       hsync_in,
    input  wire       vsync_in,
    input  wire       video_on_in,
    input  wire [7:0] cell_char,
    input  wire [3:0] fg_r,
    input  wire [3:0] fg_g,
    input  wire [3:0] fg_b,
    output wire [3:0] r,
    output wire [3:0] g,
    output wire [3:0] b,
    output wire       hsync_out,
    output wire       vsync_out
);
    reg       hsync_d1, hsync_d2;
    reg       vsync_d1, vsync_d2;
    reg       video_d1, video_d2;
    reg [7:0] char_d1, char_d2;
    reg [3:0] fg_r_d1, fg_r_d2;
    reg [3:0] fg_g_d1, fg_g_d2;
    reg [3:0] fg_b_d1, fg_b_d2;
    reg [3:0] rowbit_d1, rowbit_d2;
    reg [2:0] colbit_d1, colbit_d2;

    wire [11:0] font_addr = {char_d2, rowbit_d2};
    wire [7:0]  font_row;
    wire        pix_on;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            hsync_d1 <= 1'b0; hsync_d2 <= 1'b0;
            vsync_d1 <= 1'b0; vsync_d2 <= 1'b0;
            video_d1 <= 1'b0; video_d2 <= 1'b0;
            char_d1 <= 8'd0; char_d2 <= 8'd0;
            fg_r_d1 <= 4'd0; fg_r_d2 <= 4'd0;
            fg_g_d1 <= 4'd0; fg_g_d2 <= 4'd0;
            fg_b_d1 <= 4'd0; fg_b_d2 <= 4'd0;
            rowbit_d1 <= 4'd0; rowbit_d2 <= 4'd0;
            colbit_d1 <= 3'd0; colbit_d2 <= 3'd0;
        end else begin
            hsync_d1 <= hsync_in;
            vsync_d1 <= vsync_in;
            video_d1 <= video_on_in;
            char_d1 <= cell_char;
            fg_r_d1 <= fg_r;
            fg_g_d1 <= fg_g;
            fg_b_d1 <= fg_b;
            rowbit_d1 <= py_in[3:0];
            colbit_d1 <= px_in[2:0];

            hsync_d2 <= hsync_d1;
            vsync_d2 <= vsync_d1;
            video_d2 <= video_d1;
            char_d2 <= char_d1;
            fg_r_d2 <= fg_r_d1;
            fg_g_d2 <= fg_g_d1;
            fg_b_d2 <= fg_b_d1;
            rowbit_d2 <= rowbit_d1;
            colbit_d2 <= colbit_d1;
        end
    end

    font_rom u_font(
        .addr(font_addr),
        .data(font_row)
    );

    assign pix_on = video_d2 && font_row[7 - colbit_d2];
    assign r = pix_on ? fg_r_d2 : 4'h0;
    assign g = pix_on ? fg_g_d2 : 4'h0;
    assign b = pix_on ? fg_b_d2 : 4'h0;
    assign hsync_out = hsync_d2;
    assign vsync_out = vsync_d2;
endmodule
