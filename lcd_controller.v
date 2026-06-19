`timescale 1ns/1ps
module lcd_controller(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire        RS,
    input  wire [7:0]  data,
    output reg         done,
    output wire        LCD_RS,
    output wire        LCD_RW,
    output wire        LCD_EN,
    output wire [7:0]  LCD_data
);
    reg [1:0] state;
    reg [31:0] count;
    localparam S0 = 2'd0, S1 = 2'd1, S2 = 2'd2, S3 = 2'd3;
    localparam integer PW_E = 12;
    localparam integer DELAY_TINY_US = 2500;
    localparam integer DELAY_CLEAR_US = 80000;

    reg [7:0] lat_data;
    reg       lat_rs;
    reg [31:0] busy_cnt;

    assign LCD_RS = lat_rs;
    assign LCD_RW = 1'b0;
    assign LCD_data = lat_data;
    wire is_long_wait = (data == 8'h01) || (data == 8'h02);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S0;
            count <= 32'd0;
            busy_cnt <= 32'd0;
            lat_data <= 8'd0;
            lat_rs <= 1'b0;
            done <= 1'b0;
        end else begin
            case (state)
                S0: begin
                    done <= 1'b0;
                    if (start) begin
                        lat_data <= data;
                        lat_rs <= RS;
                        state <= S1;
                        count <= PW_E;
                        busy_cnt <= is_long_wait ? DELAY_CLEAR_US : DELAY_TINY_US;
                    end
                end
                S1: begin
                    if (count == 0) state <= S2;
                    else count <= count - 32'd1;
                end
                S2: begin
                    if (busy_cnt == 0) state <= S3;
                    else busy_cnt <= busy_cnt - 32'd1;
                end
                S3: begin
                    state <= S0;
                    done <= 1'b1;
                end
                default: state <= S0;
            endcase
        end
    end
    assign LCD_EN = (state == S1);
endmodule
