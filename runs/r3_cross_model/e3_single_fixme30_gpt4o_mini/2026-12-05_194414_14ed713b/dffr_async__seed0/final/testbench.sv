module tb_dffr_async;

  parameter SIZE = 4; // Define the size of the flip-flop
  reg [SIZE-1:0] din;
  reg clk;
  reg rst;
  reg se;
  reg [SIZE-1:0] si;
  wire [SIZE-1:0] q;
  wire [SIZE-1:0] so;

  // Instantiate the DUT
  dffr_async #(.SIZE(SIZE)) dut (
    .din(din),
    .clk(clk),
    .rst(rst),
    .q(q),
    .se(se),
    .si(si),
    .so(so)
  );

  // Clock generation
  initial begin
    clk = 0;
    forever #5 clk = ~clk; // 10 time units period
  end

  // Test procedure
  initial begin
    // Initialize signals
    rst = 0;
    se = 0;
    din = 0;
    si = 0;

    // Test asynchronous reset functionality
    // [REQ_ASYNC_RESET] reset_clock_low
    rst = 1; #1; // Assert reset
    if (q !== 0 || so !== 0) 
      $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_clock_low failed");

    // [REQ_ASYNC_RESET] reset_clock_high
    rst = 0; #1; // Deassert reset
    if (q !== 0 || so !== 0) 
      $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_clock_high failed");

    // [REQ_ASYNC_RESET] reset_normal_mode
    din = 4'b1010; // Set din
    rst = 1; #1; // Assert reset
    if (q !== 0 || so !== 0) 
      $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_normal_mode failed");

    // [REQ_ASYNC_RESET] reset_scan_mode
    rst = 0; se = 1; si = 4'b1100; // Set scan mode
    rst = 1; #1; // Assert reset
    if (q !== 0 || so !== 0) 
      $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_scan_mode failed");

    // Test normal capture functionality
    // [REQ_NORMAL_CAPTURE] normal_zero
    rst = 0; #1; // Ensure reset is deasserted
    din = 0; #1; // Set din to 0
    @(posedge clk); // Wait for clock edge
    if (q !== 0 || so !== 0) 
      $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] normal_zero failed");

    // [REQ_NORMAL_CAPTURE] normal_nonzero
    din = 4'b1011; #1; // Set din to non-zero
    @(posedge clk); // Wait for clock edge
    if (q !== 4'b1011 || so !== 4'b1011) 
      $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] normal_nonzero failed");

    // [REQ_NORMAL_CAPTURE] normal_distinct_inputs
    din = 4'b1111; #1; // Change din
    @(posedge clk); // Wait for clock edge
    if (q !== 4'b1111 || so !== 4'b1111) 
      $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] normal_distinct_inputs failed");

    // Test scan capture functionality
    // [REQ_SCAN_CAPTURE] scan_zero
    se = 1; si = 4'b0000; #1; // Set scan mode with zero
    @(posedge clk); // Wait for clock edge
    if (q !== 4'b0000 || so !== 4'b0000) 
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] scan_zero failed");

    // [REQ_SCAN_CAPTURE] scan_nonzero
    si = 4'b1101; #1; // Set scan input to non-zero
    @(posedge clk); // Wait for clock edge
    if (q !== 4'b1101 || so !== 4'b1101) 
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] scan_nonzero failed");

    // [REQ_SCAN_CAPTURE] scan_distinct_inputs
    si = 4'b1010; #1; // Change scan input
    @(posedge clk); // Wait for clock edge
    if (q !== 4'b1010 || so !== 4'b1010) 
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] scan_distinct_inputs failed");

    // If all tests pass
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
