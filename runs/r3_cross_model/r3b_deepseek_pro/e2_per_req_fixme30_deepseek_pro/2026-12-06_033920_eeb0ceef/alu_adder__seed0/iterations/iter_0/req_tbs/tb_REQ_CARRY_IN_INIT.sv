module tb_REQ_CARRY_IN_INIT;

  // Testbench parameters
  localparam ADDER_WIDTH = 8;
  localparam CLK_PERIOD = 10;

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

  // Task to apply stimulus and wait for combinational settling
  task automatic apply_stimulus(
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val,
    input logic                   carry_in_val,
    input logic                   ORsel_val,
    input logic                   XORsel_val
  );
    begin
      x        = x_val;
      y        = y_val;
      carry_in = carry_in_val;
      ORsel    = ORsel_val;
      XORsel   = XORsel_val;
      // Allow combinational logic to settle
      #1;
    end
  endtask

  // Task to check carry_out[0] equals expected value
  task automatic check_carry_out_lsb(
    input logic expected_carry_lsb,
    input string scenario_name
  );
    begin
      if (carry_out[0] !== expected_carry_lsb) begin
        $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[0] = %b, expected %b",
               scenario_name, carry_out[0], expected_carry_lsb);
      end
    end
  endtask

  // Task to verify that carry chain initialization is correct
  // by checking that the addition result z is consistent with
  // carry_in being properly propagated through the carry chain.
  task automatic verify_carry_chain_initialization(
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val,
    input logic                   carry_in_val,
    input logic                   ORsel_val,
    input logic                   XORsel_val,
    input string                  scenario_name
  );
    logic [ADDER_WIDTH:0] expected_carry;
    logic [ADDER_WIDTH-1:0] expected_z;
    integer i;
    begin
      // Apply stimulus
      apply_stimulus(x_val, y_val, carry_in_val, ORsel_val, XORsel_val);

      // Check that carry_out[0] is initialized with carry_in
      check_carry_out_lsb(carry_in_val, scenario_name);

      // Compute expected carry chain and z based on specification
      // The carry chain is computed bit-by-bit:
      // carry_out[0] = carry_in
      // For i from 0 to ADDER_WIDTH-1:
      //   sum_bit = XxorY[i] ^ (carry_out[i] & XORsel)
      //   carry_out[i+1] = XandY[i] | (XorY[i] & carry_out[i] & ORsel)
      expected_carry[0] = carry_in_val;
      for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
        logic xor_bit, and_bit, or_bit;
        xor_bit = x_val[i] ^ y_val[i];
        and_bit = x_val[i] & y_val[i];
        or_bit  = x_val[i] | y_val[i];

        // Compute z[i] based on XORsel
        if (XORsel_val)
          expected_z[i] = xor_bit ^ expected_carry[i];
        else
          expected_z[i] = xor_bit;

        // Compute next carry based on ORsel
        if (ORsel_val)
          expected_carry[i+1] = and_bit | (or_bit & expected_carry[i]);
        else
          expected_carry[i+1] = and_bit;
      end

      // Verify the entire carry_out matches expected
      for (i = 0; i <= ADDER_WIDTH; i = i + 1) begin
        if (carry_out[i] !== expected_carry[i]) begin
          $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out[%0d] = %b, expected %b",
                 scenario_name, i, carry_out[i], expected_carry[i]);
        end
      end

      // Verify z matches expected
      for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
        if (z[i] !== expected_z[i]) begin
          $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: z[%0d] = %b, expected %b",
                 scenario_name, i, z[i], expected_z[i]);
        end
      end
    end
  endtask

  // Main test sequence
  initial begin
    // Test scenario: carry_in_zero
    // Verify that when carry_in is 0, carry_out[0] is 0
    // and the carry chain propagates correctly with no initial carry.
    verify_carry_chain_initialization(
      .x_val(8'b10101010),
      .y_val(8'b01010101),
      .carry_in_val(1'b0),
      .ORsel_val(1'b1),
      .XORsel_val(1'b1),
      .scenario_name("carry_in_zero_ORsel1_XORsel1"
    ));

    verify_carry_chain_initialization(
      .x_val(8'b11111111),
      .y_val(8'b00000000),
      .carry_in_val(1'b0),
      .ORsel_val(1'b0),
      .XORsel_val(1'b0),
      .scenario_name("carry_in_zero_ORsel0_XORsel0"
    ));

    verify_carry_chain_initialization(
      .x_val(8'b00000000),
      .y_val(8'b00000000),
      .carry_in_val(1'b0),
      .ORsel_val(1'b1),
      .XORsel_val(1'b0),
      .scenario_name("carry_in_zero_all_zeros"
    ));

    // Test scenario: carry_in_one
    // Verify that when carry_in is 1, carry_out[0] is 1
    // and the carry chain propagates correctly with initial carry.
    verify_carry_chain_initialization(
      .x_val(8'b10101010),
      .y_val(8'b01010101),
      .carry_in_val(1'b1),
      .ORsel_val(1'b1),
      .XORsel_val(1'b1),
      .scenario_name("carry_in_one_ORsel1_XORsel1"
    ));

    verify_carry_chain_initialization(
      .x_val(8'b11111111),
      .y_val(8'b00000000),
      .carry_in_val(1'b1),
      .ORsel_val(1'b0),
      .XORsel_val(1'b0),
      .scenario_name("carry_in_one_ORsel0_XORsel0"
    ));

    verify_carry_chain_initialization(
      .x_val(8'b00000000),
      .y_val(8'b00000000),
      .carry_in_val(1'b1),
      .ORsel_val(1'b1),
      .XORsel_val(1'b1),
      .scenario_name("carry_in_one_all_zeros"
    ));

    // Additional corner case: carry_in toggling with same operands
    // to ensure carry_out[0] tracks carry_in directly
    apply_stimulus(8'b00000000, 8'b00000000, 1'b0, 1'b0, 1'b0);
    check_carry_out_lsb(1'b0, "carry_in_zero_direct_check");

    apply_stimulus(8'b00000000, 8'b00000000, 1'b1, 1'b0, 1'b0);
    check_carry_out_lsb(1'b1, "carry_in_one_direct_check");

    // Corner case: carry_in changes while other inputs remain constant
    apply_stimulus(8'b11110000, 8'b00001111, 1'b0, 1'b1, 1'b1);
    check_carry_out_lsb(1'b0, "carry_in_zero_corner");

    apply_stimulus(8'b11110000, 8'b00001111, 1'b1, 1'b1, 1'b1);
    check_carry_out_lsb(1'b1, "carry_in_one_corner");

    // All tests passed
    $display("PASS: [REQ_CARRY_IN_INIT]");
    $finish;
  end

endmodule
