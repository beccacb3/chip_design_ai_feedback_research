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
        $fatal(1, "FAIL: [REQ_BITWISE_AND] %s: and_result mismatch. x=0x%0h, y=0x%0h, expected=0x%0h, got=0x%0h",
               test_name, x_val, y_val, expected_and, and_result);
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
    $finish;
  end

endmodule
