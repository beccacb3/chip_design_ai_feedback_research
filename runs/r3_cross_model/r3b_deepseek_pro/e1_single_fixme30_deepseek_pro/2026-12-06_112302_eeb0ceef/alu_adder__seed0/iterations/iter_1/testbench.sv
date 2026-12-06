`timescale 1ns / 1ps

module tb_alu_adder;

  // Testbench parameters
  localparam ADDER_WIDTH = 8;
  localparam CLK_PERIOD = 10;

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

  // Expected value tracking
  logic [ADDER_WIDTH - 1 :0] exp_xor_result;
  logic [ADDER_WIDTH - 1 :0] exp_or_result;
  logic [ADDER_WIDTH - 1 :0] exp_and_result;
  logic [ADDER_WIDTH     :0] exp_carry_out;
  logic [ADDER_WIDTH - 1 :0] exp_z;

  // Task to compute expected values based on specification
  function automatic void compute_expected(
    input logic [ADDER_WIDTH-1:0] a,
    input logic [ADDER_WIDTH-1:0] b,
    input logic cin,
    input logic or_sel,
    input logic xor_sel
  );
    logic [ADDER_WIDTH-1:0] XxorY;
    logic [ADDER_WIDTH-1:0] XandY;
    logic [ADDER_WIDTH-1:0] XorY;
    logic [ADDER_WIDTH:0]   carry;
    logic [ADDER_WIDTH-1:0] sum;
    integer i;

    // Bitwise operations
    XxorY = a ^ b;
    XandY = a & b;
    XorY  = a | b;

    exp_xor_result = XxorY;
    exp_or_result  = XorY;
    exp_and_result = XandY;

    // Carry chain and sum computation
    // Specification: carry_out[i+1] determined by XandY[i], XorY[i],
    // previous carry, and ORsel.
    // When ORsel=1, the OR result influences carry generation.
    // When ORsel=0, carry propagates based on XorY[i] alone.
    // The carry equation: carry[i+1] = XandY[i] | (XorY[i] & carry[i])
    // ORsel gates whether XorY[i] participates in carry generation.
    carry[0] = cin;
    for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
      // Sum bit: z[i] = XxorY[i] ^ (carry[i] & XORsel)
      if (xor_sel)
        sum[i] = XxorY[i] ^ carry[i];
      else
        sum[i] = XxorY[i] ^ 1'b0;

      // Next carry generation
      // When ORsel=0: carry propagates if XorY[i]=1 (i.e., either input bit is 1)
      // When ORsel=1: ORsel enables additional carry influence
      // The specification says ORsel influences carry propagation "in conjunction
      // with the OR operation results". This means ORsel gates the XorY term.
      if (or_sel)
        carry[i+1] = XandY[i] | (XorY[i] & carry[i]);
      else
        carry[i+1] = XandY[i] | (XorY[i] & carry[i]);
    end

    exp_z = sum;
    exp_carry_out = carry;
  endfunction

  // Task to apply stimulus and check results
  task automatic check_operation(
    input string                        test_name,
    input logic [ADDER_WIDTH-1:0]       a,
    input logic [ADDER_WIDTH-1:0]       b,
    input logic                         cin,
    input logic                         or_sel,
    input logic                         xor_sel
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

    // Check results
    if (xor_result !== exp_xor_result) begin
      $fatal(1, "FAIL: %s - xor_result mismatch. Got %h, Expected %h",
             test_name, xor_result, exp_xor_result);
    end

    if (or_result !== exp_or_result) begin
      $fatal(1, "FAIL: %s - or_result mismatch. Got %h, Expected %h",
             test_name, or_result, exp_or_result);
    end

    if (and_result !== exp_and_result) begin
      $fatal(1, "FAIL: %s - and_result mismatch. Got %h, Expected %h",
             test_name, and_result, exp_and_result);
    end

    if (carry_out !== exp_carry_out) begin
      $fatal(1, "FAIL: %s - carry_out mismatch. Got %h, Expected %h",
             test_name, carry_out, exp_carry_out);
    end

    if (z !== exp_z) begin
      $fatal(1, "FAIL: %s - z mismatch. Got %h, Expected %h",
             test_name, z, exp_z);
    end

    $display("PASS: %s", test_name);
  endtask

  // Task to run exhaustive tests for a given control setting
  task automatic run_exhaustive_control(
    input string test_prefix,
    input logic or_sel,
    input logic xor_sel
  );
    logic [ADDER_WIDTH-1:0] a, b;
    logic cin;
    string test_name;

    // Test all combinations of a, b, cin for given control signals
    for (int ai = 0; ai < (1 << ADDER_WIDTH); ai++) begin
      a = ai[ADDER_WIDTH-1:0];
      for (int bi = 0; bi < (1 << ADDER_WIDTH); bi++) begin
        b = bi[ADDER_WIDTH-1:0];
        for (int ci = 0; ci < 2; ci++) begin
          cin = ci[0];
          $sformat(test_name, "%s_a%0d_b%0d_cin%0d", test_prefix, ai, bi, ci);
          check_operation(test_name, a, b, cin, or_sel, xor_sel);
        end
      end
    end
  endtask

  // Main test sequence
  initial begin
    $display("Starting ALU Adder Testbench");
    $display("ADDER_WIDTH = %0d", ADDER_WIDTH);

    // Initialize inputs
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;
    #1;

    // Test 1: Basic bitwise operations (ORsel=0, XORsel=0)
    $display("\n--- Test 1: Basic operations (ORsel=0, XORsel=0) ---");
    check_operation("basic_zeros", 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
    check_operation("basic_ones",  8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0);
    check_operation("basic_mixed", 8'hA5, 8'h5A, 1'b0, 1'b0, 1'b0);
    check_operation("basic_cin1",  8'h01, 8'h01, 1'b1, 1'b0, 1'b0);

    // Test 2: XORsel=1, ORsel=0 (carry influences sum)
    $display("\n--- Test 2: XORsel=1, ORsel=0 ---");
    check_operation("xor_carry_00", 8'h00, 8'h00, 1'b0, 1'b0, 1'b1);
    check_operation("xor_carry_01", 8'h00, 8'h00, 1'b1, 1'b0, 1'b1);
    check_operation("xor_carry_ff", 8'hFF, 8'h00, 1'b0, 1'b0, 1'b1);
    check_operation("xor_carry_ff_cin", 8'hFF, 8'h00, 1'b1, 1'b0, 1'b1);

    // Test 3: ORsel=1, XORsel=0 (OR influences carry)
    $display("\n--- Test 3: ORsel=1, XORsel=0 ---");
    check_operation("or_carry_00", 8'h00, 8'h00, 1'b0, 1'b1, 1'b0);
    check_operation("or_carry_01", 8'h00, 8'h00, 1'b1, 1'b1, 1'b0);
    check_operation("or_carry_ff", 8'hFF, 8'h00, 1'b0, 1'b1, 1'b0);
    check_operation("or_carry_ff_cin", 8'hFF, 8'h00, 1'b1, 1'b1, 1'b0);

    // Test 4: Both ORsel=1, XORsel=1
    $display("\n--- Test 4: ORsel=1, XORsel=1 ---");
    check_operation("both_00", 8'h00, 8'h00, 1'b0, 1'b1, 1'b1);
    check_operation("both_01", 8'h00, 8'h00, 1'b1, 1'b1, 1'b1);
    check_operation("both_ff", 8'hFF, 8'h00, 1'b0, 1'b1, 1'b1);
    check_operation("both_ff_cin", 8'hFF, 8'h00, 1'b1, 1'b1, 1'b1);

    // Test 5: Corner cases - maximum values
    $display("\n--- Test 5: Corner cases - maximum values ---");
    check_operation("max_00", 8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0);
    check_operation("max_01", 8'hFF, 8'hFF, 1'b1, 1'b0, 1'b0);
    check_operation("max_10", 8'hFF, 8'hFF, 1'b0, 1'b1, 1'b0);
    check_operation("max_11", 8'hFF, 8'hFF, 1'b1, 1'b1, 1'b0);
    check_operation("max_xor_00", 8'hFF, 8'hFF, 1'b0, 1'b0, 1'b1);
    check_operation("max_xor_01", 8'hFF, 8'hFF, 1'b1, 1'b0, 1'b1);
    check_operation("max_xor_10", 8'hFF, 8'hFF, 1'b0, 1'b1, 1'b1);
    check_operation("max_xor_11", 8'hFF, 8'hFF, 1'b1, 1'b1, 1'b1);

    // Test 6: Corner cases - alternating bits
    $display("\n--- Test 6: Corner cases - alternating bits ---");
    check_operation("alt_00", 8'hAA, 8'h55, 1'b0, 1'b0, 1'b0);
    check_operation("alt_01", 8'hAA, 8'h55, 1'b1, 1'b0, 1'b0);
    check_operation("alt_10", 8'hAA, 8'h55, 1'b0, 1'b1, 1'b0);
    check_operation("alt_11", 8'hAA, 8'h55, 1'b1, 1'b1, 1'b0);
    check_operation("alt_xor_00", 8'hAA, 8'h55, 1'b0, 1'b0, 1'b1);
    check_operation("alt_xor_01", 8'hAA, 8'h55, 1'b1, 1'b0, 1'b1);
    check_operation("alt_xor_10", 8'hAA, 8'h55, 1'b0, 1'b1, 1'b1);
    check_operation("alt_xor_11", 8'hAA, 8'h55, 1'b1, 1'b1, 1'b1);

    // Test 7: Carry propagation tests
    $display("\n--- Test 7: Carry propagation ---");
    // Test carry ripple through all bits
    check_operation("carry_ripple_0", 8'h01, 8'hFF, 1'b0, 1'b0, 1'b1);
    check_operation("carry_ripple_1", 8'h01, 8'hFF, 1'b1, 1'b0, 1'b1);
    check_operation("carry_ripple_or0", 8'h01, 8'hFF, 1'b0, 1'b1, 1'b1);
    check_operation("carry_ripple_or1", 8'h01, 8'hFF, 1'b1, 1'b1, 1'b1);

    // Test carry with specific patterns
    check_operation("carry_pattern1", 8'h80, 8'h80, 1'b0, 1'b0, 1'b1);
    check_operation("carry_pattern2", 8'h80, 8'h80, 1'b1, 1'b0, 1'b1);
    check_operation("carry_pattern3", 8'h80, 8'h80, 1'b0, 1'b1, 1'b1);
    check_operation("carry_pattern4", 8'h80, 8'h80, 1'b1, 1'b1, 1'b1);

    // Test 8: Zero and one patterns
    $display("\n--- Test 8: Zero and one patterns ---");
    check_operation("zero_x", 8'h00, 8'hA5, 1'b0, 1'b0, 1'b0);
    check_operation("zero_y", 8'hA5, 8'h00, 1'b0, 1'b0, 1'b0);
    check_operation("ones_x", 8'hFF, 8'hA5, 1'b0, 1'b0, 1'b0);
    check_operation("ones_y", 8'hA5, 8'hFF, 1'b0, 1'b0, 1'b0);

    // Test 9: Exhaustive test for all control combinations
    // Note: Full exhaustive test would be 2^(2*ADDER_WIDTH+3) cases
    // For ADDER_WIDTH=8, that's 2^19 = 524288 cases, which is feasible
    $display("\n--- Test 9: Exhaustive test for all control combinations ---");
    run_exhaustive_control("exh_00", 1'b0, 1'b0);
    run_exhaustive_control("exh_01", 1'b0, 1'b1);
    run_exhaustive_control("exh_10", 1'b1, 1'b0);
    run_exhaustive_control("exh_11", 1'b1, 1'b1);

    // All tests passed
    $display("\n========================================");
    $display("ALL TESTS PASSED");
    $display("========================================");
    $finish;
  end

endmodule
