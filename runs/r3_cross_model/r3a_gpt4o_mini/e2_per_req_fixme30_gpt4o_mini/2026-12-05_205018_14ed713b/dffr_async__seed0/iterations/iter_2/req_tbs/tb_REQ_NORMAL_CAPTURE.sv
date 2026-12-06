module tb_REQ_NORMAL_CAPTURE;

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
      $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] Output mismatch: expected %b, got %b", expected, q);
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
    $finish;
  end

endmodule
