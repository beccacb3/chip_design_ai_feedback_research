module tb_REQ_CARRY_IN_INIT;

  // Testbench parameters
  localparam ADDER_WIDTH = 8;
  localparam CLK_PERIOD = 10; // Not strictly needed for combinational DUT, but useful for timing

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

  // Task to apply stimulus and check carry_out[0]
  task automatic check_carry_init(
    input string scenario_name,
    input logic carry_in_val,
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val,
    input logic ORsel_val,
    input logic XORsel_val
  );
    // Apply inputs
    x = x_val;
    y = y_val;
    carry_in = carry_in_val;
    ORsel = ORsel_val;
    XORsel = XORsel_val;

    // Wait for combinational propagation
    #1;

    // Check that carry_out[0] equals carry_in
    if (carry_out[0] !== carry_in_val) begin
      $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b (carry_in = %b)",
             scenario_name, carry_out[0], carry_in_val, carry_in_val);
    end else begin
      $display("PASS: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b matches carry_in = %b",
               scenario_name, carry_out[0], carry_in_val);
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize all inputs to known values
    x = '0;
    y = '0;
    carry_in = 1'b0;
    ORsel = 1'b0;
    XORsel = 1'b0;

    // Wait for initial propagation
    #1;

    $display("Starting REQ_CARRY_IN_INIT tests...");

    // Test scenario: carry_in_zero
    // Use non-zero x and y to ensure carry chain is exercised, but we only check carry_out[0]
    check_carry_init("carry_in_zero", 1'b0, 8'h55, 8'hAA, 1'b0, 1'b0);
    // Also test with different ORsel/XORsel combinations to ensure no interference
    check_carry_init("carry_in_zero_sel1", 1'b0, 8'hFF, 8'h00, 1'b1, 1'b0);
    check_carry_init("carry_in_zero_sel2", 1'b0, 8'h00, 8'hFF, 1'b0, 1'b1);
    check_carry_init("carry_in_zero_sel3", 1'b0, 8'h12, 8'h34, 1'b1, 1'b1);

    // Test scenario: carry_in_one
    check_carry_init("carry_in_one", 1'b1, 8'h55, 8'hAA, 1'b0, 1'b0);
    check_carry_init("carry_in_one_sel1", 1'b1, 8'hFF, 8'h00, 1'b1, 1'b0);
    check_carry_init("carry_in_one_sel2", 1'b1, 8'h00, 8'hFF, 1'b0, 1'b1);
    check_carry_init("carry_in_one_sel3", 1'b1, 8'h12, 8'h34, 1'b1, 1'b1);

    // Additional corner cases: all zeros, all ones
    check_carry_init("carry_in_zero_all_zeros", 1'b0, 8'h00, 8'h00, 1'b0, 1'b0);
    check_carry_init("carry_in_one_all_zeros", 1'b1, 8'h00, 8'h00, 1'b0, 1'b0);
    check_carry_init("carry_in_zero_all_ones", 1'b0, 8'hFF, 8'hFF, 1'b1, 1'b1);
    check_carry_init("carry_in_one_all_ones", 1'b1, 8'hFF, 8'hFF, 1'b1, 1'b1);

    // All tests passed
    $display("PASS: [REQ_CARRY_IN_INIT]");
    $finish;
  end

endmodule
