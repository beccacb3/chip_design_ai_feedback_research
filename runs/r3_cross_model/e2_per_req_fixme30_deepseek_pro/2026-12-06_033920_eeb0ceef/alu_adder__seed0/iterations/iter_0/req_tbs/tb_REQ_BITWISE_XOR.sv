module tb_REQ_BITWISE_XOR;

  // DUT parameter
  localparam ADDER_WIDTH = 8;

  // DUT signals
  logic [ADDER_WIDTH - 1 :0] x;
  logic [ADDER_WIDTH - 1 :0] y;
  logic                      carry_in;
  logic                      ORsel;
  logic                      XORsel;
  logic [ADDER_WIDTH - 1 :0] xor_result;
  logic [ADDER_WIDTH - 1 :0] or_result;
  logic [ADDER_WIDTH - 1 :0] and_result;
  logic [ADDER_WIDTH     :0] carry_out;
  logic [ADDER_WIDTH - 1 :0] z;

  // DUT instantiation
  alu_adder #(
    .ADDER_WIDTH(ADDER_WIDTH)
  ) dut (
    .x          (x),
    .y          (y),
    .carry_in   (carry_in),
    .ORsel      (ORsel),
    .XORsel     (XORsel),
    .carry_out  (carry_out),
    .xor_result (xor_result),
    .or_result  (or_result),
    .and_result (and_result),
    .z          (z)
  );

  // Task to check xor_result against expected value
  task automatic check_xor(
    input string                  scenario,
    input [ADDER_WIDTH-1:0]       expected
  );
    if (xor_result !== expected) begin
      $fatal(1, "FAIL: [REQ_BITWISE_XOR] %s: xor_result = %h, expected = %h",
             scenario, xor_result, expected);
    end
  endtask

  // Task to apply stimulus and check
  task automatic apply_and_check(
    input string                  scenario,
    input [ADDER_WIDTH-1:0]       x_val,
    input [ADDER_WIDTH-1:0]       y_val,
    input [ADDER_WIDTH-1:0]       expected_xor
  );
    // Drive inputs
    x = x_val;
    y = y_val;
    // Other inputs held constant (don't care for XOR)
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Allow combinational propagation
    #1;

    // Check XOR result
    check_xor(scenario, expected_xor);
  endtask

  // Main test sequence
  initial begin
    // Initialize all inputs
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial propagation
    #1;

    // ------------------------------------------------------------
    // Scenario: xor_operands_equal
    // When x == y, XOR result should be all zeros
    // ------------------------------------------------------------
    apply_and_check("xor_operands_equal (all zeros)", 8'h00, 8'h00, 8'h00);
    apply_and_check("xor_operands_equal (all ones)",  8'hFF, 8'hFF, 8'h00);
    apply_and_check("xor_operands_equal (pattern)",   8'hA5, 8'hA5, 8'h00);
    apply_and_check("xor_operands_equal (pattern2)",  8'h5A, 8'h5A, 8'h00);

    // ------------------------------------------------------------
    // Scenario: xor_operands_different
    // When x != y, XOR result should be bitwise XOR
    // ------------------------------------------------------------
    apply_and_check("xor_operands_different (complement)", 8'hFF, 8'h00, 8'hFF);
    apply_and_check("xor_operands_different (complement2)", 8'h00, 8'hFF, 8'hFF);
    apply_and_check("xor_operands_different (pattern)",     8'hA5, 8'h5A, 8'hFF);
    apply_and_check("xor_operands_different (pattern2)",    8'h0F, 8'hF0, 8'hFF);
    apply_and_check("xor_operands_different (mixed)",       8'h3C, 8'h55, 8'h69); // 0x3C ^ 0x55 = 0x69
    apply_and_check("xor_operands_different (mixed2)",      8'h12, 8'h34, 8'h26); // 0x12 ^ 0x34 = 0x26

    // ------------------------------------------------------------
    // Scenario: xor_operand_zero
    // When one operand is zero, XOR result should equal the other operand
    // ------------------------------------------------------------
    apply_and_check("xor_operand_zero (x=0)", 8'h00, 8'hA5, 8'hA5);
    apply_and_check("xor_operand_zero (x=0)", 8'h00, 8'hFF, 8'hFF);
    apply_and_check("xor_operand_zero (x=0)", 8'h00, 8'h00, 8'h00);
    apply_and_check("xor_operand_zero (y=0)", 8'hA5, 8'h00, 8'hA5);
    apply_and_check("xor_operand_zero (y=0)", 8'hFF, 8'h00, 8'hFF);
    apply_and_check("xor_operand_zero (y=0)", 8'h00, 8'h00, 8'h00);

    // ------------------------------------------------------------
    // Additional corner: verify combinational update
    // Change x and y dynamically and verify immediate update
    // ------------------------------------------------------------
    x = 8'h55;
    y = 8'h33;
    #1;
    check_xor("combinational update 1", 8'h66); // 0x55 ^ 0x33 = 0x66

    x = 8'h0F;
    y = 8'hF0;
    #1;
    check_xor("combinational update 2", 8'hFF); // 0x0F ^ 0xF0 = 0xFF

    x = 8'hAA;
    y = 8'hAA;
    #1;
    check_xor("combinational update 3", 8'h00); // 0xAA ^ 0xAA = 0x00

    // All checks passed
    $display("PASS: [REQ_BITWISE_XOR]");
    $finish;
  end

endmodule
