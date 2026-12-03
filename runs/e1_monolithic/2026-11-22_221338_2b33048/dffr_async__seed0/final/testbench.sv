module tb_dffr_async;

  // Parameter for the size of the data
  parameter SIZE = 8;

  // Testbench signals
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
    forever #5 clk = ~clk; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Initialize inputs
    din = 0;
    rst = 0;
    se = 0;
    si = 0;

    // Apply asynchronous reset
    rst = 1;
    #2; // Wait for a short time to ensure reset is applied
    if (q !== 0) $fatal(1, "FAIL: Asynchronous reset failed");
    rst = 0;

    // Test normal data storage
    din = 8'hA5;
    #1; // Ensure din is stable before clock edge
    @(posedge clk);
    #1; // Allow time for q to update
    if (q !== 8'hA5) $fatal(1, "FAIL: Normal data storage failed");

    // Test scan mode
    se = 1;
    si = 8'h3C;
    #1; // Ensure si is stable before clock edge
    @(posedge clk);
    #1; // Allow time for q to update
    if (q !== 8'h3C) $fatal(1, "FAIL: Scan mode data storage failed");

    // Test scan out
    if (so !== 8'h3C) $fatal(1, "FAIL: Scan out failed");

    // Test asynchronous reset during scan mode
    rst = 1;
    #2; // Wait for a short time to ensure reset is applied
    if (q !== 0) $fatal(1, "FAIL: Asynchronous reset during scan mode failed");
    rst = 0;

    // Test normal operation after reset
    se = 0;
    din = 8'hFF;
    #1; // Ensure din is stable before clock edge
    @(posedge clk);
    #1; // Allow time for q to update
    if (q !== 8'hFF) $fatal(1, "FAIL: Normal operation after reset failed");

    // Test scan mode after normal operation
    se = 1;
    si = 8'h55;
    #1; // Ensure si is stable before clock edge
    @(posedge clk);
    #1; // Allow time for q to update
    if (q !== 8'h55) $fatal(1, "FAIL: Scan mode after normal operation failed");

    // Test scan out after normal operation
    if (so !== 8'h55) $fatal(1, "FAIL: Scan out after normal operation failed");

    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
