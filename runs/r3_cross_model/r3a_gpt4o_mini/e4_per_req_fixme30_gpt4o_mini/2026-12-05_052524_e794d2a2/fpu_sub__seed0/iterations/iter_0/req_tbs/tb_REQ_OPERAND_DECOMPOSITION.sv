module tb_REQ_OPERAND_DECOMPOSITION;

  // Parameters
  localparam WIDTH = 64;
  localparam EXPONENT_WIDTH = 11;
  localparam MANTISSA_WIDTH = 52;

  // DUT signals
  reg clk;
  reg rst;
  reg enable;
  reg [WIDTH-1:0] opa;
  reg [WIDTH-1:0] opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [EXPONENT_WIDTH-1:0] exponent_2;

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

  // Test procedure
  initial begin
    // Reset DUT
    rst = 1;
    enable = 0;
    opa = 0;
    opb = 0;
    fpu_op = 3'b000;
    #10;
    rst = 0;

    // Test cases
    enabled_operation();
    enabled_with_nonzero_operands();
    enabled_with_denormal_operand();
    enabled_with_zero_operand();
    pipeline_disabled();

    $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
    $finish;
  end

  // Task for enabled operation
  task enabled_operation();
    enable = 1;
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h3FF0000000000000; // 1.0
    fpu_op = 3'b000; // Subtraction operation
    #10; // Wait for one clock cycle

    // Check decomposition
    if (dut.exponent_a !== 11'b10000000000) // Exponent of 2.0
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch");
    if (dut.mantissa_a !== 52'b0000000000000000000000000000000000000000000000000000000000000000) // Mantissa of 2.0
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch");
    if (dut.exponent_b !== 11'b01111111111) // Exponent of 1.0
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch");
    if (dut.mantissa_b !== 52'b0000000000000000000000000000000000000000000000000000000000000000) // Mantissa of 1.0
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch");
  endtask

  // Task for enabled with non-zero operands
  task enabled_with_nonzero_operands();
    enable = 1;
    opa = 64'h4040000000000000; // 3.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000; // Subtraction operation
    #10; // Wait for one clock cycle

    // Check decomposition
    if (dut.exponent_a !== 11'b10000000001) // Exponent of 3.0
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch");
    if (dut.mantissa_a !== 52'b1000000000000000000000000000000000000000000000000000000000000000) // Mantissa of 3.0
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch");
    if (dut.exponent_b !== 11'b10000000000) // Exponent of 2.0
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch");
    if (dut.mantissa_b !== 52'b0000000000000000000000000000000000000000000000000000000000000000) // Mantissa of 2.0
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch");
  endtask

  // Task for enabled with denormal operand
  task enabled_with_denormal_operand();
    enable = 1;
    opa = 64'h0000000000000001; // Denormalized number
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000; // Subtraction operation
    #10; // Wait for one clock cycle

    // Check decomposition
    if (dut.exponent_a !== 11'b00000000000) // Exponent of denormalized number
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch");
    if (dut.mantissa_a !== 52'b0000000000000000000000000000000000000000000000000000000000000001) // Mantissa of denormalized number
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch");
    if (dut.exponent_b !== 11'b10000000000) // Exponent of 2.0
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch");
    if (dut.mantissa_b !== 52'b0000000000000000000000000000000000000000000000000000000000000000) // Mantissa of 2.0
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch");
  endtask

  // Task for enabled with zero operand
  task enabled_with_zero_operand();
    enable = 1;
    opa = 64'h0000000000000000; // Zero
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000; // Subtraction operation
    #10; // Wait for one clock cycle

    // Check decomposition
    if (dut.exponent_a !== 11'b00000000000) // Exponent of zero
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch");
    if (dut.mantissa_a !== 52'b0000000000000000000000000000000000000000000000000000000000000000) // Mantissa of zero
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch");
    if (dut.exponent_b !== 11'b10000000000) // Exponent of 2.0
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch");
    if (dut.mantissa_b !== 52'b0000000000000000000000000000000000000000000000000000000000000000) // Mantissa of 2.0
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch");
  endtask

  // Task for pipeline disabled
  task pipeline_disabled();
    rst = 1;
    #10;
    rst = 0;
    enable = 0; // Disable operation
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h3FF0000000000000; // 1.0
    fpu_op = 3'b000; // Subtraction operation
    #10; // Wait for one clock cycle

    // Check that decomposition does not occur
    if (dut.exponent_a !== 11'b0) // Should not change
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a should not change");
    if (dut.mantissa_a !== 52'b0) // Should not change
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a should not change");
    if (dut.exponent_b !== 11'b0) // Should not change
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b should not change");
    if (dut.mantissa_b !== 52'b0) // Should not change
      $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b should not change");
  endtask

endmodule
