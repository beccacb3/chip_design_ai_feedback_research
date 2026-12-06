`timescale 1ns/1ps

// ===== Requirement Group: REQ_BITWISE_AND =====
module tb_REQ_BITWISE_AND;
    reg __req_done = 1'b0;

  // Testbench parameters
  localparam ADDER_WIDTH = 8;
  localparam NUM_TESTS = 3;

  // DUT signals
  logic [ADDER_WIDTH-1:0] x;
  logic [ADDER_WIDTH-1:0] y;
  logic                   carry_in;
  logic                   ORsel;
  logic                   XORsel;
  logic [ADDER_WIDTH:0]   carry_out;
  logic [ADDER_WIDTH-1:0] xor_result;
  logic [ADDER_WIDTH-1:0] or_result;
  logic [ADDER_WIDTH-1:0] and_result;
  logic [ADDER_WIDTH-1:0] z;

  // Expected value tracking
  logic [ADDER_WIDTH-1:0] expected_and;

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

  // Task to apply stimulus and check and_result
  task automatic check_and_result(
    input string        test_name,
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val
  );
    begin
      // Apply stimulus
      x = x_val;
      y = y_val;
      // Set other inputs to known values (don't care for AND, but avoid X)
      carry_in = 1'b0;
      ORsel    = 1'b0;
      XORsel   = 1'b0;

      // Compute expected result
      expected_and = x_val & y_val;

      // Allow combinational logic to settle
      #1;

      // Check and_result
      if (and_result !== expected_and) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] %s: and_result mismatch. x=0x%0h, y=0x%0h, expected=0x%0h, got=0x%0h",
               test_name, x_val, y_val, expected_and, and_result); end
      end
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize inputs
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial propagation
    #1;

    // Test 1: and_operands_nonzero
    // Use non-zero values with various bit patterns
    check_and_result("and_operands_nonzero", 8'hA5, 8'h5A);

    // Test 2: and_operand_zero
    // One operand is zero, result should be all zeros
    check_and_result("and_operand_zero_x", 8'h00, 8'hFF);
    check_and_result("and_operand_zero_y", 8'hFF, 8'h00);
    check_and_result("and_operand_zero_both", 8'h00, 8'h00);

    // Test 3: and_all_ones
    // Both operands are all ones, result should be all ones
    check_and_result("and_all_ones", {ADDER_WIDTH{1'b1}}, {ADDER_WIDTH{1'b1}});

    // Additional corner case: alternating bit patterns
    check_and_result("and_alternating", 8'hAA, 8'h55);

    // All tests passed
    $display("PASS: [REQ_BITWISE_AND]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_BITWISE_OR =====
module tb_REQ_BITWISE_OR;
    reg __req_done = 1'b0;

  // Testbench parameters
  localparam ADDER_WIDTH = 8;
  localparam NUM_TESTS = 3;

  // DUT signals
  logic [ADDER_WIDTH-1:0] x;
  logic [ADDER_WIDTH-1:0] y;
  logic                   carry_in;
  logic                   ORsel;
  logic                   XORsel;
  logic [ADDER_WIDTH-1:0] xor_result;
  logic [ADDER_WIDTH-1:0] or_result;
  logic [ADDER_WIDTH-1:0] and_result;
  logic [ADDER_WIDTH:0]   carry_out;
  logic [ADDER_WIDTH-1:0] z;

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

  // Task to check or_result
  task automatic check_or_result(
    input string        test_name,
    input [ADDER_WIDTH-1:0] expected
  );
    begin
      // Allow combinational propagation
      #1;
      if (or_result !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_OR] %s: or_result = %h, expected = %h",
               test_name, or_result, expected); end
      end
    end
  endtask

  // Task to apply inputs and check
  task automatic test_or(
    input string        test_name,
    input [ADDER_WIDTH-1:0] x_val,
    input [ADDER_WIDTH-1:0] y_val
  );
    reg [ADDER_WIDTH-1:0] expected;
    begin
      x = x_val;
      y = y_val;
      // Other inputs set to neutral values
      carry_in = 1'b0;
      ORsel    = 1'b0;
      XORsel   = 1'b0;

      expected = x_val | y_val;
      check_or_result(test_name, expected);
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize inputs
    x = {ADDER_WIDTH{1'b0}};
    y = {ADDER_WIDTH{1'b0}};
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial propagation
    #10;

    // Test 1: or_operands_nonzero
    test_or("or_operands_nonzero", 8'h55, 8'hAA);

    // Test 2: or_operand_zero
    test_or("or_operand_zero", 8'h00, 8'hFF);
    test_or("or_operand_zero_rev", 8'hFF, 8'h00);

    // Test 3: or_all_ones
    test_or("or_all_ones", 8'hFF, 8'hFF);

    // Additional corner: both zero
    test_or("or_both_zero", 8'h00, 8'h00);

    // Additional corner: random patterns
    test_or("or_random_1", 8'hA5, 8'h5A);
    test_or("or_random_2", 8'h0F, 8'hF0);
    test_or("or_random_3", 8'h33, 8'hCC);

    $display("PASS: [REQ_BITWISE_OR]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_BITWISE_XOR =====
module tb_REQ_BITWISE_XOR;
    reg __req_done = 1'b0;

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
    input string                    scenario,
    input [ADDER_WIDTH-1:0]         exp_xor
  );
    if (xor_result !== exp_xor) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_XOR] %s: xor_result = %h, expected = %h",
             scenario, xor_result, exp_xor); end
    end
  endtask

  // Task to apply stimulus and check
  task automatic apply_and_check(
    input string                    scenario,
    input [ADDER_WIDTH-1:0]         x_val,
    input [ADDER_WIDTH-1:0]         y_val,
    input [ADDER_WIDTH-1:0]         exp_xor
  );
    // Drive inputs
    x <= x_val;
    y <= y_val;
    // Allow combinational propagation
    #1;
    check_xor(scenario, exp_xor);
  endtask

  // Main test sequence
  initial begin
    // Initialize control signals (not directly relevant to XOR, but must be driven)
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;
    x        = '0;
    y        = '0;
    #1;

    // ------------------------------------------------------------
    // Scenario: xor_operands_equal
    // When x == y, XOR result should be all zeros
    // ------------------------------------------------------------
    apply_and_check("xor_operands_equal (all zeros)", 8'h00, 8'h00, 8'h00);
    apply_and_check("xor_operands_equal (all ones)",  8'hFF, 8'hFF, 8'h00);
    apply_and_check("xor_operands_equal (pattern)",   8'hA5, 8'hA5, 8'h00);
    apply_and_check("xor_operands_equal (alternating)", 8'h55, 8'h55, 8'h00);

    // ------------------------------------------------------------
    // Scenario: xor_operands_different
    // When x != y, XOR result should be bitwise XOR
    // ------------------------------------------------------------
    apply_and_check("xor_operands_different (complement)", 8'hFF, 8'h00, 8'hFF);
    apply_and_check("xor_operands_different (pattern1)",   8'hA5, 8'h5A, 8'hFF);
    apply_and_check("xor_operands_different (pattern2)",   8'h0F, 8'hF0, 8'hFF);
    apply_and_check("xor_operands_different (mixed)",      8'h12, 8'h34, 8'h12 ^ 8'h34);
    apply_and_check("xor_operands_different (single bit)", 8'h01, 8'h03, 8'h02);

    // ------------------------------------------------------------
    // Scenario: xor_operand_zero
    // When one operand is zero, XOR result should equal the other operand
    // ------------------------------------------------------------
    apply_and_check("xor_operand_zero (x=0)", 8'h00, 8'hA5, 8'hA5);
    apply_and_check("xor_operand_zero (y=0)", 8'hA5, 8'h00, 8'hA5);
    apply_and_check("xor_operand_zero (x=0, y=FF)", 8'h00, 8'hFF, 8'hFF);
    apply_and_check("xor_operand_zero (x=FF, y=0)", 8'hFF, 8'h00, 8'hFF);
    apply_and_check("xor_operand_zero (both zero)", 8'h00, 8'h00, 8'h00);

    // ------------------------------------------------------------
    // Additional corner: toggle inputs to verify combinational update
    // ------------------------------------------------------------
    x <= 8'h55;
    y <= 8'hAA;
    #1;
    check_xor("combinational update 1", 8'h55 ^ 8'hAA);

    x <= 8'h12;
    y <= 8'h34;
    #1;
    check_xor("combinational update 2", 8'h12 ^ 8'h34);

    x <= 8'h00;
    y <= 8'h00;
    #1;
    check_xor("combinational update 3", 8'h00);

    // All checks passed
    $display("PASS: [REQ_BITWISE_XOR]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module alu_adder_combined_tb;
    tb_REQ_BITWISE_AND u_REQ_BITWISE_AND();
    tb_REQ_BITWISE_OR u_REQ_BITWISE_OR();
    tb_REQ_BITWISE_XOR u_REQ_BITWISE_XOR();

    initial begin
        wait (u_REQ_BITWISE_AND.__req_done && u_REQ_BITWISE_OR.__req_done && u_REQ_BITWISE_XOR.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
