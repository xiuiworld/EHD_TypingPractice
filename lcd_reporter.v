`timescale 1ns/1ps
module lcd_reporter(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       start_report,
    input  wire [1:0] report_mode,
    input  wire [15:0] wpm,
    input  wire [7:0]  acc,
    output reg        start,
    output wire       rs,
    output wire [7:0] data,
    input  wire       done
);
    localparam [1:0] MODE_BOOT = 2'b01;
    localparam integer STEP_MAX_METRICS = 22;
    localparam integer STEP_MAX_BOOT = 23;
    reg [5:0] step;
    reg running;
    reg [5:0] step_limit;

    wire [15:0] w0_full = (wpm / 16'd1000) % 16'd10;
    wire [15:0] w1_full = (wpm / 16'd100) % 16'd10;
    wire [15:0] w2_full = (wpm / 16'd10) % 16'd10;
    wire [15:0] w3_full = wpm % 16'd10;
    wire [15:0] a0_full = (acc / 16'd100) % 16'd10;
    wire [15:0] a1_full = (acc / 16'd10) % 16'd10;
    wire [15:0] a2_full = acc % 16'd10;

    wire [3:0] w0 = w0_full[3:0];
    wire [3:0] w1 = w1_full[3:0];
    wire [3:0] w2 = w2_full[3:0];
    wire [3:0] w3 = w3_full[3:0];
    wire [3:0] a0 = a0_full[3:0];
    wire [3:0] a1 = a1_full[3:0];
    wire [3:0] a2 = a2_full[3:0];

    reg rs_n;
    reg [7:0] data_n;

    function automatic [7:0] d2a(input [3:0] d); d2a = d + 8'd48; endfunction

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            start <= 1'b0;
            running <= 1'b0;
            step <= 6'd0;
            step_limit <= STEP_MAX_METRICS[5:0];
        end else begin
            start <= 1'b0;
            if (start_report && !running) begin
                running <= 1'b1;
                step <= 6'd0;
                step_limit <= (report_mode == MODE_BOOT) ? STEP_MAX_BOOT[5:0] : STEP_MAX_METRICS[5:0];
                start <= 1'b1;
            end else if (running && done) begin
                if (step == step_limit - 1) begin
                    running <= 1'b0;
                end else begin
                    step <= step + 6'd1;
                    start <= 1'b1;
                end
            end
        end
    end

    always @(*) begin
        rs_n = 1'b0;
        data_n = 8'd32;
        case (report_mode)
            MODE_BOOT: begin
                case (step)
                    0:  data_n = 8'h38;
                    1:  data_n = 8'h0C;
                    2:  data_n = 8'h01;
                    3:  data_n = 8'h80;
                    4:  begin rs_n = 1'b1; data_n = "R"; end
                    5:  begin rs_n = 1'b1; data_n = "E"; end
                    6:  begin rs_n = 1'b1; data_n = "A"; end
                    7:  begin rs_n = 1'b1; data_n = "D"; end
                    8:  begin rs_n = 1'b1; data_n = "Y"; end
                    9:  begin rs_n = 1'b1; data_n = " "; end
                    10: begin rs_n = 1'b1; data_n = "P"; end
                    11: begin rs_n = 1'b1; data_n = "R"; end
                    12: begin rs_n = 1'b1; data_n = "E"; end
                    13: begin rs_n = 1'b1; data_n = "S"; end
                    14: begin rs_n = 1'b1; data_n = "S"; end
                    15: begin rs_n = 1'b0; data_n = 8'hC0; end
                    16: begin rs_n = 1'b1; data_n = "E"; end
                    17: begin rs_n = 1'b1; data_n = "N"; end
                    18: begin rs_n = 1'b1; data_n = "T"; end
                    19: begin rs_n = 1'b1; data_n = "E"; end
                    20: begin rs_n = 1'b1; data_n = "R"; end
                    21: begin rs_n = 1'b1; data_n = " "; end
                    22: begin rs_n = 1'b1; data_n = " "; end
                    default: begin rs_n = 1'b1; data_n = 8'd32; end
                endcase
            end
            default: begin
                case (step)
                    0:  data_n = 8'h38;
                    1:  data_n = 8'h0C;
                    2:  data_n = 8'h01;
                    3:  data_n = 8'h80;
                    4:  begin rs_n = 1'b1; data_n = "W"; end
                    5:  begin rs_n = 1'b1; data_n = "P"; end
                    6:  begin rs_n = 1'b1; data_n = "M"; end
                    7:  begin rs_n = 1'b1; data_n = ":"; end
                    8:  begin rs_n = 1'b1; data_n = d2a(w0); end
                    9:  begin rs_n = 1'b1; data_n = d2a(w1); end
                    10: begin rs_n = 1'b1; data_n = d2a(w2); end
                    11: begin rs_n = 1'b1; data_n = d2a(w3); end
                    12: begin rs_n = 1'b1; data_n = " "; end
                    13: begin rs_n = 1'b0; data_n = 8'hC0; end
                    14: begin rs_n = 1'b1; data_n = "A"; end
                    15: begin rs_n = 1'b1; data_n = "C"; end
                    16: begin rs_n = 1'b1; data_n = "C"; end
                    17: begin rs_n = 1'b1; data_n = ":"; end
                    18: begin rs_n = 1'b1; data_n = d2a(a0); end
                    19: begin rs_n = 1'b1; data_n = d2a(a1); end
                    20: begin rs_n = 1'b1; data_n = d2a(a2); end
                    21: begin rs_n = 1'b1; data_n = "%"; end
                    default: begin rs_n = 1'b1; data_n = 8'd32; end
                endcase
            end
        endcase
    end

    assign rs = rs_n;
    assign data = data_n;
endmodule
