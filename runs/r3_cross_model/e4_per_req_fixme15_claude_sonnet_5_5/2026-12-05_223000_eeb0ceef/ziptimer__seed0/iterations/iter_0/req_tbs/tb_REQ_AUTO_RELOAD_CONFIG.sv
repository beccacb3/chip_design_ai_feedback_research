module tb_REQ_AUTO_RELOAD_CONFIG;
  reg clk = 0, rst = 1, ce = 1;
  reg cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack0, stall0, int0, ack1, stall1, int1;
  wire [31:0] dout0, dout1;

  ziptimer #(.BW(32), .RELOADABLE(1)) d0(clk, rst, ce, cyc, stb, we, din, ack0, stall0, dout0, int0);
  ziptimer #(.BW(32), .RELOADABLE(0)) d1(clk, rst, ce, cyc, stb, we, din, ack1, stall1, dout1, int1);

  always #5 clk = ~clk;

  task wr(input [31:0] v);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; din = v;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0; din = 0;
    end
  endtask

  // count interrupt pulses over n cycles
  task count(input integer n, output integer c0, output integer c1);
    integer i;
    begin
      c0 = 0; c1 = 0;
      for (i = 0; i < n; i = i + 1) begin
        @(posedge clk);
        #1;
        if (int0) c0 = c0 + 1;
        if (int1) c1 = c1 + 1;
      end
    end
  endtask

  integer a, b;

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);

    // reload enabled, write with bit31 and value 5
    wr(32'h80000005);
    count(60, a, b);
    if (a < 3) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] reload enabled did not periodically interrupt");
    if (b < 1) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] RELOADABLE=0 no interrupt");
    if (b > 2) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] RELOADABLE=0 reloaded");
    if (dout0[31] !== 1'b1) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] flag not set in read data");
    if (dout1[31] !== 1'b0) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] RELOADABLE=0 flag set");

    // write without bit31 clears the flag; one-shot
    wr(32'h00000005);
    count(60, a, b);
    if (a < 1) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] one-shot no interrupt");
    if (a > 2) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] flag not cleared by write, reloaded");
    if (dout0[31] !== 1'b0) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] flag not cleared in read data");

    // set reload again, then zero value write with bit31: flag set, not running
    wr(32'h80000004);
    wr(32'h80000000);
    if (dout0[31] !== 1'b1) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] flag not set by zero-value write");
    count(30, a, b);
    if (a != 0) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] interrupt after zero-value write");

    // clear flag
    wr(32'h0);
    if (dout0[31] !== 1'b0) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] flag not cleared by zero write");

    $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
    $finish;
  end
endmodule
