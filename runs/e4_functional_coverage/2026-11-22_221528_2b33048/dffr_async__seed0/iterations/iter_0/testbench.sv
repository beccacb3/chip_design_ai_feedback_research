module tb_dffr_async;

  // Parameter for the size of the data
  parameter SIZE = 8;

  // Testbench signals
  reg [SIZE-1:0] din, si;
  reg clk, rst, se;
  wire [SIZE-1:0] q, so;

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
    forever #5 clk = ~clk; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Initialize inputs
    din = 0;
    si = 0;
    rst = 0;
    se = 0;

    // Wait for a few clock cycles
    repeat (2) @(posedge clk);

    // Test asynchronous reset
    rst = 1;
    #1; // Small delay to ensure async reset is tested
    if (q !== 0 || so !== 0) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Async reset failed to clear q and so.");
    rst = 0;

    // Wait for a few clock cycles
    repeat (2) @(posedge clk);

    // Test normal data capture
    din = 8'hA5;
    @(posedge clk);
    if (q !== din || so !== din) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] Normal data capture failed.");

    // Test scan data capture
    se = 1;
    si = 8'h3C;
    @(posedge clk);
    if (q !== si || so !== si) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Scan data capture failed.");

    // Test normal data capture again
    se = 0;
    din = 8'h5A;
    @(posedge clk);
    if (q !== din || so !== din) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] Normal data capture failed after scan mode.");

    // Test asynchronous reset again
    rst = 1;
    #1; // Small delay to ensure async reset is tested
    if (q !== 0 || so !== 0) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Async reset failed to clear q and so after normal operation.");
    rst = 0;

    // Wait for a few clock cycles
    repeat (2) @(posedge clk);

    // If all tests pass
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
