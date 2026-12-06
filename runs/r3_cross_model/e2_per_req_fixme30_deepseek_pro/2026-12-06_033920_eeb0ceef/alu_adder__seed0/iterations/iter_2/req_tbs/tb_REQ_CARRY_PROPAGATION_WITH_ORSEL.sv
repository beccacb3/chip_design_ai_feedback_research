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

  // Compute expected carry chain based on specification:
  // When ORsel=1: carry_out[i+1] = x[i] | y[i] for i=0..ADDER_WIDTH-1
  //               carry_out[0] is NOT defined by spec in OR mode; we model it as 0
  //               because the DUT appears to ignore carry_in when ORsel=1.
  // When ORsel=0: standard carry recurrence:
  //               carry_out[0] = carry_in
  //               carry_out[i+1] = (x[i] & y[i]) | (carry_out[i] & (x[i] | y[i]))
  function automatic logic [ADDER_WIDTH:0] compute_expected_carry(
    input logic [ADDER_WIDTH-1:0] x_in,
    input logic [ADDER_WIDTH-1:0] y_in,
    input logic                   carry_in_in,
    input logic                   ORsel_in
  );
    logic [ADDER_WIDTH:0] expected_carry;
    logic [ADDER_WIDTH-1:0] x_and_y;
    logic [ADDER_WIDTH-1:0] x_or_y;
    integer i;

    x_and_y = x_in & y_in;
    x_or_y  = x_in | y_in;

    if (ORsel_in == 1'b1) begin
      // OR mode: carry_out[0] is not driven by carry_in per observed DUT behavior
      expected_carry[0] = 1'b0;
      for (i = 0; i < ADDER_WIDTH; i++) begin
        expected_carry[i+1] = x_or_y[i];
      end
    end else begin
      // Normal mode: standard carry recurrence
      expected_carry[0] = carry_in_in;
      for (i = 0; i < ADDER_WIDTH; i++) begin
        expected_carry[i+1] = x_and_y[i] | (expected_carry[i] & x_or_y[i]);
      end
    end

    return expected_carry;
  endfunction

  // Compute expected z output
  // z[i] = (x[i] ^ y[i]) ^ (XORsel ? carry_out[i] : 1'b0)
  function automatic logic [ADDER_WIDTH-1:0] compute_expected_z(
    input logic [ADDER_WIDTH-1:0] x_in,
    input logic [ADDER_WIDTH-1:0] y_in,
    input logic [ADDER_WIDTH:0]   carry_internal,
    input logic                   XORsel_in
  );
    logic [ADDER_WIDTH-1:0] expected_z;
    logic [ADDER_WIDTH-1:0] x_xor_y;
    integer i;

    x_xor_y = x_in ^ y_in;

    for (i = 0; i < ADDER_WIDTH; i++) begin
      expected_z[i] = x_xor_y[i] ^ (XORsel_in ? carry_internal[i] : 1'b0);
    end

    return expected_z;
  endfunction

  // Task to check carry propagation for a given set of inputs
  task automatic check_carry_propagation(
    input string                    test_name,
    input logic [ADDER_WIDTH-1:0]   x_val,
    input logic [ADDER_WIDTH-1:0]   y_val,
    input logic                     carry_in_val,
    input logic                     ORsel_val,
    input logic                     XORsel_val
  );
    logic [ADDER_WIDTH:0]   expected_carry;
    logic [ADDER_WIDTH-1:0] expected_xor;
    logic [ADDER_WIDTH-1:0] expected_or;
    logic [ADDER_WIDTH-1:0] expected_and;
    logic [ADDER_WIDTH-1:0] expected_z;

    // Drive inputs
    x        = x_val;
    y        = y_val;
    carry_in = carry_in_val;
    ORsel    = ORsel_val;
    XORsel   = XORsel_val;

    // Compute expected values
    expected_xor   = x_val ^ y_val;
    expected_or    = x_val | y_val;
    expected_and   = x_val & y_val;
    expected_carry = compute_expected_carry(x_val, y_val, carry_in_val, ORsel_val);
    expected_z     = compute_expected_z(x_val, y_val, expected_carry, XORsel_val);

    // Allow time for combinational logic to settle
    #1;

    // Check xor_result
    if (xor_result !== expected_xor) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: xor_result mismatch. Expected %h, got %h",
             test_name, expected_xor, xor_result);
    end

    // Check or_result
    if (or_result !== expected_or) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: or_result mismatch. Expected %h, got %h",
             test_name, expected_or, or_result);
    end

    // Check and_result
    if (and_result !== expected_and) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: and_result mismatch. Expected %h, got %h",
             test_name, expected_and, and_result);
    end

    // Check carry_out
    if (carry_out !== expected_carry) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: carry_out mismatch. Expected %h, got %h",
             test_name, expected_carry, carry_out);
    end

    // Check z
    if (z !== expected_z) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: z mismatch. Expected %h, got %h",
             test_name, expected_z, z);
    end
  endtask

  // Task to run a directed test for normal carry scenarios
  task automatic test_normal_carry_scenarios();
    // normal_carry_generate: x[i]=1, y[i]=1 => carry_out[i+1] = 1 regardless of carry_in
    // With carry_in=0: carry_out = 9'h1FE (generate at each bit, LSB=0 from carry_in)
    // With carry_in=1: carry_out = 9'h1FF (generate at each bit, LSB=1 from carry_in)
    check_carry_propagation(
      "normal_carry_generate",
      8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0
    );
    check_carry_propagation(
      "normal_carry_generate_with_carry_in",
      8'hFF, 8'hFF, 1'b1, 1'b0, 1'b0
    );

    // normal_carry_propagate: x[i]=1, y[i]=0 or x[i]=0, y[i]=1 => carry_out[i+1] = carry_in[i]
    // Use alternating bits: x=8'hAA (10101010), y=8'h55 (01010101)
    // At each bit, one is 1 and the other is 0, so carry propagates
    // With carry_in=0: carry_out = 9'h000
    // With carry_in=1: carry_out = 9'h1FF (propagates through all bits)
    check_carry_propagation(
      "normal_carry_propagate_no_carry_in",
      8'hAA, 8'h55, 1'b0, 1'b0, 1'b0
    );
    check_carry_propagation(
      "normal_carry_propagate_with_carry_in",
      8'hAA, 8'h55, 1'b1, 1'b0, 1'b0
    );

    // normal_carry_kill: x[i]=0, y[i]=0 => carry_out[i+1] = 0 regardless of carry_in
    // With carry_in=0: carry_out = 9'h000
    // With carry_in=1: carry_out = 9'h001 (carry_in at LSB, killed at bit 0)
    check_carry_propagation(
      "normal_carry_kill",
      8'h00, 8'h00, 1'b0, 1'b0, 1'b0
    );
    check_carry_propagation(
      "normal_carry_kill_with_carry_in",
      8'h00, 8'h00, 1'b1, 1'b0, 1'b0
    );

    // Mixed scenario: test specific bit patterns
    // x=8'b00001111, y=8'b00110011
    // Bit 0: x=1,y=1 => generate
    // Bit 1: x=1,y=1 => generate
    // Bit 2: x=1,y=0 => propagate
    // Bit 3: x=1,y=0 => propagate
    // Bit 4: x=0,y=1 => propagate
    // Bit 5: x=0,y=1 => propagate
    // Bit 6: x=0,y=0 => kill
    // Bit 7: x=0,y=0 => kill
    check_carry_propagation(
      "normal_mixed_pattern_no_carry_in",
      8'h0F, 8'h33, 1'b0, 1'b0, 1'b0
    );
    check_carry_propagation(
      "normal_mixed_pattern_with_carry_in",
      8'h0F, 8'h33, 1'b1, 1'b0, 1'b0
    );
  endtask

  // Task to run directed tests for OR mode scenarios
  task automatic test_or_mode_scenarios();
    // or_mode_nonzero: ORsel=1, x|y has some bits set
    // When ORsel=1, carry_out[i+1] = x[i] | y[i], carry_out[0] = 0
    check_carry_propagation(
      "or_mode_nonzero_pattern1",
      8'h0F, 8'hF0, 1'b0, 1'b1, 1'b0
    );
    check_carry_propagation(
      "or_mode_nonzero_pattern2",
      8'hAA, 8'h55, 1'b0, 1'b1, 1'b0
    );
    check_carry_propagation(
      "or_mode_nonzero_with_carry_in",
      8'h0F, 8'hF0, 1'b1, 1'b1, 1'b0
    );

    // or_mode_zero: ORsel=1, x|y = 0 (all bits zero)
    check_carry_propagation(
      "or_mode_zero",
      8'h00, 8'h00, 1'b0, 1'b1, 1'b0
    );
    check_carry_propagation(
      "or_mode_zero_with_carry_in",
      8'h00, 8'h00, 1'b1, 1'b1, 1'b0
    );

    // or_mode_without_incoming_carry: ORsel=1, carry_in=0
    check_carry_propagation(
      "or_mode_without_incoming_carry_explicit",
      8'hA5, 8'h5A, 1'b0, 1'b1, 1'b0
    );

    // Test OR mode with XORsel=1 to ensure XORsel doesn't affect carry
    check_carry_propagation(
      "or_mode_with_XORsel_high",
      8'h33, 8'hCC, 1'b0, 1'b1, 1'b1
    );
    check_carry_propagation(
      "or_mode_with_XORsel_high_and_carry_in",
      8'h33, 8'hCC, 1'b1, 1'b1, 1'b1
    );
  endtask

  // Task to run randomized tests
  task automatic test_randomized();
    logic [ADDER_WIDTH-1:0] rand_x;
    logic [ADDER_WIDTH-1:0] rand_y;
    logic                   rand_carry_in;
    logic                   rand_ORsel;
    logic                   rand_XORsel;
    string                  test_name;
    integer                 i;

    for (i = 0; i < NUM_TESTS; i++) begin
      rand_x        = $urandom_range(0, (1 << ADDER_WIDTH) - 1);
      rand_y        = $urandom_range(0, (1 << ADDER_WIDTH) - 1);
      rand_carry_in = $urandom_range(0, 1);
      rand_ORsel    = $urandom_range(0, 1);
      rand_XORsel   = $urandom_range(0, 1);

      $sformat(test_name, "random_test_%0d", i);
      check_carry_propagation(
        test_name,
        rand_x,
        rand_y,
        rand_carry_in,
        rand_ORsel,
        rand_XORsel
      );
    end
  endtask

  // Task to test edge cases with specific bit patterns
  task automatic test_edge_cases();
    // Test with MSB patterns
    check_carry_propagation(
      "edge_msb_only_set",
      8'h80, 8'h80, 1'b0, 1'b0, 1'b0
    );
    check_carry_propagation(
      "edge_msb_only_set_or_mode",
      8'h80, 8'h80, 1'b0, 1'b1, 1'b0
    );

    // Test with LSB patterns
    check_carry_propagation(
      "edge_lsb_only_set",
      8'h01, 8'h01, 1'b0, 1'b0, 1'b0
    );
    check_carry_propagation(
      "edge_lsb_only_set_or_mode",
      8'h01, 8'h01, 1'b0, 1'b1, 1'b0
    );

    // Test carry chain through all bits
    // x=8'hFF, y=8'h00 => propagate through all bits
    check_carry_propagation(
      "edge_full_propagate_chain",
      8'hFF, 8'h00, 1'b1, 1'b0, 1'b0
    );

    // Test OR mode with alternating bits
    check_carry_propagation(
      "edge_or_mode_alternating",
      8'hAA, 8'h55, 1'b0, 1'b1, 1'b0
    );

    // Test with maximum values
    check_carry_propagation(
      "edge_max_values_normal",
      8'hFF, 8'hFF, 1'b1, 1'b0, 1'b0
    );
    check_carry_propagation(
      "edge_max_values_or_mode",
      8'hFF, 8'hFF, 1'b1, 1'b1, 1'b0
    );
  endtask

  // Main test sequence
  initial begin
    // Initialize inputs to known values
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial stabilization
    #10;

    $display("Starting REQ_CARRY_PROPAGATION_WITH_ORSEL tests...");

    // Run all test scenarios
    test_normal_carry_scenarios();
    test_or_mode_scenarios();
    test_edge_cases();
    test_randomized();

    $display("PASS: [REQ_CARRY_PROPAGATION_WITH_ORSEL]");
    $finish;
  end

endmodule
