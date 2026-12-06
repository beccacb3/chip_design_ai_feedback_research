module tb_REQ_BITWISE_OR;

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
        $fatal(1, "FAIL: [REQ_BITWISE_OR] Scenario '%s': x=%h, y=%h, expected or_result=%h, got %h",
               scenario_name, x_val, y_val, expected_or, or_result);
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
    $finish;
  end

endmodule
