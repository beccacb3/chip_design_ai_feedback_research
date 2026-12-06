module tb_REQ_BITWISE_OR;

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
        $fatal(1, "FAIL: [REQ_BITWISE_OR] %s: or_result = %h, expected = %h",
               test_name, or_result, expected);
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
    $finish;
  end

endmodule
