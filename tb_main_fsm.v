`timescale 1ns/1ps
module tb_main_fsm;
  reg [1:0] state_cur;
  reg enter_event;
  reg esc_event;
  reg done_time;
  reg done_text;
  wire [1:0] state_next;

  main_fsm dut(
    .state_cur(state_cur),
    .enter_event(enter_event),
    .esc_event(esc_event),
    .done_time(done_time),
    .done_text(done_text),
    .state_next(state_next)
  );

  initial begin
    state_cur = 2'b00; enter_event=0; esc_event=0; done_time=0; done_text=0;
    #1;
    if (state_next !== 2'b00) begin
      $display("FAIL 1: S_INIT hold expected 00 got %b", state_next);
      $finish(1);
    end

    enter_event = 1;
    state_cur = 2'b00;
    #1;
    if (state_next !== 2'b01) begin
      $display("FAIL 2: INIT->PLAY expected 01 got %b", state_next);
      $finish(1);
    end

    state_cur = 2'b01;
    enter_event = 0;
    done_time = 1;
    #1;
    if (state_next !== 2'b10) begin
      $display("FAIL 3: PLAY->DONE expected 10 got %b", state_next);
      $finish(1);
    end

    state_cur = 2'b10;
    esc_event = 1;
    #1;
    if (state_next !== 2'b00) begin
      $display("FAIL 4: DONE->INIT expected 00 got %b", state_next);
      $finish(1);
    end

    $display("PASS: main_fsm transitions all good");
    $finish;
  end
endmodule
