`timescale 1ns/1ps
module seg_controller(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       show,
    input  wire [15:0] seconds,
    output reg [7:0]  seg_data,
    output reg [5:0]  seg_sel
);
    function automatic [6:0] seg_code(input [3:0] v);
        case (v)
            4'h0: seg_code = 7'b0111111;
            4'h1: seg_code = 7'b0000110;
            4'h2: seg_code = 7'b1011011;
            4'h3: seg_code = 7'b1001111;
            4'h4: seg_code = 7'b1100110;
            4'h5: seg_code = 7'b1101101;
            4'h6: seg_code = 7'b1111101;
            4'h7: seg_code = 7'b0000111;
            4'h8: seg_code = 7'b1111111;
            4'h9: seg_code = 7'b1101111;
            default: seg_code = 7'b0000000;
        endcase
    endfunction

    reg [2:0] scan_id;
    reg [23:0] div;
    wire [15:0] sec_d0_full = seconds % 16'd10;
    wire [15:0] sec_d1_full = (seconds / 16'd10) % 16'd10;
    wire [15:0] sec_d2_full = (seconds / 16'd100) % 16'd10;
    wire [15:0] sec_d3_full = (seconds / 16'd1000) % 16'd10;
    wire [3:0] sec_d0 = sec_d0_full[3:0];
    wire [3:0] sec_d1 = sec_d1_full[3:0];
    wire [3:0] sec_d2 = sec_d2_full[3:0];
    wire [3:0] sec_d3 = sec_d3_full[3:0];
    reg  [3:0] cur_digit;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            div <= 24'd0;
            scan_id <= 3'd0;
        end else begin
            if (div == 24'd0) begin
                div <= 24'd50_000;
                if (scan_id == 3'd3) scan_id <= 3'd0;
                else scan_id <= scan_id + 3'd1;
            end else div <= div - 24'd1;
        end
    end

    always @(*) begin
        cur_digit = 4'd0;
        if (!show) begin
            seg_data = 8'hFF;
            seg_sel  = 6'b111111;
        end else begin
            case (scan_id)
                3'd0: seg_sel = 6'b111110; // HEX0: seconds ones
                3'd1: seg_sel = 6'b111101; // HEX1: seconds tens
                3'd2: seg_sel = 6'b111011; // HEX2: seconds hundreds
                3'd3: seg_sel = 6'b110111; // HEX3: seconds thousands
                default: seg_sel = 6'b111111;
            endcase
            case (scan_id)
                3'd0: cur_digit = sec_d0;
                3'd1: cur_digit = sec_d1;
                3'd2: cur_digit = sec_d2;
                3'd3: cur_digit = sec_d3;
                default: cur_digit = 4'd0;
            endcase
            seg_data = {1'b1, ~seg_code(cur_digit)};
        end
    end
endmodule
