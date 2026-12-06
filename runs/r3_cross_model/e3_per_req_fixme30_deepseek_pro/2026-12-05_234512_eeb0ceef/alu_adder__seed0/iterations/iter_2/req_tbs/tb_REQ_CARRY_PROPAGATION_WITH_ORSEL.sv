module tb_REQ_CARRY_PROPAGATION_WITH_ORSEL;

  // Testbench parameters
  localparam ADDER_WIDTH = 8;
  localparam NUM_TESTS = 100;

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

  // Internal expected value tracking
  logic [ADDER_WIDTH - 1 :0] exp_xor_result;
  logic [ADDER_WIDTH - 1 :0] exp_or_result;
  logic [ADDER_WIDTH - 1 :0] exp_and_result;
  logic [ADDER_WIDTH     :0] exp_carry_out;
  logic [ADDER_WIDTH - 1 :0] exp_z;

  // Function to compute expected values based on specification
  // The specification states:
  //   carry_out is ADDER_WIDTH+1 bits wide.
  //   "The LSB of carry_out is initialized with carry_in"
  //   For each bit i (0 to ADDER_WIDTH-1):
  //     When ORsel=1: carry_out[i+1] = x[i] | y[i]
  //     When ORsel=0: carry_out[i+1] = (x[i] & y[i]) | (carry_out[i] & (x[i] | y[i]))
  //   z[i] = XxorY[i] ^ carry_out[i] when XORsel=1
  //   z[i] = XxorY[i]              when XORsel=0
  function automatic void compute_expected(
    input logic [ADDER_WIDTH-1:0] a,
    input logic [ADDER_WIDTH-1:0] b,
    input logic cin,
    input logic or_sel,
    input logic xor_sel
  );
    logic [ADDER_WIDTH-1:0] xxor_y, xand_y, xor_y;
    logic [ADDER_WIDTH:0]   carry;
    integer i;

    // Bitwise operations
    xxor_y = a ^ b;
    xand_y = a & b;
    xor_y  = a | b;

    exp_xor_result = xxor_y;
    exp_or_result  = xor_y;
    exp_and_result = xand_y;

    // Carry chain computation per specification
    carry[0] = cin;
    for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
      if (or_sel == 1'b1) begin
        // OR mode: next carry equals bitwise OR of operand bits
        carry[i+1] = xor_y[i];
      end else begin
        // Normal mode: standard carry recurrence
        carry[i+1] = xand_y[i] | (carry[i] & xor_y[i]);
      end
    end
    exp_carry_out = carry;

    // z computation per specification
    for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
      if (xor_sel == 1'b1) begin
        exp_z[i] = xxor_y[i] ^ carry[i];
      end else begin
        exp_z[i] = xxor_y[i];
      end
    end
  endfunction

  // Task to apply stimulus and check results
  task automatic check_scenario(
    input string                    scenario_name,
    input logic [ADDER_WIDTH-1:0]   a,
    input logic [ADDER_WIDTH-1:0]   b,
    input logic                     cin,
    input logic                     or_sel,
    input logic                     xor_sel
  );
    // Apply inputs
    x        = a;
    y        = b;
    carry_in = cin;
    ORsel    = or_sel;
    XORsel   = xor_sel;

    // Allow combinational logic to settle
    #1;

    // Compute expected values
    compute_expected(a, b, cin, or_sel, xor_sel);

    // Check outputs
    if (xor_result !== exp_xor_result) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: xor_result mismatch. Got %b, expected %b",
             scenario_name, xor_result, exp_xor_result);
    end
    if (or_result !== exp_or_result) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: or_result mismatch. Got %b, expected %b",
             scenario_name, or_result, exp_or_result);
    end
    if (and_result !== exp_and_result) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: and_result mismatch. Got %b, expected %b",
             scenario_name, and_result, exp_and_result);
    end
    if (carry_out !== exp_carry_out) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: carry_out mismatch. Got %b, expected %b",
             scenario_name, carry_out, exp_carry_out);
    end
    if (z !== exp_z) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: z mismatch. Got %b, expected %b",
             scenario_name, z, exp_z);
    end
  endtask

  // Task: normal_carry_generate
  // Both operand bits are 1, so carry is generated regardless of incoming carry
  task automatic test_normal_carry_generate();
    // x=8'hFF, y=8'hFF, carry_in=0, ORsel=0, XORsel=1
    // Expected: carry_out[0]=0, carry_out[1:8]=1 (generate at each bit)
    check_scenario("normal_carry_generate", 8'hFF, 8'hFF, 1'b0, 1'b0, 1'b1);
    // With carry_in=1
    // Expected: carry_out[0]=1, carry_out[1:8]=1
    check_scenario("normal_carry_generate_cin1", 8'hFF, 8'hFF, 1'b1, 1'b0, 1'b1);
  endtask

  // Task: normal_carry_propagate
  // One bit is 1, other is 0, so carry propagates if incoming carry is 1
  task automatic test_normal_carry_propagate();
    // x=8'hAA (10101010), y=8'h55 (01010101)
    // Each bit pair: (1,0) or (0,1) -> XOR=1, AND=0, OR=1 -> propagate
    // carry_in=1: carry_out[0]=1, carry_out[1]=1, carry_out[2]=1, ...
    check_scenario("normal_carry_propagate", 8'hAA, 8'h55, 1'b1, 1'b0, 1'b1);
    // carry_in=0: carry_out[0]=0, carry_out[1]=0, carry_out[2]=0, ...
    check_scenario("normal_carry_propagate_cin0", 8'hAA, 8'h55, 1'b0, 1'b0, 1'b1);
  endtask

  // Task: normal_carry_kill
  // Both bits are 0, so carry is killed regardless of incoming carry
  task automatic test_normal_carry_kill();
    // x=8'h00, y=8'h00, carry_in=1
    // Expected: carry_out[0]=1, carry_out[1:8]=0 (killed at bit 0)
    check_scenario("normal_carry_kill", 8'h00, 8'h00, 1'b1, 1'b0, 1'b1);
    // carry_in=0
    // Expected: carry_out = 9'b000000000
    check_scenario("normal_carry_kill_cin0", 8'h00, 8'h00, 1'b0, 1'b0, 1'b1);
  endtask

  // Task: or_mode_nonzero
  // ORsel=1, so next carry = bitwise OR of operand bits (independent of carry_in)
  task automatic test_or_mode_nonzero();
    // x=8'hA5 (10100101), y=8'h5A (01011010)
    // x|y = 8'hFF (11111111)
    // Expected: carry_out[0]=carry_in, carry_out[1:8]=1
    check_scenario("or_mode_nonzero", 8'hA5, 8'h5A, 1'b0, 1'b1, 1'b1);
    // With carry_in=1: carry_out[0]=1, carry_out[1:8]=1
    check_scenario("or_mode_nonzero_cin1", 8'hA5, 8'h5A, 1'b1, 1'b1, 1'b1);
  endtask

  // Task: or_mode_zero
  // ORsel=1, both operands zero, so next carry = 0
  task automatic test_or_mode_zero();
    // x=8'h00, y=8'h00, carry_in=1
    // Expected: carry_out[0]=1, carry_out[1:8]=0
    check_scenario("or_mode_zero", 8'h00, 8'h00, 1'b1, 1'b1, 1'b1);
    // carry_in=0
    // Expected: carry_out = 9'b000000000
    check_scenario("or_mode_zero_cin0", 8'h00, 8'h00, 1'b0, 1'b1, 1'b1);
  endtask

  // Task: or_mode_without_incoming_carry
  // ORsel=1, verify carry chain is independent of carry_in for bits 1..ADDER_WIDTH
  task automatic test_or_mode_without_incoming_carry();
    // x=8'h0F (00001111), y=8'hF0 (11110000)
    // x|y = 8'hFF (11111111)
    // carry_in=0: carry_out[0]=0, carry_out[1:8]=1
    check_scenario("or_mode_without_incoming_carry", 8'h0F, 8'hF0, 1'b0, 1'b1, 1'b1);
    // carry_in=1: carry_out[0]=1, carry_out[1:8]=1
    check_scenario("or_mode_without_incoming_carry_cin1", 8'h0F, 8'hF0, 1'b1, 1'b1, 1'b1);
  endtask

  // Task: randomized tests for comprehensive coverage
  task automatic test_randomized();
    integer i;
    logic [ADDER_WIDTH-1:0] rand_x, rand_y;
    logic                   rand_cin, rand_orsel, rand_xorsel;
    string                  scenario_name;

    for (i = 0; i < NUM_TESTS; i = i + 1) begin
      rand_x     = $urandom_range(0, (1 << ADDER_WIDTH) - 1);
      rand_y     = $urandom_range(0, (1 << ADDER_WIDTH) - 1);
      rand_cin   = $urandom_range(0, 1);
      rand_orsel = $urandom_range(0, 1);
      rand_xorsel = $urandom_range(0, 1);

      $sformat(scenario_name, "random_test_%0d", i);
      check_scenario(scenario_name, rand_x, rand_y, rand_cin, rand_orsel, rand_xorsel);
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize inputs to known state
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial stabilization
    #10;

    $display("Starting REQ_CARRY_PROPAGATION_WITH_ORSEL tests...");

    // Run directed tests for each scenario
    test_normal_carry_generate();
    test_normal_carry_propagate();
    test_normal_carry_kill();
    test_or_mode_nonzero();
    test_or_mode_zero();
    test_or_mode_without_incoming_carry();

    // Run randomized tests for additional coverage
    test_randomized();

    // All tests passed
    $display("PASS: [REQ_CARRY_PROPAGATION_WITH_ORSEL]");
    $finish;
  end

endmodule
