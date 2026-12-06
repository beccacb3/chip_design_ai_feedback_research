`timescale 1ns/1ps

// ===== Requirement Group: REQ_OPERAND_SELECTS =====
module tb_REQ_OPERAND_SELECTS;
    reg __req_done = 1'b0;

    // DUT inputs
    reg ctl_alu_oe;
    reg ctl_alu_shift_oe;
    reg ctl_alu_op2_oe;
    reg ctl_alu_res_oe;
    reg ctl_alu_op1_oe;
    reg ctl_alu_bs_oe;
    reg ctl_alu_op1_sel_bus;
    reg ctl_alu_op1_sel_low;
    reg ctl_alu_op1_sel_zero;
    reg ctl_alu_op2_sel_zero;
    reg ctl_alu_op2_sel_bus;
    reg ctl_alu_op2_sel_lq;
    reg ctl_alu_sel_op2_neg;
    reg ctl_alu_sel_op2_high;
    reg ctl_alu_core_R;
    reg ctl_alu_core_V;
    reg ctl_alu_core_S;

    // DUT outputs
    wire alu_oe;
    wire alu_shift_oe;
    wire alu_op2_oe;
    wire alu_res_oe;
    wire alu_op1_oe;
    wire alu_bs_oe;
    wire alu_op1_sel_bus;
    wire alu_op1_sel_low;
    wire alu_op1_sel_zero;
    wire alu_op2_sel_zero;
    wire alu_op2_sel_bus;
    wire alu_op2_sel_lq;
    wire alu_sel_op2_neg;
    wire alu_sel_op2_high;
    wire alu_core_R;
    wire alu_core_V;
    wire alu_core_S;

    // DUT instantiation
    alu_select dut (
        .ctl_alu_oe(ctl_alu_oe),
        .ctl_alu_shift_oe(ctl_alu_shift_oe),
        .ctl_alu_op2_oe(ctl_alu_op2_oe),
        .ctl_alu_res_oe(ctl_alu_res_oe),
        .ctl_alu_op1_oe(ctl_alu_op1_oe),
        .ctl_alu_bs_oe(ctl_alu_bs_oe),
        .ctl_alu_op1_sel_bus(ctl_alu_op1_sel_bus),
        .ctl_alu_op1_sel_low(ctl_alu_op1_sel_low),
        .ctl_alu_op1_sel_zero(ctl_alu_op1_sel_zero),
        .ctl_alu_op2_sel_zero(ctl_alu_op2_sel_zero),
        .ctl_alu_op2_sel_bus(ctl_alu_op2_sel_bus),
        .ctl_alu_op2_sel_lq(ctl_alu_op2_sel_lq),
        .ctl_alu_sel_op2_neg(ctl_alu_sel_op2_neg),
        .ctl_alu_sel_op2_high(ctl_alu_sel_op2_high),
        .ctl_alu_core_R(ctl_alu_core_R),
        .ctl_alu_core_V(ctl_alu_core_V),
        .ctl_alu_core_S(ctl_alu_core_S),
        .alu_oe(alu_oe),
        .alu_shift_oe(alu_shift_oe),
        .alu_op2_oe(alu_op2_oe),
        .alu_res_oe(alu_res_oe),
        .alu_op1_oe(alu_op1_oe),
        .alu_bs_oe(alu_bs_oe),
        .alu_op1_sel_bus(alu_op1_sel_bus),
        .alu_op1_sel_low(alu_op1_sel_low),
        .alu_op1_sel_zero(alu_op1_sel_zero),
        .alu_op2_sel_zero(alu_op2_sel_zero),
        .alu_op2_sel_bus(alu_op2_sel_bus),
        .alu_op2_sel_lq(alu_op2_sel_lq),
        .alu_sel_op2_neg(alu_sel_op2_neg),
        .alu_sel_op2_high(alu_sel_op2_high),
        .alu_core_R(alu_core_R),
        .alu_core_V(alu_core_V),
        .alu_core_S(alu_core_S)
    );

    // Task to set all inputs to a given value
    task set_all_inputs(input logic val);
        ctl_alu_oe = val;
        ctl_alu_shift_oe = val;
        ctl_alu_op2_oe = val;
        ctl_alu_res_oe = val;
        ctl_alu_op1_oe = val;
        ctl_alu_bs_oe = val;
        ctl_alu_op1_sel_bus = val;
        ctl_alu_op1_sel_low = val;
        ctl_alu_op1_sel_zero = val;
        ctl_alu_op2_sel_zero = val;
        ctl_alu_op2_sel_bus = val;
        ctl_alu_op2_sel_lq = val;
        ctl_alu_sel_op2_neg = val;
        ctl_alu_sel_op2_high = val;
        ctl_alu_core_R = val;
        ctl_alu_core_V = val;
        ctl_alu_core_S = val;
    endtask

    // Task to check a single output against expected value
    task check_output(input actual, input logic expected, input string signal_name);
        #1; // Allow propagation delay
        if (actual !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s mismatch: expected %b, got %b",
                   signal_name, expected, actual); end
        end
    endtask

    // Task to check all operand select outputs
    task check_operand_selects(
        input logic exp_op1_sel_bus,
        input logic exp_op1_sel_low,
        input logic exp_op1_sel_zero,
        input logic exp_op2_sel_zero,
        input logic exp_op2_sel_bus,
        input logic exp_op2_sel_lq,
        input logic exp_sel_op2_neg,
        input logic exp_sel_op2_high
    );
        check_output(alu_op1_sel_bus, exp_op1_sel_bus, "alu_op1_sel_bus");
        check_output(alu_op1_sel_low, exp_op1_sel_low, "alu_op1_sel_low");
        check_output(alu_op1_sel_zero, exp_op1_sel_zero, "alu_op1_sel_zero");
        check_output(alu_op2_sel_zero, exp_op2_sel_zero, "alu_op2_sel_zero");
        check_output(alu_op2_sel_bus, exp_op2_sel_bus, "alu_op2_sel_bus");
        check_output(alu_op2_sel_lq, exp_op2_sel_lq, "alu_op2_sel_lq");
        check_output(alu_sel_op2_neg, exp_sel_op2_neg, "alu_sel_op2_neg");
        check_output(alu_sel_op2_high, exp_sel_op2_high, "alu_sel_op2_high");
    endtask

    // Task to drive operand select inputs and check outputs
    task drive_and_check_operand_selects(
        input logic op1_sel_bus,
        input logic op1_sel_low,
        input logic op1_sel_zero,
        input logic op2_sel_zero,
        input logic op2_sel_bus,
        input logic op2_sel_lq,
        input logic sel_op2_neg,
        input logic sel_op2_high
    );
        ctl_alu_op1_sel_bus = op1_sel_bus;
        ctl_alu_op1_sel_low = op1_sel_low;
        ctl_alu_op1_sel_zero = op1_sel_zero;
        ctl_alu_op2_sel_zero = op2_sel_zero;
        ctl_alu_op2_sel_bus = op2_sel_bus;
        ctl_alu_op2_sel_lq = op2_sel_lq;
        ctl_alu_sel_op2_neg = sel_op2_neg;
        ctl_alu_sel_op2_high = sel_op2_high;

        check_operand_selects(
            op1_sel_bus,
            op1_sel_low,
            op1_sel_zero,
            op2_sel_zero,
            op2_sel_bus,
            op2_sel_lq,
            sel_op2_neg,
            sel_op2_high
        );
    endtask

    // Initial block for test execution
    initial begin
        // Initialize all inputs to 0
        set_all_inputs(1'b0);
        #10;

        // Test individual operand select signals at 0 and 1
        // alu_op1_sel_bus
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // alu_op1_sel_low
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // alu_op1_sel_zero
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // alu_op2_sel_zero
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0);

        // alu_op2_sel_bus
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0);

        // alu_op2_sel_lq
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0);

        // alu_sel_op2_neg
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0);

        // alu_sel_op2_high
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        // all_low scenario (all operand selects 0)
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // all_high scenario (all operand selects 1)
        drive_and_check_operand_selects(1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1);

        // alternating_0 scenario (checkerboard pattern starting with 0)
        drive_and_check_operand_selects(1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1);

        // alternating_1 scenario (checkerboard pattern starting with 1)
        drive_and_check_operand_selects(1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0);

        // Verify that other control signals (non-operand-select) are also forwarded correctly
        // Test with all inputs set to 1
        set_all_inputs(1'b1);
        #1;
        check_output(alu_oe, 1'b1, "alu_oe");
        check_output(alu_shift_oe, 1'b1, "alu_shift_oe");
        check_output(alu_op2_oe, 1'b1, "alu_op2_oe");
        check_output(alu_res_oe, 1'b1, "alu_res_oe");
        check_output(alu_op1_oe, 1'b1, "alu_op1_oe");
        check_output(alu_bs_oe, 1'b1, "alu_bs_oe");
        check_output(alu_core_R, 1'b1, "alu_core_R");
        check_output(alu_core_V, 1'b1, "alu_core_V");
        check_output(alu_core_S, 1'b1, "alu_core_S");

        // Test with all inputs set to 0
        set_all_inputs(1'b0);
        #1;
        check_output(alu_oe, 1'b0, "alu_oe");
        check_output(alu_shift_oe, 1'b0, "alu_shift_oe");
        check_output(alu_op2_oe, 1'b0, "alu_op2_oe");
        check_output(alu_res_oe, 1'b0, "alu_res_oe");
        check_output(alu_op1_oe, 1'b0, "alu_op1_oe");
        check_output(alu_bs_oe, 1'b0, "alu_bs_oe");
        check_output(alu_core_R, 1'b0, "alu_core_R");
        check_output(alu_core_V, 1'b0, "alu_core_V");
        check_output(alu_core_S, 1'b0, "alu_core_S");

        $display("PASS: [REQ_OPERAND_SELECTS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_CORE_FLAGS =====
module tb_REQ_CORE_FLAGS;
    reg __req_done = 1'b0;

    // DUT inputs
    reg ctl_alu_oe;
    reg ctl_alu_shift_oe;
    reg ctl_alu_op2_oe;
    reg ctl_alu_res_oe;
    reg ctl_alu_op1_oe;
    reg ctl_alu_bs_oe;
    reg ctl_alu_op1_sel_bus;
    reg ctl_alu_op1_sel_low;
    reg ctl_alu_op1_sel_zero;
    reg ctl_alu_op2_sel_zero;
    reg ctl_alu_op2_sel_bus;
    reg ctl_alu_op2_sel_lq;
    reg ctl_alu_sel_op2_neg;
    reg ctl_alu_sel_op2_high;
    reg ctl_alu_core_R;
    reg ctl_alu_core_V;
    reg ctl_alu_core_S;

    // DUT outputs
    wire alu_oe;
    wire alu_shift_oe;
    wire alu_op2_oe;
    wire alu_res_oe;
    wire alu_op1_oe;
    wire alu_bs_oe;
    wire alu_op1_sel_bus;
    wire alu_op1_sel_low;
    wire alu_op1_sel_zero;
    wire alu_op2_sel_zero;
    wire alu_op2_sel_bus;
    wire alu_op2_sel_lq;
    wire alu_sel_op2_neg;
    wire alu_sel_op2_high;
    wire alu_core_R;
    wire alu_core_V;
    wire alu_core_S;

    // DUT instantiation
    alu_select dut (
        .ctl_alu_oe(ctl_alu_oe),
        .ctl_alu_shift_oe(ctl_alu_shift_oe),
        .ctl_alu_op2_oe(ctl_alu_op2_oe),
        .ctl_alu_res_oe(ctl_alu_res_oe),
        .ctl_alu_op1_oe(ctl_alu_op1_oe),
        .ctl_alu_bs_oe(ctl_alu_bs_oe),
        .ctl_alu_op1_sel_bus(ctl_alu_op1_sel_bus),
        .ctl_alu_op1_sel_low(ctl_alu_op1_sel_low),
        .ctl_alu_op1_sel_zero(ctl_alu_op1_sel_zero),
        .ctl_alu_op2_sel_zero(ctl_alu_op2_sel_zero),
        .ctl_alu_op2_sel_bus(ctl_alu_op2_sel_bus),
        .ctl_alu_op2_sel_lq(ctl_alu_op2_sel_lq),
        .ctl_alu_sel_op2_neg(ctl_alu_sel_op2_neg),
        .ctl_alu_sel_op2_high(ctl_alu_sel_op2_high),
        .ctl_alu_core_R(ctl_alu_core_R),
        .ctl_alu_core_V(ctl_alu_core_V),
        .ctl_alu_core_S(ctl_alu_core_S),
        .alu_oe(alu_oe),
        .alu_shift_oe(alu_shift_oe),
        .alu_op2_oe(alu_op2_oe),
        .alu_res_oe(alu_res_oe),
        .alu_op1_oe(alu_op1_oe),
        .alu_bs_oe(alu_bs_oe),
        .alu_op1_sel_bus(alu_op1_sel_bus),
        .alu_op1_sel_low(alu_op1_sel_low),
        .alu_op1_sel_zero(alu_op1_sel_zero),
        .alu_op2_sel_zero(alu_op2_sel_zero),
        .alu_op2_sel_bus(alu_op2_sel_bus),
        .alu_op2_sel_lq(alu_op2_sel_lq),
        .alu_sel_op2_neg(alu_sel_op2_neg),
        .alu_sel_op2_high(alu_sel_op2_high),
        .alu_core_R(alu_core_R),
        .alu_core_V(alu_core_V),
        .alu_core_S(alu_core_S)
    );

    // Task to set all inputs to a given value
    task set_all_inputs(input logic val);
        ctl_alu_oe = val;
        ctl_alu_shift_oe = val;
        ctl_alu_op2_oe = val;
        ctl_alu_res_oe = val;
        ctl_alu_op1_oe = val;
        ctl_alu_bs_oe = val;
        ctl_alu_op1_sel_bus = val;
        ctl_alu_op1_sel_low = val;
        ctl_alu_op1_sel_zero = val;
        ctl_alu_op2_sel_zero = val;
        ctl_alu_op2_sel_bus = val;
        ctl_alu_op2_sel_lq = val;
        ctl_alu_sel_op2_neg = val;
        ctl_alu_sel_op2_high = val;
        ctl_alu_core_R = val;
        ctl_alu_core_V = val;
        ctl_alu_core_S = val;
    endtask

    // Task to check core flag outputs against expected values
    task check_core_flags(input logic exp_R, exp_V, exp_S);
        #1; // Allow propagation delay
        if (alu_core_R !== exp_R) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_R mismatch: expected %b, got %b", exp_R, alu_core_R); end
        end
        if (alu_core_V !== exp_V) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_V mismatch: expected %b, got %b", exp_V, alu_core_V); end
        end
        if (alu_core_S !== exp_S) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_S mismatch: expected %b, got %b", exp_S, alu_core_S); end
        end
    endtask

    // Task to set only core flag inputs
    task set_core_flags(input logic R, V, S);
        ctl_alu_core_R = R;
        ctl_alu_core_V = V;
        ctl_alu_core_S = S;
    endtask

    // Initial block for test execution
    initial begin
        // Initialize all inputs to 0
        set_all_inputs(1'b0);
        #10;

        // Scenario: alu_core_r_0
        set_core_flags(1'b0, 1'b0, 1'b0);
        check_core_flags(1'b0, 1'b0, 1'b0);

        // Scenario: alu_core_r_1
        set_core_flags(1'b1, 1'b0, 1'b0);
        check_core_flags(1'b1, 1'b0, 1'b0);

        // Scenario: alu_core_v_0
        set_core_flags(1'b0, 1'b0, 1'b0);
        check_core_flags(1'b0, 1'b0, 1'b0);

        // Scenario: alu_core_v_1
        set_core_flags(1'b0, 1'b1, 1'b0);
        check_core_flags(1'b0, 1'b1, 1'b0);

        // Scenario: alu_core_s_0
        set_core_flags(1'b0, 1'b0, 1'b0);
        check_core_flags(1'b0, 1'b0, 1'b0);

        // Scenario: alu_core_s_1
        set_core_flags(1'b0, 1'b0, 1'b1);
        check_core_flags(1'b0, 1'b0, 1'b1);

        // Scenario: all_low
        set_all_inputs(1'b0);
        check_core_flags(1'b0, 1'b0, 1'b0);

        // Scenario: all_high
        set_all_inputs(1'b1);
        check_core_flags(1'b1, 1'b1, 1'b1);

        // Scenario: alternating_0
        // Set core flags to 0 while other inputs are 1
        set_all_inputs(1'b1);
        set_core_flags(1'b0, 1'b0, 1'b0);
        check_core_flags(1'b0, 1'b0, 1'b0);

        // Scenario: alternating_1
        // Set core flags to 1 while other inputs are 0
        set_all_inputs(1'b0);
        set_core_flags(1'b1, 1'b1, 1'b1);
        check_core_flags(1'b1, 1'b1, 1'b1);

        // Additional check: Verify that non-core outputs are not affected by core flag changes
        // Set core flags to a pattern, keep others constant, and check a non-core output
        set_all_inputs(1'b0);
        ctl_alu_oe = 1'b1;
        set_core_flags(1'b1, 1'b0, 1'b1);
        #1;
        if (alu_oe !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] Non-core output alu_oe affected by core flag change"); end
        end

        $display("PASS: [REQ_CORE_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module alu_select_combined_tb;
    tb_REQ_OPERAND_SELECTS u_REQ_OPERAND_SELECTS();
    tb_REQ_CORE_FLAGS u_REQ_CORE_FLAGS();

    initial begin
        wait (u_REQ_OPERAND_SELECTS.__req_done && u_REQ_CORE_FLAGS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
