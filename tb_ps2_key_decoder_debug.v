`timescale 1ns/1ps
module tb_ps2_key_decoder_debug;
  reg clk;
  reg rst_n;
  reg scan_valid;
  reg [7:0] scan_code;
  wire ascii_valid;
  wire [7:0] ascii;
  wire backspace;
  wire enter;
  wire esc;
  wire shift_state;

  ps2_key_decoder dut(
    .clk(clk),
    .rst_n(rst_n),
    .scan_valid(scan_valid),
    .scan_code(scan_code),
    .ascii_valid(ascii_valid),
    .ascii(ascii),
    .backspace(backspace),
    .enter(enter),
    .esc(esc),
    .shift_state(shift_state)
  );

  always #5 clk = ~clk;

  task automatic send_scan(input [7:0] code);
    begin
      @(negedge clk);
      scan_valid = 1;
      scan_code = code;
      @(posedge clk);
      #1;
      scan_valid = 0;
    end
  endtask

  always @(posedge clk) begin
    $display("t=%0t sv=%b sc=%h shift=%b | break=%b is_break=%b is_shift=%b shift_l=%b ext=%b ascii_v=%b ascii=%h",
      $time, scan_valid, scan_code, shift_state,
      dut.break_hold, dut.is_break, dut.is_shift_key, dut.shift_latched, dut.ext_hold, ascii_valid, ascii);
  end

  initial begin
    clk=0; rst_n=0; scan_valid=0; scan_code=0;
    #12 rst_n=1;
    send_scan(8'h12);
    send_scan(8'h1c);
    send_scan(8'hF0);
    send_scan(8'h12);
    #20;
    $finish;
  end
endmodule
