// Self-checking testbench for alu_adder module
// Tests all requirement groups: REQ_BITWISE_AND, REQ_BITWISE_OR, REQ_BITWISE_XOR,
// REQ_CARRY_IN_INIT, REQ_ADDITION_WITH_XORSEL, REQ_CARRY_PROPAGATION_WITH_ORSEL

`timescale 1ns / 1ps

module tb_alu_adder;

    // DUT parameter
    parameter ADDER_WIDTH = 8;

    // Testbench signals
    logic [ADDER_WIDTH-1:0] x;
    logic [ADDER_WIDTH-1:0] y;
    logic                   carry_in;
    logic                   ORsel;
    logic                   XORsel;
    wire  [ADDER_WIDTH-1:0] xor_result;
    wire  [ADDER_WIDTH-1:0] or_result;
    wire  [ADDER_WIDTH-1:0] and_result;
    wire  [ADDER_WIDTH:0]   carry_out;
    wire  [ADDER_WIDTH-1:0] z;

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
    logic [ADDER_WIDTH-1:0] exp_xor_result;
    logic [ADDER_WIDTH-1:0] exp_or_result;
    logic [ADDER_WIDTH-1:0] exp_and_result;
    logic [ADDER_WIDTH:0]   exp_carry_out;
    logic [ADDER_WIDTH-1:0] exp_z;

    // Task to apply stimulus and wait for combinational settling
    task automatic apply_stimulus(
        input logic [ADDER_WIDTH-1:0] stim_x,
        input logic [ADDER_WIDTH-1:0] stim_y,
        input logic                   stim_carry_in,
        input logic                   stim_ORSel,
        input logic                   stim_XORSel
    );
    begin
        x        = stim_x;
        y        = stim_y;
        carry_in = stim_carry_in;
        ORsel    = stim_ORSel;
        XORsel   = stim_XORSel;
        #10; // Wait for combinational settling
    end
    endtask

    // Task to compute expected values based on specification
    // Uses distinct parameter names to avoid naming conflicts with DUT signals
    task automatic compute_expected(
        input logic [ADDER_WIDTH-1:0] x_val,
        input logic [ADDER_WIDTH-1:0] y_val,
        input logic                   ci_val,
        input logic                   or_sel_val,
        input logic                   xor_sel_val
    );
        integer i;
        logic [ADDER_WIDTH:0] local_carry;
    begin
        // Bitwise operations (combinational)
        exp_xor_result = x_val ^ y_val;
        exp_or_result  = x_val | y_val;
        exp_and_result = x_val & y_val;

        // Carry chain and z computation
        local_carry[0] = ci_val;

        for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
            // Compute z[i] based on XORsel
            if (xor_sel_val == 1'b1)
                exp_z[i] = (x_val[i] ^ y_val[i]) ^ local_carry[i];
            else
                exp_z[i] = x_val[i] ^ y_val[i];

            // Compute next carry based on ORsel
            if (or_sel_val == 1'b1)
                local_carry[i+1] = x_val[i] | y_val[i];
            else begin
                // Standard carry recurrence: carry_out = (x&y) | (carry_in & (x|y))
                local_carry[i+1] = (x_val[i] & y_val[i]) | (local_carry[i] & (x_val[i] | y_val[i]));
            end
        end

        exp_carry_out = local_carry;
    end
    endtask

    // Task to check results and report mismatches
    task automatic check_results(string test_name);
    begin
        // Check xor_result [REQ_BITWISE_XOR]
        if (xor_result !== exp_xor_result) begin
            $fatal(1, "FAIL [REQ_BITWISE_XOR] %s: xor_result mismatch. Got %h, Expected %h",
                   test_name, xor_result, exp_xor_result);
        end

        // Check or_result [REQ_BITWISE_OR]
        if (or_result !== exp_or_result) begin
            $fatal(1, "FAIL [REQ_BITWISE_OR] %s: or_result mismatch. Got %h, Expected %h",
                   test_name, or_result, exp_or_result);
        end

        // Check and_result [REQ_BITWISE_AND]
        if (and_result !== exp_and_result) begin
            $fatal(1, "FAIL [REQ_BITWISE_AND] %s: and_result mismatch. Got %h, Expected %h",
                   test_name, and_result, exp_and_result);
        end

        // Check z [REQ_ADDITION_WITH_XORSEL]
        if (z !== exp_z) begin
            $fatal(1, "FAIL [REQ_ADDITION_WITH_XORSEL] %s: z mismatch. Got %h, Expected %h",
                   test_name, z, exp_z);
        end

        // Check carry_out [REQ_CARRY_IN_INIT, REQ_CARRY_PROPAGATION_WITH_ORSEL]
        if (carry_out !== exp_carry_out) begin
            $fatal(1, "FAIL [REQ_CARRY_PROPAGATION_WITH_ORSEL] %s: carry_out mismatch. Got %h, Expected %h",
                   test_name, carry_out, exp_carry_out);
        end
    end
    endtask

    // =========================================================================
    // Test procedures
    // =========================================================================

    initial begin
        // Initialize inputs
        x        = '0;
        y        = '0;
        carry_in = 1'b0;
        ORsel    = 1'b0;
        XORsel   = 1'b0;
        #10;

        // ---------------------------------------------------------------
        // [REQ_BITWISE_AND] Tests
        // ---------------------------------------------------------------
        // Scenario: and_operands_nonzero
        apply_stimulus(8'hA5, 8'h5A, 1'b0, 1'b0, 1'b0);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_BITWISE_AND] and_operands_nonzero");

        // Scenario: and_operand_zero
        apply_stimulus(8'h00, 8'hFF, 1'b0, 1'b0, 1'b0);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_BITWISE_AND] and_operand_zero");

        // Scenario: and_all_ones
        apply_stimulus(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_BITWISE_AND] and_all_ones");

        // ---------------------------------------------------------------
        // [REQ_BITWISE_OR] Tests
        // ---------------------------------------------------------------
        // Scenario: or_operands_nonzero
        apply_stimulus(8'hA5, 8'h5A, 1'b0, 1'b0, 1'b0);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_BITWISE_OR] or_operands_nonzero");

        // Scenario: or_operand_zero
        apply_stimulus(8'h00, 8'hFF, 1'b0, 1'b0, 1'b0);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_BITWISE_OR] or_operand_zero");

        // Scenario: or_all_ones
        apply_stimulus(8'hFF, 8'h00, 1'b0, 1'b0, 1'b0);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_BITWISE_OR] or_all_ones");

        // ---------------------------------------------------------------
        // [REQ_BITWISE_XOR] Tests
        // ---------------------------------------------------------------
        // Scenario: xor_operands_equal
        apply_stimulus(8'hA5, 8'hA5, 1'b0, 1'b0, 1'b0);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_BITWISE_XOR] xor_operands_equal");

        // Scenario: xor_operands_different
        apply_stimulus(8'hA5, 8'h5A, 1'b0, 1'b0, 1'b0);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_BITWISE_XOR] xor_operands_different");

        // Scenario: xor_operand_zero
        apply_stimulus(8'h00, 8'hFF, 1'b0, 1'b0, 1'b0);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_BITWISE_XOR] xor_operand_zero");

        // ---------------------------------------------------------------
        // [REQ_CARRY_IN_INIT] Tests
        // ---------------------------------------------------------------
        // Scenario: carry_in_zero
        apply_stimulus(8'h01, 8'h01, 1'b0, 1'b0, 1'b1);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_CARRY_IN_INIT] carry_in_zero");

        // Scenario: carry_in_one
        apply_stimulus(8'h01, 8'h01, 1'b1, 1'b0, 1'b1);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_CARRY_IN_INIT] carry_in_one");

        // ---------------------------------------------------------------
        // [REQ_ADDITION_WITH_XORSEL] Tests
        // ---------------------------------------------------------------
        // Scenario: xorsel_enabled (XORsel=1, carry propagates into sum)
        apply_stimulus(8'h03, 8'h01, 1'b0, 1'b0, 1'b1);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_ADDITION_WITH_XORSEL] xorsel_enabled");

        // Scenario: xorsel_disabled (XORsel=0, sum is just XOR of operands)
        apply_stimulus(8'h03, 8'h01, 1'b1, 1'b0, 1'b0);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_ADDITION_WITH_XORSEL] xorsel_disabled");

        // Scenario: xorsel_enabled_with_carry
        apply_stimulus(8'hFF, 8'h01, 1'b1, 1'b0, 1'b1);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_ADDITION_WITH_XORSEL] xorsel_enabled_with_carry");

        // Scenario: xorsel_disabled_with_carry
        apply_stimulus(8'hFF, 8'h01, 1'b1, 1'b0, 1'b0);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_ADDITION_WITH_XORSEL] xorsel_disabled_with_carry");

        // ---------------------------------------------------------------
        // [REQ_CARRY_PROPAGATION_WITH_ORSEL] Tests
        // ---------------------------------------------------------------
        // Scenario: normal_carry_generate (ORSel=0, x[i]&y[i]=1 generates carry)
        apply_stimulus(8'h03, 8'h03, 1'b0, 1'b0, 1'b1);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_generate");

        // Scenario: normal_carry_propagate (ORSel=0, x[i]|y[i]=1 propagates carry)
        apply_stimulus(8'h02, 8'h01, 1'b1, 1'b0, 1'b1);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_propagate");

        // Scenario: normal_carry_kill (ORSel=0, x[i]=0,y[i]=0 kills carry)
        apply_stimulus(8'h00, 8'h00, 1'b1, 1'b0, 1'b1);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_CARRY_PROPAGATION_WITH_ORSEL] normal_carry_kill");

        // Scenario: or_mode_nonzero (ORSel=1, next carry = x[i]|y[i])
        apply_stimulus(8'hA5, 8'h5A, 1'b0, 1'b1, 1'b1);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_nonzero");

        // Scenario: or_mode_zero (ORSel=1, x[i]=0,y[i]=0 gives carry 0)
        apply_stimulus(8'h00, 8'h00, 1'b1, 1'b1, 1'b1);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_zero");

        // Scenario: or_mode_without_incoming_carry (ORSel=1, carry_in ignored for propagation)
        apply_stimulus(8'h00, 8'hFF, 1'b1, 1'b1, 1'b1);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("[REQ_CARRY_PROPAGATION_WITH_ORSEL] or_mode_without_incoming_carry");

        // Additional corner case: maximum values with all control signals
        apply_stimulus(8'hFF, 8'hFF, 1'b1, 1'b1, 1'b1);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("corner_max_all_ones");

        // Additional corner case: alternating bit patterns
        apply_stimulus(8'hAA, 8'h55, 1'b1, 1'b0, 1'b1);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("corner_alternating_bits");

        // Additional corner case: single bit toggling
        apply_stimulus(8'h01, 8'h00, 1'b0, 1'b0, 1'b1);
        compute_expected(x, y, carry_in, ORsel, XORsel);
        check_results("corner_single_bit");

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
