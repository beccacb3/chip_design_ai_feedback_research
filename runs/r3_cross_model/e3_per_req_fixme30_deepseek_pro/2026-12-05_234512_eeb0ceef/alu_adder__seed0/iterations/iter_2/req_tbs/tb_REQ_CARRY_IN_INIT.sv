module tb_REQ_CARRY_IN_INIT;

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
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b (carry_in=%b, x[0]=%b, y[0]=%b, ORsel=%b, XORsel=%b)",
             scenario_name, carry_out[0], carry_in_val, carry_in_val, x_val[0], y_val[0], ORsel_val, XORsel_val);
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
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: xor_result = %h, expected %h",
             scenario_name, xor_result, expected_xor);
    end
    if (or_result !== expected_or) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: or_result = %h, expected %h",
             scenario_name, or_result, expected_or);
    end
    if (and_result !== expected_and) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: and_result = %h, expected %h",
             scenario_name, and_result, expected_and);
    end

    // Verify carry_out[0] is 0 (carry_in initialization)
    if (carry_out[0] !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected 0 (carry_in=0)",
             scenario_name, carry_out[0]);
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
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: xor_result = %h, expected %h",
             scenario_name, xor_result, expected_xor);
    end
    if (or_result !== expected_or) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: or_result = %h, expected %h",
             scenario_name, or_result, expected_or);
    end
    if (and_result !== expected_and) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: and_result = %h, expected %h",
             scenario_name, and_result, expected_and);
    end

    // Verify carry_out[0] is 1 (carry_in initialization)
    if (carry_out[0] !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected 1 (carry_in=1)",
             scenario_name, carry_out[0]);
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
    $finish;
  end

endmodule
