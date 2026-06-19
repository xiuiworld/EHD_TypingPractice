`timescale 1ns/1ps
module ps2_rx_ctrl(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       ps2_clk,
    input  wire       ps2_data,
    output wire       done,
    output wire       error,
    output reg  [7:0] scan_data
);
    reg ps2c_sync1, ps2c_sync2;
    reg ps2d_sync1, ps2d_sync2;
    reg [7:0] ps2c_filter;
    reg ps2c_f, ps2c_f_prev;
    wire fall_edge;

    localparam S_IDLE=3'd0, S_DATA=3'd1, S_PARITY=3'd2, S_STOP=3'd3, S_DONE=3'd4, S_ERR=3'd5;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ps2c_sync1 <= 1'b1;
            ps2c_sync2 <= 1'b1;
            ps2d_sync1 <= 1'b1;
            ps2d_sync2 <= 1'b1;
        end else begin
            ps2c_sync1 <= ps2_clk;
            ps2c_sync2 <= ps2c_sync1;
            ps2d_sync1 <= ps2_data;
            ps2d_sync2 <= ps2d_sync1;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) ps2c_filter <= 8'hFF;
        else ps2c_filter <= {ps2c_sync2, ps2c_filter[7:1]};
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ps2c_f <= 1'b1;
            ps2c_f_prev <= 1'b1;
        end else begin
            ps2c_f_prev <= ps2c_f;
            if (ps2c_filter == 8'h00) ps2c_f <= 1'b0;
            else if (ps2c_filter == 8'hFF) ps2c_f <= 1'b1;
        end
    end

    assign fall_edge = ps2c_f_prev & ~ps2c_f;

    reg [2:0] state;
    reg [2:0] count;
    reg parity;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            count <= 3'd0;
            scan_data <= 8'hFF;
            parity <= 1'b0;
        end else begin
            case (state)
                S_IDLE: if (fall_edge) begin
                    scan_data <= 8'b10101010;
                    parity <= 1'b0;
                    count <= 3'd7;
                    if (!ps2d_sync2) state <= S_DATA;
                    else state <= S_ERR;
                end
                S_DATA: if (fall_edge) begin
                    scan_data <= {ps2d_sync2, scan_data[7:1]};
                    parity <= parity ^ ps2d_sync2;
                    if (count == 3'd0) state <= S_PARITY;
                    else count <= count - 3'd1;
                end
                S_PARITY: if (fall_edge) begin
                    if (parity ^ ps2d_sync2) state <= S_STOP;
                    else state <= S_ERR;
                end
                S_STOP: if (fall_edge) begin
                    if (ps2d_sync2) state <= S_DONE;
                    else state <= S_ERR;
                end
                S_DONE: state <= S_IDLE;
                S_ERR: if (fall_edge) state <= S_IDLE;
                default: state <= S_IDLE;
            endcase
        end
    end

    assign done = (state == S_DONE);
    assign error = (state == S_ERR);
endmodule
