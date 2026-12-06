module tb_REQ_NORMAL_CAPTURE;

  parameter SIZE = 1; // Define the size parameter for the DUT
  reg [SIZE-1:0] din; // Data input
  reg clk;           // Clock input
  reg rst;           // Reset input
  wire [SIZE-1:0] q; // Output from the DUT
  reg se;           // Scan enable input
  reg [SIZE-1:0] si; // Scan input
  wire [SIZE-1:0] so; // Scan output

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
    // Test case 1: normal_zero
    rst = 1; // Assert reset
    din = 0; // Set data input to 0
    se = 0; // Disable scan mode
    #10; // Wait for a clock edge
    rst = 0; // Deassert reset
    #10; // Wait for a clock edge
    check_output(0); // Check if output is 0

    // Test case 2: normal_nonzero
    din = 8'b10101010; // Set data input to a non-zero value
    #10; // Wait for a clock edge
    check_output(8'b10101010); // Check if output matches input

    // Test case 3: normal_distinct_inputs
    din = 8'b11110000; // Set data input to a new value
    #10; // Wait for a clock edge
    check_output(8'b11110000); // Check if output matches input

    din = 8'b00001111; // Change data input again
    #10; // Wait for a clock edge
    check_output(8'b00001111); // Check if output matches input

    // If all tests pass
    $display("PASS: [REQ_NORMAL_CAPTURE]");
    $finish;
  end

endmodule
