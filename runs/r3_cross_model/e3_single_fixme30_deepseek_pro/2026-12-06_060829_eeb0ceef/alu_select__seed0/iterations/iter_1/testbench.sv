// Self-checking testbench for alu_select module
// Tests all input-to-output forwarding with corner cases
// Compatible with Icarus Verilog -g2012

`timescale 1ns / 1ps

module tb_alu_select;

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

    // Delay for signal propagation
    localparam DELAY = 10;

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
    task check_output(input string signal_name, input wire actual, input logic expected, input string req_id);
        #(DELAY);
        if (actual !== expected) begin
            $fatal(1, "FAIL [%s]: %s expected %b, got %b", req_id, signal_name, expected, actual);
        end
    endtask

    // Task to check all outputs against all inputs (direct mapping)
    task check_all_outputs(input string req_id);
        check_output("alu_oe", alu_oe, ctl_alu_oe, req_id);
        check_output("alu_shift_oe", alu_shift_oe, ctl_alu_shift_oe, req_id);
        check_output("alu_op2_oe", alu_op2_oe, ctl_alu_op2_oe, req_id);
        check_output("alu_res_oe", alu_res_oe, ctl_alu_res_oe, req_id);
        check_output("alu_op1_oe", alu_op1_oe, ctl_alu_op1_oe, req_id);
        check_output("alu_bs_oe", alu_bs_oe, ctl_alu_bs_oe, req_id);
        check_output("alu_op1_sel_bus", alu_op1_sel_bus, ctl_alu_op1_sel_bus, req_id);
        check_output("alu_op1_sel_low", alu_op1_sel_low, ctl_alu_op1_sel_low, req_id);
        check_output("alu_op1_sel_zero", alu_op1_sel_zero, ctl_alu_op1_sel_zero, req_id);
        check_output("alu_op2_sel_zero", alu_op2_sel_zero, ctl_alu_op2_sel_zero, req_id);
        check_output("alu_op2_sel_bus", alu_op2_sel_bus, ctl_alu_op2_sel_bus, req_id);
        check_output("alu_op2_sel_lq", alu_op2_sel_lq, ctl_alu_op2_sel_lq, req_id);
        check_output("alu_sel_op2_neg", alu_sel_op2_neg, ctl_alu_sel_op2_neg, req_id);
        check_output("alu_sel_op2_high", alu_sel_op2_high, ctl_alu_sel_op2_high, req_id);
        check_output("alu_core_R", alu_core_R, ctl_alu_core_R, req_id);
        check_output("alu_core_V", alu_core_V, ctl_alu_core_V, req_id);
        check_output("alu_core_S", alu_core_S, ctl_alu_core_S, req_id);
    endtask

    // Task to test a single signal toggle: set input, wait, check output
    task test_signal_toggle(
        input string signal_name,
        input wire actual_signal,
        input string req_id
    );
        logic expected_val;
        // Test 0
        expected_val = 1'b0;
        #(DELAY);
        if (actual_signal !== expected_val) begin
            $fatal(1, "FAIL [%s]: %s expected %b, got %b", req_id, signal_name, expected_val, actual_signal);
        end
        // Test 1
        expected_val = 1'b1;
        #(DELAY);
        if (actual_signal !== expected_val) begin
            $fatal(1, "FAIL [%s]: %s expected %b, got %b", req_id, signal_name, expected_val, actual_signal);
        end
        // Return to 0
        expected_val = 1'b0;
        #(DELAY);
        if (actual_signal !== expected_val) begin
            $fatal(1, "FAIL [%s]: %s expected %b, got %b", req_id, signal_name, expected_val, actual_signal);
        end
    endtask

    // Task to test alternating pattern on a group of signals
    task test_alternating_group(
        input string req_id,
        input logic pattern_a,
        input logic pattern_b
    );
        // Set all to pattern_a
        set_all_inputs(pattern_a);
        #(DELAY);
        check_all_outputs(req_id);

        // Toggle each signal individually to pattern_b and back
        // Test each output enable signal
        ctl_alu_oe = pattern_b;
        check_output("alu_oe", alu_oe, pattern_b, req_id);
        ctl_alu_oe = pattern_a;

        ctl_alu_shift_oe = pattern_b;
        check_output("alu_shift_oe", alu_shift_oe, pattern_b, req_id);
        ctl_alu_shift_oe = pattern_a;

        ctl_alu_op2_oe = pattern_b;
        check_output("alu_op2_oe", alu_op2_oe, pattern_b, req_id);
        ctl_alu_op2_oe = pattern_a;

        ctl_alu_res_oe = pattern_b;
        check_output("alu_res_oe", alu_res_oe, pattern_b, req_id);
        ctl_alu_res_oe = pattern_a;

        ctl_alu_op1_oe = pattern_b;
        check_output("alu_op1_oe", alu_op1_oe, pattern_b, req_id);
        ctl_alu_op1_oe = pattern_a;

        ctl_alu_bs_oe = pattern_b;
        check_output("alu_bs_oe", alu_bs_oe, pattern_b, req_id);
        ctl_alu_bs_oe = pattern_a;

        // Operand select signals
        ctl_alu_op1_sel_bus = pattern_b;
        check_output("alu_op1_sel_bus", alu_op1_sel_bus, pattern_b, req_id);
        ctl_alu_op1_sel_bus = pattern_a;

        ctl_alu_op1_sel_low = pattern_b;
        check_output("alu_op1_sel_low", alu_op1_sel_low, pattern_b, req_id);
        ctl_alu_op1_sel_low = pattern_a;

        ctl_alu_op1_sel_zero = pattern_b;
        check_output("alu_op1_sel_zero", alu_op1_sel_zero, pattern_b, req_id);
        ctl_alu_op1_sel_zero = pattern_a;

        ctl_alu_op2_sel_zero = pattern_b;
        check_output("alu_op2_sel_zero", alu_op2_sel_zero, pattern_b, req_id);
        ctl_alu_op2_sel_zero = pattern_a;

        ctl_alu_op2_sel_bus = pattern_b;
        check_output("alu_op2_sel_bus", alu_op2_sel_bus, pattern_b, req_id);
        ctl_alu_op2_sel_bus = pattern_a;

        ctl_alu_op2_sel_lq = pattern_b;
        check_output("alu_op2_sel_lq", alu_op2_sel_lq, pattern_b, req_id);
        ctl_alu_op2_sel_lq = pattern_a;

        ctl_alu_sel_op2_neg = pattern_b;
        check_output("alu_sel_op2_neg", alu_sel_op2_neg, pattern_b, req_id);
        ctl_alu_sel_op2_neg = pattern_a;

        ctl_alu_sel_op2_high = pattern_b;
        check_output("alu_sel_op2_high", alu_sel_op2_high, pattern_b, req_id);
        ctl_alu_sel_op2_high = pattern_a;

        // Core flags
        ctl_alu_core_R = pattern_b;
        check_output("alu_core_R", alu_core_R, pattern_b, req_id);
        ctl_alu_core_R = pattern_a;

        ctl_alu_core_V = pattern_b;
        check_output("alu_core_V", alu_core_V, pattern_b, req_id);
        ctl_alu_core_V = pattern_a;

        ctl_alu_core_S = pattern_b;
        check_output("alu_core_S", alu_core_S, pattern_b, req_id);
        ctl_alu_core_S = pattern_a;
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs to 0
        set_all_inputs(1'b0);
        #(DELAY);

        // =============================================
        // [REQ_OUTPUT_ENABLES] Tests
        // =============================================
        $display("Testing [REQ_OUTPUT_ENABLES]...");

        // Test individual output enable signals
        // alu_oe
        ctl_alu_oe = 1'b0;
        test_signal_toggle("alu_oe", alu_oe, "REQ_OUTPUT_ENABLES");
        ctl_alu_oe = 1'b0;
        ctl_alu_oe = 1'b1;
        test_signal_toggle("alu_oe", alu_oe, "REQ_OUTPUT_ENABLES");
        ctl_alu_oe = 1'b0;

        // alu_shift_oe
        ctl_alu_shift_oe = 1'b0;
        test_signal_toggle("alu_shift_oe", alu_shift_oe, "REQ_OUTPUT_ENABLES");
        ctl_alu_shift_oe = 1'b0;
        ctl_alu_shift_oe = 1'b1;
        test_signal_toggle("alu_shift_oe", alu_shift_oe, "REQ_OUTPUT_ENABLES");
        ctl_alu_shift_oe = 1'b0;

        // alu_op2_oe
        ctl_alu_op2_oe = 1'b0;
        test_signal_toggle("alu_op2_oe", alu_op2_oe, "REQ_OUTPUT_ENABLES");
        ctl_alu_op2_oe = 1'b0;
        ctl_alu_op2_oe = 1'b1;
        test_signal_toggle("alu_op2_oe", alu_op2_oe, "REQ_OUTPUT_ENABLES");
        ctl_alu_op2_oe = 1'b0;

        // alu_res_oe
        ctl_alu_res_oe = 1'b0;
        test_signal_toggle("alu_res_oe", alu_res_oe, "REQ_OUTPUT_ENABLES");
        ctl_alu_res_oe = 1'b0;
        ctl_alu_res_oe = 1'b1;
        test_signal_toggle("alu_res_oe", alu_res_oe, "REQ_OUTPUT_ENABLES");
        ctl_alu_res_oe = 1'b0;

        // alu_op1_oe
        ctl_alu_op1_oe = 1'b0;
        test_signal_toggle("alu_op1_oe", alu_op1_oe, "REQ_OUTPUT_ENABLES");
        ctl_alu_op1_oe = 1'b0;
        ctl_alu_op1_oe = 1'b1;
        test_signal_toggle("alu_op1_oe", alu_op1_oe, "REQ_OUTPUT_ENABLES");
        ctl_alu_op1_oe = 1'b0;

        // alu_bs_oe
        ctl_alu_bs_oe = 1'b0;
        test_signal_toggle("alu_bs_oe", alu_bs_oe, "REQ_OUTPUT_ENABLES");
        ctl_alu_bs_oe = 1'b0;
        ctl_alu_bs_oe = 1'b1;
        test_signal_toggle("alu_bs_oe", alu_bs_oe, "REQ_OUTPUT_ENABLES");
        ctl_alu_bs_oe = 1'b0;

        // All output enables low
        set_all_inputs(1'b0);
        ctl_alu_oe = 1'b0;
        ctl_alu_shift_oe = 1'b0;
        ctl_alu_op2_oe = 1'b0;
        ctl_alu_res_oe = 1'b0;
        ctl_alu_op1_oe = 1'b0;
        ctl_alu_bs_oe = 1'b0;
        check_output("alu_oe", alu_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_shift_oe", alu_shift_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_op2_oe", alu_op2_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_res_oe", alu_res_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_op1_oe", alu_op1_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_bs_oe", alu_bs_oe, 1'b0, "REQ_OUTPUT_ENABLES");

        // All output enables high
        ctl_alu_oe = 1'b1;
        ctl_alu_shift_oe = 1'b1;
        ctl_alu_op2_oe = 1'b1;
        ctl_alu_res_oe = 1'b1;
        ctl_alu_op1_oe = 1'b1;
        ctl_alu_bs_oe = 1'b1;
        check_output("alu_oe", alu_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_shift_oe", alu_shift_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_op2_oe", alu_op2_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_res_oe", alu_res_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_op1_oe", alu_op1_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_bs_oe", alu_bs_oe, 1'b1, "REQ_OUTPUT_ENABLES");

        // Alternating patterns for output enables
        set_all_inputs(1'b0);
        test_alternating_group("REQ_OUTPUT_ENABLES", 1'b0, 1'b1);
        set_all_inputs(1'b1);
        test_alternating_group("REQ_OUTPUT_ENABLES", 1'b1, 1'b0);

        // =============================================
        // [REQ_OPERAND_SELECTS] Tests
        // =============================================
        $display("Testing [REQ_OPERAND_SELECTS]...");

        // Reset all inputs
        set_all_inputs(1'b0);
        #(DELAY);

        // Test individual operand select signals
        // alu_op1_sel_bus
        ctl_alu_op1_sel_bus = 1'b0;
        test_signal_toggle("alu_op1_sel_bus", alu_op1_sel_bus, "REQ_OPERAND_SELECTS");
        ctl_alu_op1_sel_bus = 1'b0;
        ctl_alu_op1_sel_bus = 1'b1;
        test_signal_toggle("alu_op1_sel_bus", alu_op1_sel_bus, "REQ_OPERAND_SELECTS");
        ctl_alu_op1_sel_bus = 1'b0;

        // alu_op1_sel_low
        ctl_alu_op1_sel_low = 1'b0;
        test_signal_toggle("alu_op1_sel_low", alu_op1_sel_low, "REQ_OPERAND_SELECTS");
        ctl_alu_op1_sel_low = 1'b0;
        ctl_alu_op1_sel_low = 1'b1;
        test_signal_toggle("alu_op1_sel_low", alu_op1_sel_low, "REQ_OPERAND_SELECTS");
        ctl_alu_op1_sel_low = 1'b0;

        // alu_op1_sel_zero
        ctl_alu_op1_sel_zero = 1'b0;
        test_signal_toggle("alu_op1_sel_zero", alu_op1_sel_zero, "REQ_OPERAND_SELECTS");
        ctl_alu_op1_sel_zero = 1'b0;
        ctl_alu_op1_sel_zero = 1'b1;
        test_signal_toggle("alu_op1_sel_zero", alu_op1_sel_zero, "REQ_OPERAND_SELECTS");
        ctl_alu_op1_sel_zero = 1'b0;

        // alu_op2_sel_zero
        ctl_alu_op2_sel_zero = 1'b0;
        test_signal_toggle("alu_op2_sel_zero", alu_op2_sel_zero, "REQ_OPERAND_SELECTS");
        ctl_alu_op2_sel_zero = 1'b0;
        ctl_alu_op2_sel_zero = 1'b1;
        test_signal_toggle("alu_op2_sel_zero", alu_op2_sel_zero, "REQ_OPERAND_SELECTS");
        ctl_alu_op2_sel_zero = 1'b0;

        // alu_op2_sel_bus
        ctl_alu_op2_sel_bus = 1'b0;
        test_signal_toggle("alu_op2_sel_bus", alu_op2_sel_bus, "REQ_OPERAND_SELECTS");
        ctl_alu_op2_sel_bus = 1'b0;
        ctl_alu_op2_sel_bus = 1'b1;
        test_signal_toggle("alu_op2_sel_bus", alu_op2_sel_bus, "REQ_OPERAND_SELECTS");
        ctl_alu_op2_sel_bus = 1'b0;

        // alu_op2_sel_lq
        ctl_alu_op2_sel_lq = 1'b0;
        test_signal_toggle("alu_op2_sel_lq", alu_op2_sel_lq, "REQ_OPERAND_SELECTS");
        ctl_alu_op2_sel_lq = 1'b0;
        ctl_alu_op2_sel_lq = 1'b1;
        test_signal_toggle("alu_op2_sel_lq", alu_op2_sel_lq, "REQ_OPERAND_SELECTS");
        ctl_alu_op2_sel_lq = 1'b0;

        // alu_sel_op2_neg
        ctl_alu_sel_op2_neg = 1'b0;
        test_signal_toggle("alu_sel_op2_neg", alu_sel_op2_neg, "REQ_OPERAND_SELECTS");
        ctl_alu_sel_op2_neg = 1'b0;
        ctl_alu_sel_op2_neg = 1'b1;
        test_signal_toggle("alu_sel_op2_neg", alu_sel_op2_neg, "REQ_OPERAND_SELECTS");
        ctl_alu_sel_op2_neg = 1'b0;

        // alu_sel_op2_high
        ctl_alu_sel_op2_high = 1'b0;
        test_signal_toggle("alu_sel_op2_high", alu_sel_op2_high, "REQ_OPERAND_SELECTS");
        ctl_alu_sel_op2_high = 1'b0;
        ctl_alu_sel_op2_high = 1'b1;
        test_signal_toggle("alu_sel_op2_high", alu_sel_op2_high, "REQ_OPERAND_SELECTS");
        ctl_alu_sel_op2_high = 1'b0;

        // All operand selects low
        set_all_inputs(1'b0);
        check_output("alu_op1_sel_bus", alu_op1_sel_bus, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_low", alu_op1_sel_low, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_zero", alu_op1_sel_zero, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_zero", alu_op2_sel_zero, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_bus", alu_op2_sel_bus, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_lq", alu_op2_sel_lq, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_neg", alu_sel_op2_neg, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_high", alu_sel_op2_high, 1'b0, "REQ_OPERAND_SELECTS");

        // All operand selects high
        ctl_alu_op1_sel_bus = 1'b1;
        ctl_alu_op1_sel_low = 1'b1;
        ctl_alu_op1_sel_zero = 1'b1;
        ctl_alu_op2_sel_zero = 1'b1;
        ctl_alu_op2_sel_bus = 1'b1;
        ctl_alu_op2_sel_lq = 1'b1;
        ctl_alu_sel_op2_neg = 1'b1;
        ctl_alu_sel_op2_high = 1'b1;
        check_output("alu_op1_sel_bus", alu_op1_sel_bus, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_low", alu_op1_sel_low, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_zero", alu_op1_sel_zero, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_zero", alu_op2_sel_zero, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_bus", alu_op2_sel_bus, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_lq", alu_op2_sel_lq, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_neg", alu_sel_op2_neg, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_high", alu_sel_op2_high, 1'b1, "REQ_OPERAND_SELECTS");

        // Alternating patterns for operand selects
        set_all_inputs(1'b0);
        test_alternating_group("REQ_OPERAND_SELECTS", 1'b0, 1'b1);
        set_all_inputs(1'b1);
        test_alternating_group("REQ_OPERAND_SELECTS", 1'b1, 1'b0);

        // =============================================
        // [REQ_CORE_FLAGS] Tests
        // =============================================
        $display("Testing [REQ_CORE_FLAGS]...");

        // Reset all inputs
        set_all_inputs(1'b0);
        #(DELAY);

        // Test individual core flag signals
        // alu_core_R
        ctl_alu_core_R = 1'b0;
        test_signal_toggle("alu_core_R", alu_core_R, "REQ_CORE_FLAGS");
        ctl_alu_core_R = 1'b0;
        ctl_alu_core_R = 1'b1;
        test_signal_toggle("alu_core_R", alu_core_R, "REQ_CORE_FLAGS");
        ctl_alu_core_R = 1'b0;

        // alu_core_V
        ctl_alu_core_V = 1'b0;
        test_signal_toggle("alu_core_V", alu_core_V, "REQ_CORE_FLAGS");
        ctl_alu_core_V = 1'b0;
        ctl_alu_core_V = 1'b1;
        test_signal_toggle("alu_core_V", alu_core_V, "REQ_CORE_FLAGS");
        ctl_alu_core_V = 1'b0;

        // alu_core_S
        ctl_alu_core_S = 1'b0;
        test_signal_toggle("alu_core_S", alu_core_S, "REQ_CORE_FLAGS");
        ctl_alu_core_S = 1'b0;
        ctl_alu_core_S = 1'b1;
        test_signal_toggle("alu_core_S", alu_core_S, "REQ_CORE_FLAGS");
        ctl_alu_core_S = 1'b0;

        // All core flags low
        set_all_inputs(1'b0);
        check_output("alu_core_R", alu_core_R, 1'b0, "REQ_CORE_FLAGS");
        check_output("alu_core_V", alu_core_V, 1'b0, "REQ_CORE_FLAGS");
        check_output("alu_core_S", alu_core_S, 1'b0, "REQ_CORE_FLAGS");

        // All core flags high
        ctl_alu_core_R = 1'b1;
        ctl_alu_core_V = 1'b1;
        ctl_alu_core_S = 1'b1;
        check_output("alu_core_R", alu_core_R, 1'b1, "REQ_CORE_FLAGS");
        check_output("alu_core_V", alu_core_V, 1'b1, "REQ_CORE_FLAGS");
        check_output("alu_core_S", alu_core_S, 1'b1, "REQ_CORE_FLAGS");

        // Alternating patterns for core flags
        set_all_inputs(1'b0);
        test_alternating_group("REQ_CORE_FLAGS", 1'b0, 1'b1);
        set_all_inputs(1'b1);
        test_alternating_group("REQ_CORE_FLAGS", 1'b1, 1'b0);

        // =============================================
        // Additional corner case: Random pattern test
        // =============================================
        $display("Testing random pattern...");
        set_all_inputs(1'b0);
        #(DELAY);

        // Set a specific pattern
        ctl_alu_oe = 1'b1;
        ctl_alu_shift_oe = 1'b0;
        ctl_alu_op2_oe = 1'b1;
        ctl_alu_res_oe = 1'b0;
        ctl_alu_op1_oe = 1'b1;
        ctl_alu_bs_oe = 1'b0;
        ctl_alu_op1_sel_bus = 1'b1;
        ctl_alu_op1_sel_low = 1'b0;
        ctl_alu_op1_sel_zero = 1'b1;
        ctl_alu_op2_sel_zero = 1'b0;
        ctl_alu_op2_sel_bus = 1'b1;
        ctl_alu_op2_sel_lq = 1'b0;
        ctl_alu_sel_op2_neg = 1'b1;
        ctl_alu_sel_op2_high = 1'b0;
        ctl_alu_core_R = 1'b1;
        ctl_alu_core_V = 1'b0;
        ctl_alu_core_S = 1'b1;

        check_all_outputs("REQ_OUTPUT_ENABLES");

        // Invert pattern
        ctl_alu_oe = ~ctl_alu_oe;
        ctl_alu_shift_oe = ~ctl_alu_shift_oe;
        ctl_alu_op2_oe = ~ctl_alu_op2_oe;
        ctl_alu_res_oe = ~ctl_alu_res_oe;
        ctl_alu_op1_oe = ~ctl_alu_op1_oe;
        ctl_alu_bs_oe = ~ctl_alu_bs_oe;
        ctl_alu_op1_sel_bus = ~ctl_alu_op1_sel_bus;
        ctl_alu_op1_sel_low = ~ctl_alu_op1_sel_low;
        ctl_alu_op1_sel_zero = ~ctl_alu_op1_sel_zero;
        ctl_alu_op2_sel_zero = ~ctl_alu_op2_sel_zero;
        ctl_alu_op2_sel_bus = ~ctl_alu_op2_sel_bus;
        ctl_alu_op2_sel_lq = ~ctl_alu_op2_sel_lq;
        ctl_alu_sel_op2_neg = ~ctl_alu_sel_op2_neg;
        ctl_alu_sel_op2_high = ~ctl_alu_sel_op2_high;
        ctl_alu_core_R = ~ctl_alu_core_R;
        ctl_alu_core_V = ~ctl_alu_core_V;
        ctl_alu_core_S = ~ctl_alu_core_S;

        check_all_outputs("REQ_OUTPUT_ENABLES");

        // =============================================
        // All tests passed
        // =============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
