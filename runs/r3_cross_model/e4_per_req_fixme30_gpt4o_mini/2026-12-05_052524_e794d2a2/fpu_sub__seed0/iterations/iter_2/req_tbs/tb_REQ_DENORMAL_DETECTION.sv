module tb_REQ_DENORMAL_DETECTION;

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
    opa = 64'b0;
    opb = 64'b0;
    fpu_op = 3'b000;
    #(CLK_PERIOD);
    
    rst = 0;
    #(CLK_PERIOD);

    // Test cases
    test_small_operand_denormal();
    test_large_operand_denormal();
    test_large_norm_small_denorm_case();
    test_small_operand_nonzero_by_exponent();
    test_small_operand_nonzero_by_mantissa();
    test_small_operand_zero();

    $display("PASS: [REQ_DENORMAL_DETECTION]");
    $finish;
  end

  // Task to test small operand denormal
  task test_small_operand_denormal();
    enable = 1;
    opa = 64'h0000000000000001; // Denormalized small operand
    opb = 64'h4000000000000000; // Normalized large operand
    fpu_op = 3'b000;
    #(CLK_PERIOD);
    
    // Check outputs
    if (exponent_2 != 11'b0) 
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal: exponent_2 should be 0");
    if (diff_2 != 56'h00000000000000) 
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal: diff_2 should be 0");
    if (sign != 0) 
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal: sign should be 0");
  endtask

  // Task to test large operand denormal
  task test_large_operand_denormal();
    enable = 1;
    opa = 64'h4000000000000000; // Normalized large operand
    opb = 64'h0000000000000001; // Denormalized small operand
    fpu_op = 3'b000;
    #(CLK_PERIOD);
    
    // Check outputs
    if (exponent_2 != 11'b0) 
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal: exponent_2 should be 0");
    if (diff_2 != 56'h4000000000000000) // Expected result after subtraction
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal: diff_2 should be 0x4000000000000000");
    if (sign != 0) 
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal: sign should be 0");
  endtask

  // Task to test large normalized and small denormal case
  task test_large_norm_small_denorm_case();
    enable = 1;
    opa = 64'h4000000000000000; // Normalized large operand
    opb = 64'h0000000000000001; // Denormalized small operand
    fpu_op = 3'b000;
    #(CLK_PERIOD);
    
    // Check outputs
    if (exponent_2 != 11'b0) 
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case: exponent_2 should be 0");
    if (diff_2 != 56'h4000000000000000) // Expected result after subtraction
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case: diff_2 should be 0x4000000000000000");
    if (sign != 0) 
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case: sign should be 0");
  endtask

  // Task to test small operand nonzero by exponent
  task test_small_operand_nonzero_by_exponent();
    enable = 1;
    opa = 64'h4000000000000000; // Normalized large operand
    opb = 64'h0000000000000002; // Denormalized small operand
    fpu_op = 3'b000;
    #(CLK_PERIOD);
    
    // Check outputs
    if (exponent_2 != 11'b0) 
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_exponent: exponent_2 should be 0");
    if (diff_2 != 56'h4000000000000000) // Expected result after subtraction
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_exponent: diff_2 should be 0x4000000000000000");
    if (sign != 0) 
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_exponent: sign should be 0");
  endtask

  // Task to test small operand nonzero by mantissa
  task test_small_operand_nonzero_by_mantissa();
    enable = 1;
    opa = 64'h4000000000000000; // Normalized large operand
    opb = 64'h0000000000000003; // Denormalized small operand
    fpu_op = 3'b000;
    #(CLK_PERIOD);
    
    // Check outputs
    if (exponent_2 != 11'b0) 
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_mantissa: exponent_2 should be 0");
    if (diff_2 != 56'h4000000000000000) // Expected result after subtraction
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_mantissa: diff_2 should be 0x4000000000000000");
    if (sign != 0) 
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_mantissa: sign should be 0");
  endtask

  // Task to test small operand zero
  task test_small_operand_zero();
    enable = 1;
    opa = 64'h4000000000000000; // Normalized large operand
    opb = 64'h0000000000000000; // Zero small operand
    fpu_op = 3'b000;
    #(CLK_PERIOD);
    
    // Check outputs
    if (exponent_2 != 11'b0) 
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: exponent_2 should be 0");
    if (diff_2 != 56'h4000000000000000) // Expected result after subtraction
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: diff_2 should be 0x4000000000000000");
    if (sign != 0) 
      $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: sign should be 0");
  endtask

endmodule
