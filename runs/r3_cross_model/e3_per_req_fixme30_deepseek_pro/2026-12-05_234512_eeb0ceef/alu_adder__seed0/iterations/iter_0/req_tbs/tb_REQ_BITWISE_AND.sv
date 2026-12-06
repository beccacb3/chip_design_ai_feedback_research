module tb_REQ_BITWISE_AND;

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
      $fatal(1, "FAIL: [REQ_BITWISE_AND] %s: and_result = %h, expected = %h",
             test_name, and_result, expected_and);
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
    $finish;
  end

endmodule
