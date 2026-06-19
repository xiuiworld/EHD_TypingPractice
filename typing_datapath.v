`timescale 1ns/1ps
module typing_datapath #(
    parameter integer RAM_DEPTH = 80
)(
    input  wire         clk,
    input  wire         rst_n,
    input  wire         clear_session,
    input  wire         play_active,
    input  wire         second_tick,
    input  wire [15:0]  session_seconds,
    input  wire [7:0]   target_char,
    input  wire [15:0]  target_len,
    input  wire         input_valid,
    input  wire         input_backspace,
    input  wire [7:0]   input_ascii,
    output reg  [15:0]  cursor,
    output reg  [15:0]  correct_count,
    output reg  [15:0]  typed_chars,
    output reg  [15:0]  time_left,
    output reg  [15:0]  time_elapsed,
    input  wire [15:0]  vga_rd_addr,
    output wire [7:0]   vga_rd_data,
    output wire         vga_rd_match,
    output wire         vga_rd_typed
);
    reg [7:0] user_ram[0:RAM_DEPTH-1];
    reg       match_flag[0:RAM_DEPTH-1];
    integer i;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cursor <= 16'd0;
            correct_count <= 16'd0;
            typed_chars <= 16'd0;
            time_left <= 16'd180;
            time_elapsed <= 16'd0;
            for (i = 0; i < RAM_DEPTH; i = i + 1) begin
                user_ram[i] <= 8'd32;
                match_flag[i] <= 1'b0;
            end
        end else begin
            cursor <= cursor;
            correct_count <= correct_count;
            typed_chars <= typed_chars;
            time_left <= time_left;
            time_elapsed <= time_elapsed;

            if (clear_session) begin
                cursor <= 16'd0;
                correct_count <= 16'd0;
                typed_chars <= 16'd0;
                time_left <= session_seconds;
                time_elapsed <= 16'd0;
                for (i = 0; i < RAM_DEPTH; i = i + 1) begin
                    user_ram[i] <= 8'd32;
                    match_flag[i] <= 1'b0;
                end
            end else if (play_active) begin
                if (second_tick) begin
                    if (time_left != 16'd0) time_left <= time_left - 16'd1;
                    if (time_left != 16'd0) time_elapsed <= time_elapsed + 16'd1;
                end

                if (input_backspace && (cursor != 16'd0)) begin
                    if (match_flag[cursor - 16'd1]) correct_count <= correct_count - 16'd1;
                    match_flag[cursor - 16'd1] <= 1'b0;
                    user_ram[cursor - 16'd1] <= 8'd32;
                    cursor <= cursor - 16'd1;
                    if (typed_chars != 16'd0) typed_chars <= typed_chars - 16'd1;
                end else if (input_valid && (cursor < RAM_DEPTH[15:0])) begin
                    user_ram[cursor] <= input_ascii;
                    typed_chars <= typed_chars + 16'd1;
                    if (cursor < target_len) begin
                        correct_count <= correct_count
                            - (match_flag[cursor] ? 16'd1 : 16'd0)
                            + (input_ascii == target_char ? 16'd1 : 16'd0);
                        match_flag[cursor] <= (input_ascii == target_char);
                    end
                    cursor <= cursor + 16'd1;
                end
            end
        end
    end

    assign vga_rd_data  = (vga_rd_addr < RAM_DEPTH) ? user_ram[vga_rd_addr] : 8'h20;
    assign vga_rd_match = (vga_rd_addr < RAM_DEPTH) ? match_flag[vga_rd_addr] : 1'b0;
    assign vga_rd_typed = (vga_rd_addr < RAM_DEPTH) && (vga_rd_addr < cursor);
endmodule
