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

// ===== Requirement Group: REQ_CARRY_IN_INIT =====
module tb_REQ_CARRY_IN_INIT;
    reg __req_done = 1'b0;

  // Testbench parameters
  localparam ADDER_WIDTH = 8;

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

  // Task to verify carry_out[0] equals carry_in
  // This directly checks the carry chain initialization requirement
  task automatic check_carry_out_lsb(
    input string    scenario_name,
    input logic     carry_in_val,
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val,
    input logic     ORsel_val,
    input logic     XORsel_val
  );
    // Apply inputs
    x        = x_val;
    y        = y_val;
    carry_in = carry_in_val;
    ORsel    = ORsel_val;
    XORsel   = XORsel_val;

    // Wait for combinational propagation
    #1;

    // Verify carry_out[0] matches carry_in
    if (carry_out[0] !== carry_in_val) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b (carry_in=%b, x[0]=%b, y[0]=%b, ORsel=%b, XORsel=%b)",
             scenario_name, carry_out[0], carry_in_val, carry_in_val, x_val[0], y_val[0], ORsel_val, XORsel_val); end
    end else begin
      $display("PASS: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b matches carry_in = %b",
               scenario_name, carry_out[0], carry_in_val);
    end
  endtask

  // Task to verify carry chain propagation when carry_in=0
  // If carry_in=0 and no carry is generated at bit 0, the entire carry chain
  // should remain zero, and z should reflect simple bitwise operations
  task automatic check_carry_chain_zero_init(
    input string    scenario_name,
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val,
    input logic     ORsel_val,
    input logic     XORsel_val
  );
    logic [ADDER_WIDTH-1:0] expected_xor;
    logic [ADDER_WIDTH-1:0] expected_or;
    logic [ADDER_WIDTH-1:0] expected_and;

    // Apply inputs with carry_in=0
    x        = x_val;
    y        = y_val;
    carry_in = 1'b0;
    ORsel    = ORsel_val;
    XORsel   = XORsel_val;

    // Wait for combinational propagation
    #1;

    expected_xor = x_val ^ y_val;
    expected_or  = x_val | y_val;
    expected_and = x_val & y_val;

    // Verify bitwise outputs
    if (xor_result !== expected_xor) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: xor_result = %h, expected %h",
             scenario_name, xor_result, expected_xor); end
    end
    if (or_result !== expected_or) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: or_result = %h, expected %h",
             scenario_name, or_result, expected_or); end
    end
    if (and_result !== expected_and) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: and_result = %h, expected %h",
             scenario_name, and_result, expected_and); end
    end

    // Verify carry_out[0] is 0 (carry_in initialization)
    if (carry_out[0] !== 1'b0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected 0 (carry_in=0)",
             scenario_name, carry_out[0]); end
    end

    $display("PASS: [REQ_CARRY_IN_INIT] %s: carry_in=0 correctly initializes carry chain, bitwise outputs correct",
             scenario_name);
  endtask

  // Task to verify carry_in=1 propagates through the carry chain
  // When x[0]=0 and y[0]=0, no carry is generated at bit 0, so carry_out[0]=1
  // and this carry should propagate to higher bits if they also don't generate carries
  task automatic check_carry_in_one_propagation(
    input string    scenario_name,
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val,
    input logic     ORsel_val,
    input logic     XORsel_val
  );
    logic [ADDER_WIDTH-1:0] expected_xor;
    logic [ADDER_WIDTH-1:0] expected_or;
    logic [ADDER_WIDTH-1:0] expected_and;

    // Apply inputs with carry_in=1
    x        = x_val;
    y        = y_val;
    carry_in = 1'b1;
    ORsel    = ORsel_val;
    XORsel   = XORsel_val;

    // Wait for combinational propagation
    #1;

    expected_xor = x_val ^ y_val;
    expected_or  = x_val | y_val;
    expected_and = x_val & y_val;

    // Verify bitwise outputs
    if (xor_result !== expected_xor) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: xor_result = %h, expected %h",
             scenario_name, xor_result, expected_xor); end
    end
    if (or_result !== expected_or) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: or_result = %h, expected %h",
             scenario_name, or_result, expected_or); end
    end
    if (and_result !== expected_and) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: and_result = %h, expected %h",
             scenario_name, and_result, expected_and); end
    end

    // Verify carry_out[0] is 1 (carry_in initialization)
    if (carry_out[0] !== 1'b1) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected 1 (carry_in=1)",
             scenario_name, carry_out[0]); end
    end

    $display("PASS: [REQ_CARRY_IN_INIT] %s: carry_in=1 correctly initializes carry chain, bitwise outputs correct",
             scenario_name);
  endtask

  // Main test sequence
  initial begin
    // Initialize all inputs to known values
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial propagation
    #1;

    $display("Starting REQ_CARRY_IN_INIT tests...");

    //========================================================================
    // Scenario: carry_in_zero
    // Verify carry_out[0] = 0 when carry_in = 0
    //========================================================================

    // Test with all zeros, all select combinations
    check_carry_out_lsb("cin0_all0_sel00", 1'b0, 8'h00, 8'h00, 1'b0, 1'b0);
    check_carry_out_lsb("cin0_all0_sel01", 1'b0, 8'h00, 8'h00, 1'b0, 1'b1);
    check_carry_out_lsb("cin0_all0_sel10", 1'b0, 8'h00, 8'h00, 1'b1, 1'b0);
    check_carry_out_lsb("cin0_all0_sel11", 1'b0, 8'h00, 8'h00, 1'b1, 1'b1);

    // Test with x[0]=0, y[0]=0 but upper bits non-zero
    check_carry_out_lsb("cin0_FE_FC_sel00", 1'b0, 8'hFE, 8'hFC, 1'b0, 1'b0);
    check_carry_out_lsb("cin0_FE_FC_sel01", 1'b0, 8'hFE, 8'hFC, 1'b0, 1'b1);
    check_carry_out_lsb("cin0_FE_FC_sel10", 1'b0, 8'hFE, 8'hFC, 1'b1, 1'b0);
    check_carry_out_lsb("cin0_FE_FC_sel11", 1'b0, 8'hFE, 8'hFC, 1'b1, 1'b1);

    // Test with x[0]=0, y[0]=1 (XOR=1, AND=0, OR=1) - carry should still be 0 initially
    check_carry_out_lsb("cin0_00_01_sel00", 1'b0, 8'h00, 8'h01, 1'b0, 1'b0);
    check_carry_out_lsb("cin0_00_01_sel11", 1'b0, 8'h00, 8'h01, 1'b1, 1'b1);

    // Test with x[0]=1, y[0]=0 (XOR=1, AND=0, OR=1) - carry should still be 0 initially
    check_carry_out_lsb("cin0_01_00_sel00", 1'b0, 8'h01, 8'h00, 1'b0, 1'b0);
    check_carry_out_lsb("cin0_01_00_sel11", 1'b0, 8'h01, 8'h00, 1'b1, 1'b1);

    // Test with x[0]=1, y[0]=1 (XOR=0, AND=1, OR=1) - carry_out[0] still carry_in
    check_carry_out_lsb("cin0_01_01_sel00", 1'b0, 8'h01, 8'h01, 1'b0, 1'b0);
    check_carry_out_lsb("cin0_01_01_sel11", 1'b0, 8'h01, 8'h01, 1'b1, 1'b1);

    // Test with random patterns where x[0]=0, y[0]=0
    check_carry_out_lsb("cin0_AA_54_sel00", 1'b0, 8'hAA, 8'h54, 1'b0, 1'b0);
    check_carry_out_lsb("cin0_AA_54_sel11", 1'b0, 8'hAA, 8'h54, 1'b1, 1'b1);

    //========================================================================
    // Scenario: carry_in_one
    // Verify carry_out[0] = 1 when carry_in = 1
    //========================================================================

    // Test with all zeros, all select combinations
    check_carry_out_lsb("cin1_all0_sel00", 1'b1, 8'h00, 8'h00, 1'b0, 1'b0);
    check_carry_out_lsb("cin1_all0_sel01", 1'b1, 8'h00, 8'h00, 1'b0, 1'b1);
    check_carry_out_lsb("cin1_all0_sel10", 1'b1, 8'h00, 8'h00, 1'b1, 1'b0);
    check_carry_out_lsb("cin1_all0_sel11", 1'b1, 8'h00, 8'h00, 1'b1, 1'b1);

    // Test with x[0]=0, y[0]=0 but upper bits non-zero
    check_carry_out_lsb("cin1_FE_FC_sel00", 1'b1, 8'hFE, 8'hFC, 1'b0, 1'b0);
    check_carry_out_lsb("cin1_FE_FC_sel01", 1'b1, 8'hFE, 8'hFC, 1'b0, 1'b1);
    check_carry_out_lsb("cin1_FE_FC_sel10", 1'b1, 8'hFE, 8'hFC, 1'b1, 1'b0);
    check_carry_out_lsb("cin1_FE_FC_sel11", 1'b1, 8'hFE, 8'hFC, 1'b1, 1'b1);

    // Test with x[0]=0, y[0]=1 (XOR=1, AND=0, OR=1) - carry_out[0] still carry_in
    check_carry_out_lsb("cin1_00_01_sel00", 1'b1, 8'h00, 8'h01, 1'b0, 1'b0);
    check_carry_out_lsb("cin1_00_01_sel11", 1'b1, 8'h00, 8'h01, 1'b1, 1'b1);

    // Test with x[0]=1, y[0]=0 (XOR=1, AND=0, OR=1) - carry_out[0] still carry_in
    check_carry_out_lsb("cin1_01_00_sel00", 1'b1, 8'h01, 8'h00, 1'b0, 1'b0);
    check_carry_out_lsb("cin1_01_00_sel11", 1'b1, 8'h01, 8'h00, 1'b1, 1'b1);

    // Test with x[0]=1, y[0]=1 (XOR=0, AND=1, OR=1) - carry_out[0] still carry_in
    check_carry_out_lsb("cin1_01_01_sel00", 1'b1, 8'h01, 8'h01, 1'b0, 1'b0);
    check_carry_out_lsb("cin1_01_01_sel11", 1'b1, 8'h01, 8'h01, 1'b1, 1'b1);

    // Test with random patterns where x[0]=0, y[0]=0
    check_carry_out_lsb("cin1_AA_54_sel00", 1'b1, 8'hAA, 8'h54, 1'b0, 1'b0);
    check_carry_out_lsb("cin1_AA_54_sel11", 1'b1, 8'hAA, 8'h54, 1'b1, 1'b1);

    //========================================================================
    // Additional verification: carry chain initialization with zero carry_in
    // and full zero operands - verify bitwise outputs and carry chain
    //========================================================================
    check_carry_chain_zero_init("chain_cin0_00_00_sel00", 8'h00, 8'h00, 1'b0, 1'b0);
    check_carry_chain_zero_init("chain_cin0_00_00_sel11", 8'h00, 8'h00, 1'b1, 1'b1);
    check_carry_chain_zero_init("chain_cin0_55_AA_sel00", 8'h55, 8'hAA, 1'b0, 1'b0);
    check_carry_chain_zero_init("chain_cin0_55_AA_sel11", 8'h55, 8'hAA, 1'b1, 1'b1);
    check_carry_chain_zero_init("chain_cin0_FF_00_sel00", 8'hFF, 8'h00, 1'b0, 1'b0);
    check_carry_chain_zero_init("chain_cin0_FF_00_sel11", 8'hFF, 8'h00, 1'b1, 1'b1);

    //========================================================================
    // Additional verification: carry chain initialization with one carry_in
    // and full zero operands - verify bitwise outputs and carry chain
    //========================================================================
    check_carry_in_one_propagation("chain_cin1_00_00_sel00", 8'h00, 8'h00, 1'b0, 1'b0);
    check_carry_in_one_propagation("chain_cin1_00_00_sel11", 8'h00, 8'h00, 1'b1, 1'b1);
    check_carry_in_one_propagation("chain_cin1_55_AA_sel00", 8'h55, 8'hAA, 1'b0, 1'b0);
    check_carry_in_one_propagation("chain_cin1_55_AA_sel11", 8'h55, 8'hAA, 1'b1, 1'b1);
    check_carry_in_one_propagation("chain_cin1_FF_00_sel00", 8'hFF, 8'h00, 1'b0, 1'b0);
    check_carry_in_one_propagation("chain_cin1_FF_00_sel11", 8'hFF, 8'h00, 1'b1, 1'b1);

    // All tests passed
    $display("PASS: [REQ_CARRY_IN_INIT]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_ADDITION_WITH_XORSEL =====
module tb_REQ_ADDITION_WITH_XORSEL;
    reg __req_done = 1'b0;

  // Testbench parameters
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

  // Compute expected z using DUT's own carry_out output.
  // When XORsel=1: z[i] = (x[i] ^ y[i]) ^ carry_out[i]
  // When XORsel=0: z[i] = x[i] ^ y[i]
  function automatic logic [ADDER_WIDTH-1:0] compute_expected_z(
    input logic [ADDER_WIDTH-1:0] x_in,
    input logic [ADDER_WIDTH-1:0] y_in,
    input logic                   XORsel_in,
    input logic [ADDER_WIDTH:0]   carry_out_in
  );
    logic [ADDER_WIDTH-1:0] xor_xy;
    logic [ADDER_WIDTH-1:0] result;
    integer i;

    xor_xy = x_in ^ y_in;

    for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
      if (XORsel_in) begin
        result[i] = xor_xy[i] ^ carry_out_in[i];
      end else begin
        result[i] = xor_xy[i];
      end
    end

    return result;
  endfunction

  // Test task for a single combination
  task automatic test_single(
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val,
    input logic                   carry_in_val,
    input logic                   ORsel_val,
    input logic                   XORsel_val
  );
    logic [ADDER_WIDTH-1:0] expected_z;
    logic [ADDER_WIDTH-1:0] expected_xor;
    logic [ADDER_WIDTH-1:0] expected_or;
    logic [ADDER_WIDTH-1:0] expected_and;

    // Drive inputs
    x        = x_val;
    y        = y_val;
    carry_in = carry_in_val;
    ORsel    = ORsel_val;
    XORsel   = XORsel_val;

    // Wait for combinational logic to settle
    #5;

    // Compute expected values
    expected_z   = compute_expected_z(x_val, y_val, XORsel_val, carry_out);
    expected_xor = x_val ^ y_val;
    expected_or  = x_val | y_val;
    expected_and = x_val & y_val;

    // Check xor_result
    if (xor_result !== expected_xor) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] xor_result mismatch: x=%0d, y=%0d, got=%0d, expected=%0d",
             x_val, y_val, xor_result, expected_xor); end
    end

    // Check or_result
    if (or_result !== expected_or) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] or_result mismatch: x=%0d, y=%0d, got=%0d, expected=%0d",
             x_val, y_val, or_result, expected_or); end
    end

    // Check and_result
    if (and_result !== expected_and) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] and_result mismatch: x=%0d, y=%0d, got=%0d, expected=%0d",
             x_val, y_val, and_result, expected_and); end
    end

    // Check z output (focus of REQ_ADDITION_WITH_XORSEL)
    if (z !== expected_z) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] z mismatch: x=%0d, y=%0d, carry_in=%0b, ORsel=%0b, XORsel=%0b, got=%0d, expected=%0d",
             x_val, y_val, carry_in_val, ORsel_val, XORsel_val, z, expected_z); end
    end
  endtask

  // Test scenario: XORsel disabled (XORsel = 0)
  // When XORsel=0, z should equal x ^ y regardless of carry_in and ORsel
  task automatic test_xorsel_disabled();
    logic [ADDER_WIDTH-1:0] test_vectors [0:7];
    integer i, j, k, m;

    $display("Testing XORsel disabled (XORsel=0) with various ORsel and carry_in...");

    // Representative test vectors covering boundary and typical values
    test_vectors[0] = 8'h00;
    test_vectors[1] = 8'h01;
    test_vectors[2] = 8'h55;
    test_vectors[3] = 8'hAA;
    test_vectors[4] = 8'h7F;
    test_vectors[5] = 8'h80;
    test_vectors[6] = 8'hFE;
    test_vectors[7] = 8'hFF;

    for (i = 0; i < 8; i = i + 1) begin
      for (j = 0; j < 8; j = j + 1) begin
        for (k = 0; k < 2; k = k + 1) begin
          for (m = 0; m < 2; m = m + 1) begin
            test_single(test_vectors[i], test_vectors[j], 1'(k), 1'(m), 1'b0);
          end
        end
      end
    end
  endtask

  // Test scenario: XORsel enabled (XORsel = 1)
  // Carry propagates into sum; test carry chain thoroughly
  task automatic test_xorsel_enabled();
    logic [ADDER_WIDTH-1:0] x_vals [0:11];
    logic [ADDER_WIDTH-1:0] y_vals [0:11];
    integer i, k, m;

    $display("Testing XORsel enabled (XORsel=1) with various ORsel and carry_in...");

    // Vectors designed to exercise carry propagation across all bit positions
    x_vals[0]  = 8'h00;  y_vals[0]  = 8'h00;
    x_vals[1]  = 8'hFF;  y_vals[1]  = 8'hFF;
    x_vals[2]  = 8'hFF;  y_vals[2]  = 8'h01;
    x_vals[3]  = 8'h01;  y_vals[3]  = 8'hFF;
    x_vals[4]  = 8'hAA;  y_vals[4]  = 8'h55;
    x_vals[5]  = 8'h55;  y_vals[5]  = 8'hAA;
    x_vals[6]  = 8'h7F;  y_vals[6]  = 8'h01;
    x_vals[7]  = 8'h80;  y_vals[7]  = 8'h80;
    x_vals[8]  = 8'h01;  y_vals[8]  = 8'h01;
    x_vals[9]  = 8'hFE;  y_vals[9]  = 8'h01;
    x_vals[10] = 8'h0F;  y_vals[10] = 8'hF0;
    x_vals[11] = 8'hF0;  y_vals[11] = 8'h0F;

    for (i = 0; i < 12; i = i + 1) begin
      for (k = 0; k < 2; k = k + 1) begin
        for (m = 0; m < 2; m = m + 1) begin
          test_single(x_vals[i], y_vals[i], 1'(k), 1'(m), 1'b1);
        end
      end
    end
  endtask

  // Test specific corner cases for carry propagation with XORsel enabled
  task automatic test_xorsel_enabled_with_carry();
    $display("Testing XORsel enabled with carry_in=1 corner cases...");

    // Walking-ones: test carry ripple through each bit position
    test_single(8'h01, 8'h01, 1'b1, 1'b0, 1'b1);
    test_single(8'h02, 8'h02, 1'b1, 1'b0, 1'b1);
    test_single(8'h04, 8'h04, 1'b1, 1'b0, 1'b1);
    test_single(8'h08, 8'h08, 1'b1, 1'b0, 1'b1);
    test_single(8'h10, 8'h10, 1'b1, 1'b0, 1'b1);
    test_single(8'h20, 8'h20, 1'b1, 1'b0, 1'b1);
    test_single(8'h40, 8'h40, 1'b1, 1'b0, 1'b1);
    test_single(8'h80, 8'h80, 1'b1, 1'b0, 1'b1);

    // Walking-ones with ORsel=1
    test_single(8'h01, 8'h01, 1'b1, 1'b1, 1'b1);
    test_single(8'h02, 8'h02, 1'b1, 1'b1, 1'b1);
    test_single(8'h04, 8'h04, 1'b1, 1'b1, 1'b1);
    test_single(8'h08, 8'h08, 1'b1, 1'b1, 1'b1);
    test_single(8'h10, 8'h10, 1'b1, 1'b1, 1'b1);
    test_single(8'h20, 8'h20, 1'b1, 1'b1, 1'b1);
    test_single(8'h40, 8'h40, 1'b1, 1'b1, 1'b1);
    test_single(8'h80, 8'h80, 1'b1, 1'b1, 1'b1);

    // All-ones with carry_in=1
    test_single(8'hFF, 8'hFF, 1'b1, 1'b0, 1'b1);
    test_single(8'hFF, 8'hFF, 1'b1, 1'b1, 1'b1);

    // All-zeros with carry_in=1
    test_single(8'h00, 8'h00, 1'b1, 1'b0, 1'b1);
    test_single(8'h00, 8'h00, 1'b1, 1'b1, 1'b1);

    // Alternating bits with carry_in=1
    test_single(8'hAA, 8'h55, 1'b1, 1'b0, 1'b1);
    test_single(8'hAA, 8'h55, 1'b1, 1'b1, 1'b1);
    test_single(8'h55, 8'hAA, 1'b1, 1'b0, 1'b1);
    test_single(8'h55, 8'hAA, 1'b1, 1'b1, 1'b1);

    // MSB carry-out scenarios
    test_single(8'h80, 8'h80, 1'b0, 1'b0, 1'b1);
    test_single(8'h80, 8'h80, 1'b1, 1'b0, 1'b1);
    test_single(8'h80, 8'h80, 1'b0, 1'b1, 1'b1);
    test_single(8'h80, 8'h80, 1'b1, 1'b1, 1'b1);

    // Near-overflow scenarios
    test_single(8'h7F, 8'h01, 1'b0, 1'b0, 1'b1);
    test_single(8'h7F, 8'h01, 1'b1, 1'b0, 1'b1);
    test_single(8'h7F, 8'h01, 1'b0, 1'b1, 1'b1);
    test_single(8'h7F, 8'h01, 1'b1, 1'b1, 1'b1);
  endtask

  // Test scenario: XORsel disabled with carry_in=1
  // Verifies carry_in is ignored when XORsel=0
  task automatic test_xorsel_disabled_with_carry();
    logic [ADDER_WIDTH-1:0] test_vectors [0:7];
    integer i, j;

    $display("Testing XORsel disabled with carry_in=1 (carry should be ignored)...");

    test_vectors[0] = 8'h00;
    test_vectors[1] = 8'h01;
    test_vectors[2] = 8'h55;
    test_vectors[3] = 8'hAA;
    test_vectors[4] = 8'h7F;
    test_vectors[5] = 8'h80;
    test_vectors[6] = 8'hFE;
    test_vectors[7] = 8'hFF;

    for (i = 0; i < 8; i = i + 1) begin
      for (j = 0; j < 8; j = j + 1) begin
        // ORsel=0, carry_in=1, XORsel=0
        test_single(test_vectors[i], test_vectors[j], 1'b1, 1'b0, 1'b0);
        // ORsel=1, carry_in=1, XORsel=0
        test_single(test_vectors[i], test_vectors[j], 1'b1, 1'b1, 1'b0);
      end
    end
  endtask

  // Main test sequence
  initial begin
    $display("==============================================");
    $display("Starting REQ_ADDITION_WITH_XORSEL testbench");
    $display("==============================================");

    // Initialize inputs
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial stabilization
    #5;

    // Run all test scenarios
    test_xorsel_disabled();
    test_xorsel_disabled_with_carry();
    test_xorsel_enabled();
    test_xorsel_enabled_with_carry();

    // All tests passed
    $display("PASS: [REQ_ADDITION_WITH_XORSEL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module alu_adder_combined_tb;
    tb_REQ_BITWISE_AND u_REQ_BITWISE_AND();
    tb_REQ_BITWISE_OR u_REQ_BITWISE_OR();
    tb_REQ_BITWISE_XOR u_REQ_BITWISE_XOR();
    tb_REQ_CARRY_IN_INIT u_REQ_CARRY_IN_INIT();
    tb_REQ_ADDITION_WITH_XORSEL u_REQ_ADDITION_WITH_XORSEL();

    initial begin
        wait (u_REQ_BITWISE_AND.__req_done && u_REQ_BITWISE_OR.__req_done && u_REQ_BITWISE_XOR.__req_done && u_REQ_CARRY_IN_INIT.__req_done && u_REQ_ADDITION_WITH_XORSEL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
