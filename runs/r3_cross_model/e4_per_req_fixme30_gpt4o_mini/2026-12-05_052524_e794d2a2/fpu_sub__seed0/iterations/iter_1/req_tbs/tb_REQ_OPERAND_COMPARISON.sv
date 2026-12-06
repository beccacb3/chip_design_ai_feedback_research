module tb_REQ_OPERAND_COMPARISON;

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
    test_exponent_a_greater();
    test_exponent_a_equal();
    test_exponent_a_less();
    test_equal_exponent_mantissa_a_greater();
    test_equal_exponent_mantissa_a_equal();
    test_equal_exponent_mantissa_a_less();

    $display("PASS: [REQ_OPERAND_COMPARISON]");
    $finish;
  end

  // Task to test exponent_a greater than exponent_b
  task test_exponent_a_greater();
    opa = 64'h4120000000000000; // 10.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD); // Wait for the DUT to process
    enable = 0;
    #(CLK_PERIOD); // Allow output to settle

    if (dut.sign != 0 || diff_2 != 56'h00000000000000 || exponent_2 != 11'h000) begin
      $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Unexpected output for exponent_a greater");
    end
  endtask

  // Task to test exponent_a equal to exponent_b
  task test_exponent_a_equal();
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD); // Wait for the DUT to process
    enable = 0;
    #(CLK_PERIOD); // Allow output to settle

    if (dut.sign != 0 || diff_2 != 56'h00000000000000 || exponent_2 != 11'h000) begin
      $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Unexpected output for exponent_a equal");
    end
  endtask

  // Task to test exponent_a less than exponent_b
  task test_exponent_a_less();
    opa = 64'h3f80000000000000; // 1.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD); // Wait for the DUT to process
    enable = 0;
    #(CLK_PERIOD); // Allow output to settle

    if (dut.sign != 1 || diff_2 != 56'h00000000000000 || exponent_2 != 11'h000) begin
      $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Unexpected output for exponent_a less");
    end
  endtask

  // Task to test equal exponent with mantissa_a greater
  task test_equal_exponent_mantissa_a_greater();
    opa = 64'h4020000000000000; // 4.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD); // Wait for the DUT to process
    enable = 0;
    #(CLK_PERIOD); // Allow output to settle

    if (dut.sign != 0 || diff_2 != 56'h00000000000000 || exponent_2 != 11'h000) begin
      $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Unexpected output for equal exponent mantissa_a greater");
    end
  endtask

  // Task to test equal exponent and equal mantissa
  task test_equal_exponent_mantissa_a_equal();
    opa = 64'h4000000000000000; // 2.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD); // Wait for the DUT to process
    enable = 0;
    #(CLK_PERIOD); // Allow output to settle

    if (dut.sign != 0 || diff_2 != 56'h00000000000000 || exponent_2 != 11'h000) begin
      $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Unexpected output for equal exponent mantissa_a equal");
    end
  endtask

  // Task to test equal exponent with mantissa_a less
  task test_equal_exponent_mantissa_a_less();
    opa = 64'h3f80000000000000; // 1.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000;
    enable = 1;
    #(CLK_PERIOD); // Wait for the DUT to process
    enable = 0;
    #(CLK_PERIOD); // Allow output to settle

    if (dut.sign != 1 || diff_2 != 56'h00000000000000 || exponent_2 != 11'h000) begin
      $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Unexpected output for equal exponent mantissa_a less");
    end
  endtask

endmodule
