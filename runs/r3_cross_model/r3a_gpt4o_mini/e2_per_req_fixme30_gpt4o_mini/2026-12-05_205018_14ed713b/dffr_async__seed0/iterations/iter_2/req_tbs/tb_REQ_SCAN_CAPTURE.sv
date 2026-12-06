module tb_REQ_SCAN_CAPTURE;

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
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Output mismatch: expected %b, got %b", expected, q);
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
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Scan output mismatch for scan_zero: so=%b, q=%b", so, q);
    end

    // Test scan_nonzero: Check if q captures non-zero si
    si = 8'b10101010; // Set scan input to a non-zero value
    #10; // Wait for clock edge
    check_output(si); // Check if q captures si
    if (so !== q) begin
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Scan output mismatch for scan_nonzero: so=%b, q=%b", so, q);
    end

    // Test scan_distinct_inputs: Check if q captures distinct inputs
    si = 8'b11110000; // Set scan input to a distinct value
    #10; // Wait for clock edge
    check_output(si); // Check if q captures si
    if (so !== q) begin
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Scan output mismatch for scan_distinct_inputs: so=%b, q=%b", so, q);
    end

    // If all checks pass
    $display("PASS: [REQ_SCAN_CAPTURE]");
    $finish;
  end

endmodule
