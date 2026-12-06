`timescale 1ns/1ps

// ===== Requirement Group: REQ_NORMAL_CAPTURE =====
module tb_REQ_NORMAL_CAPTURE;
    reg __req_done = 1'b0;

  parameter SIZE = 1; // Define the size parameter for the DUT
  reg [SIZE-1:0] din; // Data input
  reg clk;           // Clock input
  reg rst;           // Reset input
  wire [SIZE-1:0] q; // Output from the DUT
  reg se;           // Scan enable input
  reg [SIZE-1:0] si; // Scan input
  wire [SIZE-1:0] so; // Scan output from the DUT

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

  // Task to check the output against expected value
  task check_output(input [SIZE-1:0] expected);
    if (q !== expected) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] Output mismatch: expected %b, got %b", expected, q); end
    end
  endtask

  // Task to perform normal capture tests
  task normal_capture_tests();
    // Test case 1: normal_zero
    rst = 1; din = 0; se = 0; #10; // Reset and wait
    rst = 0; #10; // Release reset
    @(posedge clk); // Wait for clock edge
    check_output(0); // Expect output to be 0

    // Test case 2: normal_nonzero
    din = 5'b10101; // Set din to a non-zero value
    @(posedge clk); // Wait for clock edge
    check_output(din); // Expect output to match din

    // Test case 3: normal_distinct_inputs
    din = 5'b11011; // Change din to a different value
    @(posedge clk); // Wait for clock edge
    check_output(din); // Expect output to match new din
  endtask

  // Initial block to run the tests
  initial begin
    // Initialize signals
    rst = 0;
    din = 0;
    se = 0;
    si = 0;

    // Run the normal capture tests
    normal_capture_tests();

    // If all tests pass
    $display("PASS: [REQ_NORMAL_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_SCAN_CAPTURE =====
module tb_REQ_SCAN_CAPTURE;
    reg __req_done = 1'b0;

  parameter SIZE = 1; // Define the size parameter for the DUT
  reg [SIZE-1:0] din; // Data input
  reg clk;          // Clock input
  reg rst;          // Reset input
  wire [SIZE-1:0] q; // Output from the DUT
  reg se;           // Scan enable input
  reg [SIZE-1:0] si; // Scan input
  wire [SIZE-1:0] so; // Scan output from the DUT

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

  // Task to check the output against expected value
  task check_output(input [SIZE-1:0] expected);
    if (q !== expected) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Output mismatch: expected %b, got %b", expected, q); end
    end
  endtask

  // Test scenarios
  initial begin
    // Initialize signals
    din = 0;
    rst = 0;
    se = 0;
    si = 0;

    // Test scan_zero: Check if q captures si when se=1
    rst = 1; // Assert reset
    #10;
    rst = 0; // Deassert reset
    se = 1; // Enable scan mode
    si = 0; // Set scan input to zero
    #10; // Wait for clock edge
    check_output(si); // Check if q captures si
    if (so !== q) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Scan output mismatch for scan_zero: so=%b, q=%b", so, q); end
    end

    // Test scan_nonzero: Check if q captures non-zero si
    si = 8'b10101010; // Set scan input to a non-zero value
    #10; // Wait for clock edge
    check_output(si); // Check if q captures si
    if (so !== q) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Scan output mismatch for scan_nonzero: so=%b, q=%b", so, q); end
    end

    // Test scan_distinct_inputs: Check if q captures distinct inputs
    si = 8'b11110000; // Set scan input to a distinct value
    #10; // Wait for clock edge
    check_output(si); // Check if q captures si
    if (so !== q) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Scan output mismatch for scan_distinct_inputs: so=%b, q=%b", so, q); end
    end

    // If all checks pass
    $display("PASS: [REQ_SCAN_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module dffr_async_combined_tb;
    tb_REQ_NORMAL_CAPTURE u_REQ_NORMAL_CAPTURE();
    tb_REQ_SCAN_CAPTURE u_REQ_SCAN_CAPTURE();

    initial begin
        wait (u_REQ_NORMAL_CAPTURE.__req_done && u_REQ_SCAN_CAPTURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
