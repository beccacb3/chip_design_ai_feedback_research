module tb_REQ_NORMAL_CAPTURE;

  parameter SIZE = 2; // Define the size parameter for the DUT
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

  // Test procedure
  initial begin
    // Reset the DUT
    rst = 1; #10; // Assert reset
    rst = 0; #10; // Deassert reset, wait for stabilization

    // Test case 1: normal_zero
    din = 0; se = 0; #10; // Wait for clock edge
    check_output(0); // Expect q to be 0

    // Test case 2: normal_nonzero
    din = 1; #10; // Wait for clock edge
    check_output(1); // Expect q to be 1

    // Test case 3: normal_distinct_inputs
    din = 2'b10; #10; // Wait for clock edge
    check_output(2'b10); // Expect q to be 2'b10

    din = 2'b01; #10; // Wait for clock edge
    check_output(2'b01); // Expect q to be 2'b01

    din = 2'b11; #10; // Wait for clock edge
    check_output(2'b11); // Expect q to be 2'b11

    // Final check for all tests passed
    $display("PASS: [REQ_NORMAL_CAPTURE]");
    $finish;
  end

endmodule
