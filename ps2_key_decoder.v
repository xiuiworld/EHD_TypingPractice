`timescale 1ns/1ps
module ps2_key_decoder(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       scan_valid,
    input  wire [7:0] scan_code,
    output reg        ascii_valid,
    output reg [7:0]  ascii,
    output reg        backspace,
    output reg        enter,
    output reg        esc,
    output wire       shift_state
);
    localparam BREAK = 8'hF0;
    localparam SHIFT1 = 8'h12;
    localparam SHIFT2 = 8'h59;
    localparam ENTER = 8'h5A;
    localparam ESC   = 8'h76;
    localparam BS    = 8'h66;
    localparam EXT0  = 8'hE0;

    reg shift_latched;
    reg break_hold;
    reg ext_hold;
    reg scan_valid_d;
    reg [7:0] prev_scan_code;

    wire [7:0] decoded;
    wire is_shift_key;
    wire is_break;
    wire scan_event;

    assign is_shift_key = (scan_code == SHIFT1) || (scan_code == SHIFT2);
    assign is_break     = (scan_code == BREAK);
    assign shift_state  = shift_latched;
    assign scan_event   = scan_valid & (~scan_valid_d || (scan_code != prev_scan_code));

    scan_to_ascii_lut u_scan(
        .scan(scan_code),
        .shift(shift_state),
        .ascii(decoded)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ascii_valid <= 1'b0;
            ascii <= 8'h00;
            backspace <= 1'b0;
            enter <= 1'b0;
            esc <= 1'b0;
            shift_latched <= 1'b0;
            break_hold <= 1'b0;
            ext_hold <= 1'b0;
            scan_valid_d <= 1'b0;
            prev_scan_code <= 8'h00;
        end else begin
            scan_valid_d <= scan_valid;
            prev_scan_code <= scan_code;
            ascii_valid <= 1'b0;
            ascii <= 8'h00;
            backspace <= 1'b0;
            enter <= 1'b0;
            esc <= 1'b0;

            if (scan_event) begin
                if (break_hold) begin
                    if (is_shift_key)
                        shift_latched <= 1'b0;
                    break_hold <= 1'b0;
                end
                else if (ext_hold) begin
                    if (is_break) break_hold <= 1'b1;
                    ext_hold <= 1'b0;
                end
                else if (is_break) begin
                    break_hold <= 1'b1;
                end
                else if (scan_code == EXT0) begin
                    ext_hold <= 1'b1;
                end
                else if (is_shift_key) begin
                    shift_latched <= 1'b1;
                end
                else if (scan_code == BS) begin
                    backspace <= 1'b1;
                end
                else if (scan_code == ENTER) begin
                    enter <= 1'b1;
                end
                else if (scan_code == ESC) begin
                    esc <= 1'b1;
                end
                else if (decoded != 8'h00) begin
                    ascii_valid <= 1'b1;
                    ascii <= decoded;
                end
            end
        end
    end
endmodule
