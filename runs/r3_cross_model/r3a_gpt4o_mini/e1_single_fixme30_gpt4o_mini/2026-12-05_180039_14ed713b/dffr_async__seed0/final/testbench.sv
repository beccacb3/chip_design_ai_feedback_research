module tb_dffr_async;

  parameter SIZE = 8; // Define the size of the DFF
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
    din = 0;
    rst = 0;
    se = 0;
    si = 0;

    // Test 1: Asynchronous reset
    rst = 1; // Assert reset
    #10;
    if (q !== 0) $fatal(1, "FAIL: Asynchronous reset failed, q should be 0");
    
    rst = 0; // Deassert reset
    #10;

    // Test 2: Normal operation with din
    din = 8'hAA; // Set din to 0xAA
    #10; // Wait for clock edge
    if (q !== din) $fatal(1, "FAIL: q should be equal to din after clock edge");

    // Test 3: Asynchronous reset during operation
    din = 8'h55; // Change din to 0x55
    rst = 1; // Assert reset
    #10;
    if (q !== 0) $fatal(1, "FAIL: Asynchronous reset failed, q should be 0 after reset");
    
    rst = 0; // Deassert reset
    #10;

    // Test 4: Scan mode operation
    se = 1; // Enable scan mode
    si = 8'hFF; // Set scan input
    #10; // Wait for clock edge
    if (q !== si) $fatal(1, "FAIL: q should be equal to si after clock edge in scan mode");

    // Test 5: Normal operation after scan mode
    se = 0; // Disable scan mode
    din = 8'h1F; // Set din to 0x1F
    #10; // Wait for clock edge
    if (q !== din) $fatal(1, "FAIL: q should be equal to din after clock edge");

    // Test 6: Check scan out
    #10; // Wait for clock edge
    if (so !== q) $fatal(1, "FAIL: so should be equal to q");

    // Test 7: Multiple resets and data inputs
    rst = 1; #10; rst = 0; #10; // Reset and release
    din = 8'hC3; #10; // Set din to 0xC3
    if (q !== din) $fatal(1, "FAIL: q should be equal to din after clock edge");
    
    rst = 1; #10; rst = 0; #10; // Reset and release
    din = 8'h7E; #10; // Set din to 0x7E
    if (q !== din) $fatal(1, "FAIL: q should be equal to din after clock edge");

    // Test 8: Final reset check
    rst = 1; #10; // Assert reset
    if (q !== 0) $fatal(1, "FAIL: Final reset failed, q should be 0");

    // If all tests pass
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
