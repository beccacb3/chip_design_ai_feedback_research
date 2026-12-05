module tb_dffr_async;

  parameter SIZE = 1;
  reg [SIZE-1:0] din;
  reg clk;
  reg rst;
  wire [SIZE-1:0] q;
  reg se;
  reg [SIZE-1:0] si;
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

  // Task to check output
  task check_output(input [SIZE-1:0] expected_q);
    if (q !== expected_q) begin
      $fatal(1, "FAIL: Output q mismatch. Expected: %b, Got: %b", expected_q, q);
    end
    if (so !== expected_q) begin
      $fatal(1, "FAIL: Output so mismatch. Expected: %b, Got: %b", expected_q, so);
    end
  endtask

  // Test procedure
  initial begin
    // Initialize signals
    din = 0;
    rst = 0;
    se = 0;
    si = 0;

    // Test asynchronous reset behavior
    // [REQ_ASYNC_RESET] reset_clock_low
    rst = 1; #10; // Assert reset
    check_output(0); // Expect q and so to be 0
    rst = 0; #10; // Deassert reset

    // [REQ_ASYNC_RESET] reset_clock_high
    clk = 1; rst = 1; #10; // Assert reset while clock is high
    check_output(0); // Expect q and so to be 0
    rst = 0; #10; // Deassert reset

    // [REQ_ASYNC_RESET] reset_normal_mode
    din = 8'b10101010; // Set din
    rst = 1; #10; // Assert reset
    check_output(0); // Expect q and so to be 0
    rst = 0; #10; // Deassert reset

    // [REQ_ASYNC_RESET] reset_scan_mode
    se = 1; si = 8'b11110000; // Set scan inputs
    rst = 1; #10; // Assert reset
    check_output(0); // Expect q and so to be 0
    rst = 0; #10; // Deassert reset

    // Test normal capture behavior
    // [REQ_NORMAL_CAPTURE] normal_zero
    din = 0; #10; // Set din to 0
    @(posedge clk);
    check_output(0); // Expect q and so to be 0

    // [REQ_NORMAL_CAPTURE] normal_nonzero
    din = 8'b11001100; #10; // Set din to non-zero
    @(posedge clk);
    check_output(8'b11001100); // Expect q and so to be 11001100

    // [REQ_NORMAL_CAPTURE] normal_distinct_inputs
    din = 8'b11110000; #10; // Change din
    @(posedge clk);
    check_output(8'b11110000); // Expect q and so to be 11110000

    // Test scan capture behavior
    // [REQ_SCAN_CAPTURE] scan_zero
    se = 1; si = 8'b00000000; #10; // Set scan inputs to 0
    @(posedge clk);
    check_output(8'b00000000); // Expect q and so to be 00000000

    // [REQ_SCAN_CAPTURE] scan_nonzero
    si = 8'b10101010; #10; // Set scan inputs to non-zero
    @(posedge clk);
    check_output(8'b10101010); // Expect q and so to be 10101010

    // [REQ_SCAN_CAPTURE] scan_distinct_inputs
    si = 8'b11111111; #10; // Change scan input
    @(posedge clk);
    check_output(8'b11111111); // Expect q and so to be 11111111

    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
