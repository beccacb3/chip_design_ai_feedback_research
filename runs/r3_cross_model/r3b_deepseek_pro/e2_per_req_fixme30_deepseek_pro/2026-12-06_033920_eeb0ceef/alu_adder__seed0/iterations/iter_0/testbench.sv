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

  // Expected value tracking
  logic [ADDER_WIDTH-1:0] expected_and;

  // Task to apply stimulus and check and_result
  task automatic check_and(
    input string                test_name,
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val
  );
    begin
      // Apply stimulus
      x = x_val;
      y = y_val;
      // Keep other inputs at stable values
      carry_in = 1'b0;
      ORsel    = 1'b0;
      XORsel   = 1'b0;

      // Compute expected value
      expected_and = x_val & y_val;

      // Allow combinational logic to settle
      #10;

      // Check and_result
      if (and_result !== expected_and) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] %s: and_result mismatch. x=0x%0h, y=0x%0h, expected=0x%0h, got=0x%0h",
               test_name, x_val, y_val, expected_and, and_result); end
      end
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize all inputs
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial stabilization
    #10;

    // Test 1: and_operands_nonzero
    // Use non-zero values with various bit patterns
    check_and("and_operands_nonzero", 8'hA5, 8'h5A);

    // Test 2: and_operand_zero
    // One operand is zero, result should be all zeros
    check_and("and_operand_zero", 8'hFF, 8'h00);

    // Test 3: and_all_ones
    // Both operands are all ones, result should be all ones
    check_and("and_all_ones", 8'hFF, 8'hFF);

    // Additional corner case: both operands zero
    check_and("and_both_zero", 8'h00, 8'h00);

    // Additional corner case: alternating bit patterns
    check_and("and_alternating", 8'hAA, 8'h55);

    // All checks passed
    $display("PASS: [REQ_BITWISE_AND]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_BITWISE_OR =====
module tb_REQ_BITWISE_OR;
    reg __req_done = 1'b0;

  // Testbench parameters
  localparam ADDER_WIDTH = 8;
  localparam CLK_PERIOD = 10; // Not strictly needed for combinational, but useful for timing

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

  // Task to apply stimulus and check or_result
  task automatic check_or;
    input [ADDER_WIDTH-1:0] x_val;
    input [ADDER_WIDTH-1:0] y_val;
    input [ADDER_WIDTH-1:0] expected_or;
    input string            scenario_name;
    begin
      // Apply stimulus
      x = x_val;
      y = y_val;
      // Set other inputs to known values (don't care for OR, but avoid X propagation)
      carry_in = 1'b0;
      ORsel    = 1'b0;
      XORsel   = 1'b0;

      // Allow combinational logic to settle
      #1;

      // Check or_result
      if (or_result !== expected_or) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_OR] Scenario '%s': x=%h, y=%h, expected or_result=%h, got %h",
               scenario_name, x_val, y_val, expected_or, or_result); end
      end else begin
        $display("PASS: [REQ_BITWISE_OR] Scenario '%s': x=%h, y=%h, or_result=%h",
                 scenario_name, x_val, y_val, or_result);
      end
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize all inputs to known values
    x = '0;
    y = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial propagation
    #1;

    $display("Starting REQ_BITWISE_OR tests...");

    // Scenario: or_operands_nonzero
    // Test with various non-zero patterns to ensure bitwise OR works correctly
    check_or(8'h0F, 8'hF0, 8'hFF, "or_operands_nonzero_0F_F0");
    check_or(8'h55, 8'hAA, 8'hFF, "or_operands_nonzero_55_AA");
    check_or(8'h12, 8'h34, 8'h36, "or_operands_nonzero_12_34");
    check_or(8'h01, 8'h02, 8'h03, "or_operands_nonzero_01_02");
    check_or(8'h80, 8'h01, 8'h81, "or_operands_nonzero_80_01");

    // Scenario: or_operand_zero
    // Test with one operand zero, the other non-zero
    check_or(8'h00, 8'h00, 8'h00, "or_operand_zero_both_zero");
    check_or(8'h00, 8'hFF, 8'hFF, "or_operand_zero_x_zero");
    check_or(8'hFF, 8'h00, 8'hFF, "or_operand_zero_y_zero");
    check_or(8'h00, 8'hA5, 8'hA5, "or_operand_zero_x_zero_A5");
    check_or(8'h5A, 8'h00, 8'h5A, "or_operand_zero_y_zero_5A");

    // Scenario: or_all_ones
    // Test with all ones on one or both operands
    check_or(8'hFF, 8'hFF, 8'hFF, "or_all_ones_both_FF");
    check_or(8'hFF, 8'h00, 8'hFF, "or_all_ones_x_FF");
    check_or(8'h00, 8'hFF, 8'hFF, "or_all_ones_y_FF");
    check_or(8'hFF, 8'h01, 8'hFF, "or_all_ones_x_FF_y_01");
    check_or(8'h80, 8'hFF, 8'hFF, "or_all_ones_x_80_y_FF");

    // Additional corner cases: alternating bits, single bits
    check_or(8'hAA, 8'h55, 8'hFF, "or_alternating_AA_55");
    check_or(8'h01, 8'h80, 8'h81, "or_single_bits_01_80");
    check_or(8'h7F, 8'h80, 8'hFF, "or_boundary_7F_80");

    // All tests passed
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
    input string                  scenario,
    input [ADDER_WIDTH-1:0]       expected
  );
    if (xor_result !== expected) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_XOR] %s: xor_result = %h, expected = %h",
             scenario, xor_result, expected); end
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
