`timescale 1ns/1ps
module main_fsm(
    input  wire [1:0] state_cur,
    input  wire       enter_event,
    input  wire       esc_event,
    input  wire       done_time,
    input  wire       done_text,
    output reg  [1:0] state_next
);
    localparam [1:0] S_INIT = 2'b00;
    localparam [1:0] S_PLAY = 2'b01;
    localparam [1:0] S_DONE = 2'b10;

    always @(*) begin
        state_next = state_cur;
        case (state_cur)
            S_INIT: if (enter_event) state_next = S_PLAY;
            S_PLAY: if (esc_event || done_time || done_text) state_next = S_DONE;
            S_DONE: if (esc_event) state_next = S_INIT;
            default: state_next = S_INIT;
        endcase
    end
endmodule
