module tb_REQ_MANTISSA_ALIGNMENT;

  // DUT signals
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
    forever #5 clk = ~clk; // 10 time units period
  end

  // Task to reset DUT
  task reset_dut;
    begin
      rst = 1;
      #10;
      rst = 0;
      #10;
    end
  endtask

  // Task to perform subtraction and check results
  task check_subtraction(input [63:0] a, input [63:0] b, input [55:0] expected_diff, input [10:0] expected_exponent);
    begin
      opa = a;
      opb = b;
      enable = 1;
      #10; // Wait for one clock cycle
      enable = 0;
      #10; // Wait for outputs to settle

      // Check results
      if (diff_2 !== expected_diff) 
        $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Expected diff_2: %h, got: %h", expected_diff, diff_2);
      if (exponent_2 !== expected_exponent) 
        $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Expected exponent_2: %b, got: %b", expected_exponent, exponent_2);
    end
  endtask

  // Test scenarios
  initial begin
    reset_dut;

    // Test case 1: Both normalized (4.0 - 2.0 = 2.0)
    check_subtraction(64'h4008000000000000, 64'h4004000000000000, 56'h00000000000000, 11'b00000000001); 

    // Test case 2: Large denormal and small normalized (0.0000000000000001 - 4.0 = -4.0)
    check_subtraction(64'h0000000000000001, 64'h4008000000000000, 56'h00000000000000, 11'b11111111111); // Expecting -4.0

    // Test case 3: Small denormal (0.0000000000000001 - 0.0000000000000002 = -0.0000000000000001)
    check_subtraction(64'h0000000000000001, 64'h0000000000000002, 56'h00000000000000, 11'b11111111111); // Expecting -0.0000000000000001

    // Test case 4: Shift makes subtrahend zero (4.0 - 0.0000000000000001 = 4.0)
    check_subtraction(64'h4008000000000000, 64'h0000000000000001, 56'h00000000000000, 11'b00000000001); // Expecting 4.0

    // Test case 5: Shift does not zero subtrahend (4.0 - 2.0 = 2.0)
    check_subtraction(64'h4008000000000000, 64'h4000000000000000, 56'h00000000000000, 11'b00000000001); // Expecting 2.0

    // If all checks pass
    $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
    $finish;
  end

endmodule
