module tb_REQ_SUBTRACTION;

  // Parameters
  localparam CLK_PERIOD = 10;

  // DUT Signals
  reg clk;
  reg rst;
  reg enable;
  reg [63:0] opa;
  reg [63:0] opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  // Instantiate the DUT
  fpu_sub dut (
    .clk(clk),
    .rst(rst),
    .enable(enable),
    .opa(opa),
    .opb(opb),
    .fpu_op(fpu_op),
    .sign(sign),
    .diff_2(diff_2),
    .exponent_2(exponent_2)
  );

  // Clock generation
  initial begin
    clk = 0;
    forever #(CLK_PERIOD / 2) clk = ~clk;
  end

  // Test procedure
  initial begin
    // Reset DUT
    rst = 1;
    enable = 0;
    opa = 64'h0;
    opb = 64'h0;
    fpu_op = 3'b000;
    #(CLK_PERIOD);
    
    rst = 0; // Release reset
    #(CLK_PERIOD);

    // Test cases
    perform_subtraction(64'h4000000000000000, 64'h3FF0000000000000); // 2.0 - 1.0
    perform_subtraction(64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 - 1.0
    perform_subtraction(64'h4000000000000000, 64'h4000000000000000); // 2.0 - 2.0
    perform_subtraction(64'h3FE0000000000000, 64'h3FD0000000000000); // 0.5 - 0.25

    // End of tests
    $display("PASS: [REQ_SUBTRACTION]");
    $finish;
  end

  // Task to perform subtraction and check results
  task perform_subtraction(input [63:0] a, input [63:0] b);
    begin
      opa = a;
      opb = b;
      fpu_op = 3'b000; // Assuming this is the operation code for subtraction
      enable = 1;
      #(CLK_PERIOD); // Wait for one clock cycle

      // Check results
      check_results(a, b);
      enable = 0; // Disable after operation
      #(CLK_PERIOD); // Wait for one clock cycle
    end
  endtask

  // Task to check results
  task check_results(input [63:0] a, input [63:0] b);
    reg [63:0] expected_result;
    reg expected_sign;
    reg [10:0] expected_exponent;
    reg [55:0] expected_diff;
    reg [63:0] normalized_result;
    int shift_count;

    begin
      // Calculate expected results
      expected_result = a - b; // Simple subtraction for expected result
      expected_sign = (expected_result[63] == 1) ? 1 : 0; // Sign bit

      // Normalize expected result to find expected exponent and diff
      if (expected_result != 0) begin
        // Normalize the result
        shift_count = 0;
        normalized_result = expected_result;

        // Shift left until the MSB is 1
        while (normalized_result[62:51] == 0) begin
          normalized_result = normalized_result << 1;
          shift_count++;
        end

        expected_exponent = normalized_result[62:52] + (11'd1023 - shift_count); // Adjust exponent
        expected_diff = normalized_result[51:0]; // Mantissa bits
      end else begin
        expected_exponent = 11'b0; // Zero case
        expected_diff = 56'b0; // Zero case
      end

      // Check sign
      if (sign !== expected_sign) 
        $fatal(1, "FAIL: [REQ_SUBTRACTION] Unexpected sign output");

      // Check diff_2
      if (diff_2 !== expected_diff) 
        $fatal(1, "FAIL: [REQ_SUBTRACTION] Unexpected diff_2 output");

      // Check exponent_2
      if (exponent_2 !== expected_exponent) 
        $fatal(1, "FAIL: [REQ_SUBTRACTION] Unexpected exponent_2 output");
    end
  endtask

endmodule
