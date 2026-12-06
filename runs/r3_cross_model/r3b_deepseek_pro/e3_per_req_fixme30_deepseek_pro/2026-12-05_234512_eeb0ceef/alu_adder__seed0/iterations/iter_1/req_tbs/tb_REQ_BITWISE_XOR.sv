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
    input string        scenario,
    input logic [ADDER_WIDTH-1:0] expected
  );
    // Allow combinational propagation delay
    #1;
    if (xor_result !== expected) begin
      $fatal(1, "FAIL: [REQ_BITWISE_XOR] %s: xor_result = %h, expected = %h",
             scenario, xor_result, expected);
    end
  endtask

  // Task to apply stimulus and check
  task automatic test_xor(
    input string        scenario,
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val,
    input logic [ADDER_WIDTH-1:0] expected
  );
    // Drive inputs away from any potential sampling edge
    x <= x_val;
    y <= y_val;
    // Other inputs held constant (don't care for XOR)
    carry_in <= 1'b0;
    ORsel    <= 1'b0;
    XORsel   <= 1'b0;
    // Wait for combinational settling
    #10;
    check_xor(scenario, expected);
  endtask

  // ============================================================
  // Test procedure
  // ============================================================
  initial begin
    // Initialize all inputs
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;
    #10;

    // ----------------------------------------------------------
    // Scenario: xor_operands_equal
    // When x == y, XOR result should be all zeros
    // ----------------------------------------------------------
    test_xor("xor_operands_equal (all zeros)", 8'h00, 8'h00, 8'h00);
    test_xor("xor_operands_equal (all ones)",  8'hFF, 8'hFF, 8'h00);
    test_xor("xor_operands_equal (pattern)",   8'hA5, 8'hA5, 8'h00);
    test_xor("xor_operands_equal (pattern2)",  8'h5A, 8'h5A, 8'h00);

    // ----------------------------------------------------------
    // Scenario: xor_operands_different
    // When x != y, XOR result should be bitwise XOR
    // ----------------------------------------------------------
    test_xor("xor_operands_different (all ones vs zeros)", 8'hFF, 8'h00, 8'hFF);
    test_xor("xor_operands_different (zeros vs all ones)", 8'h00, 8'hFF, 8'hFF);
    test_xor("xor_operands_different (pattern A5 vs 5A)",  8'hA5, 8'h5A, 8'hFF);
    test_xor("xor_operands_different (pattern 0F vs F0)",  8'h0F, 8'hF0, 8'hFF);
    test_xor("xor_operands_different (pattern 33 vs 55)",  8'h33, 8'h55, 8'h66);
    test_xor("xor_operands_different (pattern 12 vs 34)",  8'h12, 8'h34, 8'h26);

    // ----------------------------------------------------------
    // Scenario: xor_operand_zero
    // When one operand is zero, XOR result should equal the other operand
    // ----------------------------------------------------------
    test_xor("xor_operand_zero (x=0, y=pattern)", 8'h00, 8'hA5, 8'hA5);
    test_xor("xor_operand_zero (x=pattern, y=0)", 8'hA5, 8'h00, 8'hA5);
    test_xor("xor_operand_zero (x=0, y=FF)",      8'h00, 8'hFF, 8'hFF);
    test_xor("xor_operand_zero (x=FF, y=0)",      8'hFF, 8'h00, 8'hFF);
    test_xor("xor_operand_zero (x=0, y=0)",       8'h00, 8'h00, 8'h00);

    // ----------------------------------------------------------
    // Additional corner: verify combinational update
    // Change x and y multiple times and verify immediate update
    // ----------------------------------------------------------
    x = 8'h12;
    y = 8'h34;
    #10;
    check_xor("combinational update 1", 8'h26);

    x = 8'hAB;
    y = 8'hCD;
    #10;
    check_xor("combinational update 2", 8'h66);

    x = 8'h00;
    y = 8'h00;
    #10;
    check_xor("combinational update 3", 8'h00);

    // All checks passed
    $display("PASS: [REQ_BITWISE_XOR]");
    $finish;
  end

endmodule
