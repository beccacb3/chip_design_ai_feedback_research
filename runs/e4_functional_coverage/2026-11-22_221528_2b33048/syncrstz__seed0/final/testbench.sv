module syncrstz_tb;

  // Parameters
  localparam RSYNCDEPTH = 3; // Example depth, adjust as needed

  // Inputs
  reg rstz;
  reg clk;
  reg iscanmode;
  reg iscanrstz;

  // Outputs
  wire srstz;

  // Instantiate the syncrstz module
  syncrstz uut (
    .rstz(rstz),
    .clk(clk),
    .iscanmode(iscanmode),
    .iscanrstz(iscanrstz),
    .srstz(srstz)
  );

  // Clock generation
  initial begin
    clk = 0;
    forever #5 clk = ~clk; // 100MHz clock
  end

  // Testbench logic
  initial begin
    // Initialize inputs
    rstz = 1;
    iscanmode = 0;
    iscanrstz = 1;

    // Wait for a few clock cycles
    repeat (2) @(posedge clk);

    // Test [REQ_ASYNC_ASSERT]: Asynchronous reset assertion
    rstz = 0;
    @(negedge clk);
    if (srstz !== 0) $fatal(1, "FAIL: [REQ_ASYNC_ASSERT] srstz should be 0 when rstz is asserted low.");
    rstz = 1;

    // Test [REQ_SYNC_RELEASE]: Synchronized reset release
    repeat (RSYNCDEPTH + 1) @(posedge clk);
    if (srstz !== 1) $fatal(1, "FAIL: [REQ_SYNC_RELEASE] srstz should be 1 after RSYNCDEPTH+1 clock edges.");

    // Test [REQ_SCAN_BYPASS]: Scan mode bypass
    iscanmode = 1;
    iscanrstz = 0;
    @(negedge clk);
    if (srstz !== 0) $fatal(1, "FAIL: [REQ_SCAN_BYPASS] srstz should directly follow iscanrstz when iscanmode is 1.");
    iscanrstz = 1;
    @(negedge clk);
    if (srstz !== 1) $fatal(1, "FAIL: [REQ_SCAN_BYPASS] srstz should directly follow iscanrstz when iscanmode is 1.");

    // Test [REQ_SYNC_RELEASE] again after scan mode
    iscanmode = 0;
    rstz = 0;
    @(negedge clk);
    rstz = 1;
    repeat (RSYNCDEPTH + 1) @(posedge clk);
    if (srstz !== 1) $fatal(1, "FAIL: [REQ_SYNC_RELEASE] srstz should be 1 after RSYNCDEPTH+1 clock edges post scan mode.");

    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
