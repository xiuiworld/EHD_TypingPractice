`timescale 1ns/1ps
module tb_ps2_key_decoder;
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

  initial begin
    clk = 0;
    rst_n = 0;
    scan_valid = 0;
    scan_code = 8'h00;
    #12;
    rst_n = 1;

    // Press shift
    send_scan(8'h12);
    if (shift_state !== 1'b1) begin
      $display("FAIL: shift did not latch");
      $finish(1);
    end

    // Shift + 'a' should decode as 'A'
    send_scan(8'h1c);
    #1;
    if (ascii_valid !== 1'b1 || ascii !== 8'h41) begin
      $display("FAIL: shift+a expected 'A' ascii_valid=1 got ascii=%h valid=%b", ascii, ascii_valid);
      $finish(1);
    end

    // Shift release: BREAK + SHIFT
    send_scan(8'hF0);
    send_scan(8'h12);
    #2;
    if (shift_state !== 1'b0) begin
      $display("FAIL: shift did not clear");
      $finish(1);
    end

    // Enter
    send_scan(8'h5A);
    #1;
    if (enter !== 1'b1) begin
      $display("FAIL: enter not detected");
      $finish(1);
    end

    // Backspace
    send_scan(8'h66);
    #1;
    if (backspace !== 1'b1) begin
      $display("FAIL: backspace not detected");
      $finish(1);
    end

    // Esc
    send_scan(8'h76);
    #1;
    if (esc !== 1'b1) begin
      $display("FAIL: esc not detected");
      $finish(1);
    end

    $display("PASS: ps2_key_decoder basic decode pass");
    $finish;
  end
endmodule
