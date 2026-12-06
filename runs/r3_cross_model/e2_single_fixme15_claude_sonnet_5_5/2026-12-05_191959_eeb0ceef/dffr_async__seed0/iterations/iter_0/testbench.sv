module tb;
  localparam SIZE = 8;
  reg  [SIZE-1:0] din, si;
  reg clk, rst, se;
  wire [SIZE-1:0] q, so;
  reg [SIZE-1:0] exp;

  dffr_async #(.SIZE(SIZE)) dut (.din(din), .clk(clk), .rst(rst), .q(q), .se(se), .si(si), .so(so));

  task automatic chk(input [255:0] tag);
    begin
      if (q !== exp) $fatal(1, "FAIL: %0s q=%h exp=%h", tag, q, exp);
      if (so !== exp) $fatal(1, "FAIL: %0s so=%h exp=%h", tag, so, exp);
    end
  endtask

  // clock pulse: stimulus set before, posedge, then check
  task automatic cycle(input s, input [SIZE-1:0] d, input [SIZE-1:0] sv);
    begin
      clk = 0; se = s; din = d; si = sv; #5;
      clk = 1; #5;
      exp = s ? sv : d;
      clk = 0; #5;
    end
  endtask

  integer i;
  initial begin
    clk = 0; rst = 0; se = 0; din = 0; si = 0; exp = 0;
    // reset with clock low
    #5; rst = 1; #5; exp = 0; chk("[REQ_ASYNC_RESET] reset_clock_low");
    rst = 0; #5;

    // normal capture
    cycle(0, 8'h00, 8'hFF); chk("[REQ_NORMAL_CAPTURE] normal_zero");
    cycle(0, 8'hA5, 8'h3C); chk("[REQ_NORMAL_CAPTURE] normal_nonzero");
    cycle(0, 8'h5A, 8'hC3); chk("[REQ_NORMAL_CAPTURE] normal_distinct_inputs");

    // reset in normal mode, clock low
    se = 0; clk = 0; din = 8'hFF; #1; rst = 1; #1; exp = 0;
    chk("[REQ_ASYNC_RESET] reset_normal_mode");
    // stays reset on clock while rst high
    clk = 1; #5; clk = 0; #5; chk("[REQ_ASYNC_RESET] reset_hold_clk");
    rst = 0; #5;

    // scan capture
    cycle(1, 8'hFF, 8'h00); chk("[REQ_SCAN_CAPTURE] scan_zero");
    cycle(1, 8'h11, 8'h96); chk("[REQ_SCAN_CAPTURE] scan_nonzero");
    cycle(1, 8'hEE, 8'h69); chk("[REQ_SCAN_CAPTURE] scan_distinct_inputs");

    // reset with clock high, scan mode
    se = 1; si = 8'hFF; clk = 1; #5; rst = 1; #1; exp = 0;
    chk("[REQ_ASYNC_RESET] reset_clock_high");
    #5; rst = 0; clk = 0; #5;
    cycle(1, 8'h12, 8'h34); chk("[REQ_SCAN_CAPTURE] scan_after_reset");
    se = 0; din = 8'hFF; rst = 1; #1; exp = 0;
    chk("[REQ_ASYNC_RESET] reset_scan_mode");
    rst = 0; #5;

    // random mix
    for (i = 0; i < 50; i = i + 1) begin
      cycle($random, $random, $random);
      if (se) chk("[REQ_SCAN_CAPTURE] random");
      else chk("[REQ_NORMAL_CAPTURE] random");
    end

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
