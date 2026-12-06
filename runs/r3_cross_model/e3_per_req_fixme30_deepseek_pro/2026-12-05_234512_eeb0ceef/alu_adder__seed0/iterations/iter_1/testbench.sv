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

  // Task to apply inputs and check and_result
  task automatic check_and_result(
    input string                test_name,
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val,
    input logic [ADDER_WIDTH-1:0] expected_and
  );
    // Apply stimulus
    x = x_val;
    y = y_val;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Allow combinational logic to settle
    #1;

    // Check and_result
    if (and_result !== expected_and) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] %s: and_result = %h, expected = %h",
             test_name, and_result, expected_and); end
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize inputs
    x = '0;
    y = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial propagation
    #1;

    // Test 1: and_operands_nonzero
    // Use non-zero values with various bit patterns
    check_and_result(
      "and_operands_nonzero",
      8'b1010_1100,  // x
      8'b1110_0110,  // y
      8'b1010_0100   // expected AND
    );

    // Test 2: and_operand_zero
    // One operand is zero, result should be all zeros
    check_and_result(
      "and_operand_zero",
      8'b0000_0000,  // x
      8'b1010_1100,  // y
      8'b0000_0000   // expected AND
    );

    // Test 3: and_all_ones
    // Both operands are all ones, result should be all ones
    check_and_result(
      "and_all_ones",
      8'b1111_1111,  // x
      8'b1111_1111,  // y
      8'b1111_1111   // expected AND
    );

    // Additional corner case: both operands zero
    check_and_result(
      "and_both_zero",
      8'b0000_0000,  // x
      8'b0000_0000,  // y
      8'b0000_0000   // expected AND
    );

    // Additional corner case: alternating bits
    check_and_result(
      "and_alternating",
      8'b0101_0101,  // x
      8'b1010_1010,  // y
      8'b0000_0000   // expected AND
    );

    // All tests passed
    $display("PASS: [REQ_BITWISE_AND]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_BITWISE_OR =====
module tb_REQ_BITWISE_OR;
    reg __req_done = 1'b0;

  // ---------------------------------------------------------------------------
  // Parameters and constants
  // ---------------------------------------------------------------------------
  localparam ADDER_WIDTH = 8;
  localparam CLK_PERIOD   = 10;  // not strictly needed for combinational checks,
                                 // but used for stimulus timing

  // ---------------------------------------------------------------------------
  // DUT signals
  // ---------------------------------------------------------------------------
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

  // ---------------------------------------------------------------------------
  // DUT instantiation
  // ---------------------------------------------------------------------------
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

  // ---------------------------------------------------------------------------
  // Helper function: compute expected bitwise OR
  // ---------------------------------------------------------------------------
  function automatic logic [ADDER_WIDTH-1:0] expected_or(
    input logic [ADDER_WIDTH-1:0] a,
    input logic [ADDER_WIDTH-1:0] b
  );
    expected_or = a | b;
  endfunction

  // ---------------------------------------------------------------------------
  // Check task: compare or_result against expected value
  // ---------------------------------------------------------------------------
  task automatic check_or_result(
    input string        scenario,
    input logic [ADDER_WIDTH-1:0] exp_val
  );
    // Allow a small propagation delay for combinational logic
    #1;
    if (or_result !== exp_val) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_OR] Scenario '%s': or_result = %h, expected = %h",
             scenario, or_result, exp_val); end
    end
  endtask

  // ---------------------------------------------------------------------------
  // Stimulus task: apply inputs and check or_result
  // ---------------------------------------------------------------------------
  task automatic apply_and_check(
    input string        scenario,
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val
  );
    logic [ADDER_WIDTH-1:0] exp;
    x <= x_val;
    y <= y_val;
    // Keep other inputs at inactive values; they should not affect or_result
    carry_in <= 1'b0;
    ORsel    <= 1'b0;
    XORsel   <= 1'b0;
    #(CLK_PERIOD);
    exp = expected_or(x_val, y_val);
    check_or_result(scenario, exp);
  endtask

  // ---------------------------------------------------------------------------
  // Main test sequence
  // ---------------------------------------------------------------------------
  initial begin
    // Initialize all inputs to known values
    x        <= '0;
    y        <= '0;
    carry_in <= 1'b0;
    ORsel    <= 1'b0;
    XORsel   <= 1'b0;

    // Wait for initial propagation
    #(CLK_PERIOD);

    // -----------------------------------------------------------------------
    // Scenario: or_operands_nonzero
    // -----------------------------------------------------------------------
    apply_and_check("or_operands_nonzero_a", 8'hA5, 8'h5A);
    apply_and_check("or_operands_nonzero_b", 8'h33, 8'h0F);
    apply_and_check("or_operands_nonzero_c", 8'hF0, 8'h0F);
    apply_and_check("or_operands_nonzero_d", 8'h12, 8'h34);

    // -----------------------------------------------------------------------
    // Scenario: or_operand_zero
    // -----------------------------------------------------------------------
    apply_and_check("or_operand_zero_x_zero", 8'h00, 8'hFF);
    apply_and_check("or_operand_zero_y_zero", 8'hFF, 8'h00);
    apply_and_check("or_operand_zero_both_zero", 8'h00, 8'h00);

    // -----------------------------------------------------------------------
    // Scenario: or_all_ones
    // -----------------------------------------------------------------------
    apply_and_check("or_all_ones_both", 8'hFF, 8'hFF);
    apply_and_check("or_all_ones_x_ones", 8'hFF, 8'h00);
    apply_and_check("or_all_ones_y_ones", 8'h00, 8'hFF);

    // -----------------------------------------------------------------------
    // Additional corner: toggle ORsel and XORsel to ensure they do not
    // corrupt or_result (spec says or_result is purely combinational from x,y)
    // -----------------------------------------------------------------------
    x        <= 8'hA5;
    y        <= 8'h5A;
    carry_in <= 1'b1;
    ORsel    <= 1'b1;
    XORsel   <= 1'b1;
    #(CLK_PERIOD);
    check_or_result("or_sel_toggled", expected_or(8'hA5, 8'h5A));

    // -----------------------------------------------------------------------
    // All checks passed
    // -----------------------------------------------------------------------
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
    input string        scenario,
    input logic [ADDER_WIDTH-1:0] expected
  );
    // Allow combinational propagation delay
    #1;
    if (xor_result !== expected) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_XOR] %s: xor_result = %h, expected = %h",
             scenario, xor_result, expected); end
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
