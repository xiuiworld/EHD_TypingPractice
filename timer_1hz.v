`timescale 1ns/1ps
module timer_1hz(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       enable,
    output reg        tick
);
    localparam [25:0] DIV = 26'd49_999_999;
    reg [25:0] cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt <= 26'd0;
            tick <= 1'b0;
        end else if (!enable) begin
            cnt <= 26'd0;
            tick <= 1'b0;
        end else if (cnt == DIV) begin
            cnt <= 26'd0;
            tick <= 1'b1;
        end else begin
            cnt <= cnt + 26'd1;
            tick <= 1'b0;
        end
    end
endmodule
