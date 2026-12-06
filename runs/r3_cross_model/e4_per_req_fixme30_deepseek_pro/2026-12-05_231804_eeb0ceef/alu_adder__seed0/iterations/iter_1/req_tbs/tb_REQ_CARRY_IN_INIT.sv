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

  // Task to apply stimulus and wait for combinational settling
  task automatic apply_stimulus(
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val,
    input logic                   carry_in_val,
    input logic                   ORsel_val,
    input logic                   XORsel_val
  );
    begin
      x = x_val;
      y = y_val;
      carry_in = carry_in_val;
      ORsel = ORsel_val;
      XORsel = XORsel_val;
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
  // the carry_in being properly propagated through the LSB.
  task automatic verify_carry_chain_init(
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val,
    input logic                   carry_in_val,
    input logic                   ORsel_val,
    input logic                   XORsel_val,
    input string                  scenario_name
  );
    logic [ADDER_WIDTH:0] expected_sum;
    logic [ADDER_WIDTH:0] carry_extended;
    begin
      // Apply stimulus
      apply_stimulus(x_val, y_val, carry_in_val, ORsel_val, XORsel_val);

      // Check that carry_out[0] equals carry_in
      check_carry_out_lsb(carry_in_val, scenario_name);

      // For full verification, compute expected sum with carry_in
      // when XORsel=1 and ORsel=1 (normal addition mode)
      if (XORsel_val === 1'b1 && ORsel_val === 1'b1) begin
        // Zero-extend carry_in to match operand width for addition
        carry_extended = { {ADDER_WIDTH{1'b0}}, carry_in_val };
        expected_sum = {1'b0, x_val} + {1'b0, y_val} + carry_extended;
        if (z !== expected_sum[ADDER_WIDTH-1:0]) begin
          $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: z = %h, expected %h (sum with carry_in)",
                 scenario_name, z, expected_sum[ADDER_WIDTH-1:0]);
        end
        if (carry_out !== expected_sum) begin
          $fatal(1, "FAIL: [REQ_CARRY_IN_INIT] %s: carry_out = %b, expected %b",
                 scenario_name, carry_out, expected_sum);
        end
      end
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize all inputs to known values
    x = {ADDER_WIDTH{1'b0}};
    y = {ADDER_WIDTH{1'b0}};
    carry_in = 1'b0;
    ORsel = 1'b0;
    XORsel = 1'b0;

    // Wait for initial settling
    #1;

    $display("=== Starting REQ_CARRY_IN_INIT tests ===");

    // Test scenario: carry_in_zero
    // Verify that carry_out[0] is 0 when carry_in is 0
    begin
      apply_stimulus(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
      check_carry_out_lsb(1'b0, "carry_in_zero (all zeros)");

      apply_stimulus(8'hFF, 8'h00, 1'b0, 1'b0, 1'b0);
      check_carry_out_lsb(1'b0, "carry_in_zero (x=FF, y=00)");

      apply_stimulus(8'h00, 8'hFF, 1'b0, 1'b0, 1'b0);
      check_carry_out_lsb(1'b0, "carry_in_zero (x=00, y=FF)");

      apply_stimulus(8'hAA, 8'h55, 1'b0, 1'b0, 1'b0);
      check_carry_out_lsb(1'b0, "carry_in_zero (x=AA, y=55)");
    end

    // Test scenario: carry_in_one
    // Verify that carry_out[0] is 1 when carry_in is 1
    begin
      apply_stimulus(8'h00, 8'h00, 1'b1, 1'b0, 1'b0);
      check_carry_out_lsb(1'b1, "carry_in_one (all zeros)");

      apply_stimulus(8'hFF, 8'h00, 1'b1, 1'b0, 1'b0);
      check_carry_out_lsb(1'b1, "carry_in_one (x=FF, y=00)");

      apply_stimulus(8'h00, 8'hFF, 1'b1, 1'b0, 1'b0);
      check_carry_out_lsb(1'b1, "carry_in_one (x=00, y=FF)");

      apply_stimulus(8'hAA, 8'h55, 1'b1, 1'b0, 1'b0);
      check_carry_out_lsb(1'b1, "carry_in_one (x=AA, y=55)");
    end

    // Test carry_in propagation in normal addition mode (XORsel=1, ORsel=1)
    // This verifies that the carry chain initialization affects the full addition
    begin
      // carry_in = 0, simple addition
      verify_carry_chain_init(8'h03, 8'h05, 1'b0, 1'b1, 1'b1, "addition_carry_in_zero");
      // carry_in = 1, simple addition
      verify_carry_chain_init(8'h03, 8'h05, 1'b1, 1'b1, 1'b1, "addition_carry_in_one");
      // carry_in = 0, addition with overflow
      verify_carry_chain_init(8'hFF, 8'h01, 1'b0, 1'b1, 1'b1, "overflow_carry_in_zero");
      // carry_in = 1, addition with overflow
      verify_carry_chain_init(8'hFF, 8'h00, 1'b1, 1'b1, 1'b1, "overflow_carry_in_one");
      // carry_in = 0, all ones
      verify_carry_chain_init(8'hFF, 8'hFF, 1'b0, 1'b1, 1'b1, "all_ones_carry_in_zero");
      // carry_in = 1, all ones
      verify_carry_chain_init(8'hFF, 8'hFF, 1'b1, 1'b1, 1'b1, "all_ones_carry_in_one");
    end

    // Test that carry_out[0] tracks carry_in changes dynamically
    begin
      // Start with carry_in = 0
      apply_stimulus(8'h12, 8'h34, 1'b0, 1'b0, 1'b0);
      check_carry_out_lsb(1'b0, "dynamic_carry_in_0");
      #1;

      // Change to carry_in = 1 while keeping other inputs constant
      apply_stimulus(8'h12, 8'h34, 1'b1, 1'b0, 1'b0);
      check_carry_out_lsb(1'b1, "dynamic_carry_in_1");
      #1;

      // Change back to carry_in = 0
      apply_stimulus(8'h12, 8'h34, 1'b0, 1'b0, 1'b0);
      check_carry_out_lsb(1'b0, "dynamic_carry_in_0_again");
    end

    // Test with various ORsel and XORsel combinations to ensure
    // carry_out[0] is always carry_in regardless of control signals
    begin
      // ORsel=0, XORsel=0, carry_in=0
      apply_stimulus(8'h55, 8'hAA, 1'b0, 1'b0, 1'b0);
      check_carry_out_lsb(1'b0, "ctrl_00_carry_in_0");

      // ORsel=0, XORsel=0, carry_in=1
      apply_stimulus(8'h55, 8'hAA, 1'b1, 1'b0, 1'b0);
      check_carry_out_lsb(1'b1, "ctrl_00_carry_in_1");

      // ORsel=0, XORsel=1, carry_in=0
      apply_stimulus(8'h55, 8'hAA, 1'b0, 1'b0, 1'b1);
      check_carry_out_lsb(1'b0, "ctrl_01_carry_in_0");

      // ORsel=0, XORsel=1, carry_in=1
      apply_stimulus(8'h55, 8'hAA, 1'b1, 1'b0, 1'b1);
      check_carry_out_lsb(1'b1, "ctrl_01_carry_in_1");

      // ORsel=1, XORsel=0, carry_in=0
      apply_stimulus(8'h55, 8'hAA, 1'b0, 1'b1, 1'b0);
      check_carry_out_lsb(1'b0, "ctrl_10_carry_in_0");

      // ORsel=1, XORsel=0, carry_in=1
      apply_stimulus(8'h55, 8'hAA, 1'b1, 1'b1, 1'b0);
      check_carry_out_lsb(1'b1, "ctrl_10_carry_in_1");

      // ORsel=1, XORsel=1, carry_in=0
      apply_stimulus(8'h55, 8'hAA, 1'b0, 1'b1, 1'b1);
      check_carry_out_lsb(1'b0, "ctrl_11_carry_in_0");

      // ORsel=1, XORsel=1, carry_in=1
      apply_stimulus(8'h55, 8'hAA, 1'b1, 1'b1, 1'b1);
      check_carry_out_lsb(1'b1, "ctrl_11_carry_in_1");
    end

    // All tests passed
    $display("PASS: [REQ_CARRY_IN_INIT]");
    $finish;
  end

endmodule
