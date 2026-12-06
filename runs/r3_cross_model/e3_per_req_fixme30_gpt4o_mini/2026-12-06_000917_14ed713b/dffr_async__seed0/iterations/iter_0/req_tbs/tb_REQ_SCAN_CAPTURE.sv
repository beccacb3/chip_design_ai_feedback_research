module tb_REQ_SCAN_CAPTURE;

  parameter SIZE = 1; // Define the size of the data
  reg [SIZE-1:0] din; // Data input
  reg clk;           // Clock input
  reg rst;           // Reset input
  reg se;            // Scan enable input
  reg [SIZE-1:0] si; // Scan input
  wire [SIZE-1:0] q; // Output from the DUT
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
    forever #5 clk = ~clk; // 10 time units period
  end

  // Task to check the output
  task check_output(input [SIZE-1:0] expected);
    if (q !== expected) begin
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Output mismatch: expected %b, got %b", expected, q);
    end
    if (so !== expected) begin
      $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Scan output mismatch: expected %b, got %b", expected, so);
    end
  endtask

  // Test procedure
  initial begin
    // Initialize signals
    din = 0;
    rst = 0;
    se = 0;
    si = 0;

    // Test scan_zero
    rst = 1; // Assert reset
    #10;
    rst = 0; // Deassert reset
    se = 1; // Enable scan mode
    si = 0; // Set scan input to zero
    #10; // Wait for clock edge
    check_output(si); // Check if output matches scan input

    // Test scan_nonzero
    si = 8'b10101010; // Set scan input to non-zero value
    #10; // Wait for clock edge
    check_output(si); // Check if output matches scan input

    // Test scan_distinct_inputs
    si = 8'b11110000; // Set scan input to a distinct value
    #10; // Wait for clock edge
    check_output(si); // Check if output matches scan input

    // End of tests
    $display("PASS: [REQ_SCAN_CAPTURE]");
    $finish;
  end

endmodule
