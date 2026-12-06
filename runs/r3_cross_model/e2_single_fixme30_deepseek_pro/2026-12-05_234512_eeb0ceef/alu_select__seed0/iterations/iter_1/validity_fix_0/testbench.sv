// Self-checking testbench for alu_select module
// Tests all forwarding paths and corner cases per specification

module tb_alu_select;
    // DUT inputs (reg for driving)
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

    // DUT outputs (wire for monitoring)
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
    task check_output(input string signal_name, input logic actual, input logic expected, input string req_id);
        if (actual !== expected) begin
            $fatal(1, "FAIL [%s]: %s expected %b, got %b", req_id, signal_name, expected, actual);
        end
    endtask

    // Task to apply delay for propagation
    task apply_delay;
        #1;
    endtask

    // Task to test a single signal pair (input -> output)
    // Passes the output value directly (read from wire at call site)
    task test_signal_pair(
        input string signal_name,
        input string req_id,
        input logic output_val_0,
        input logic output_val_1,
        input logic output_val_0_again
    );
        check_output(signal_name, output_val_0, 1'b0, req_id);
        check_output(signal_name, output_val_1, 1'b1, req_id);
        check_output(signal_name, output_val_0_again, 1'b0, req_id);
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs to 0
        set_all_inputs(1'b0);
        apply_delay;

        // ============================================
        // [REQ_OUTPUT_ENABLES] Tests
        // ============================================
        $display("Testing [REQ_OUTPUT_ENABLES]...");

        // Individual signal tests: alu_oe
        ctl_alu_oe = 1'b0; apply_delay;
        test_signal_pair("alu_oe", "REQ_OUTPUT_ENABLES", alu_oe, alu_oe, alu_oe);
        ctl_alu_oe = 1'b1; apply_delay;
        test_signal_pair("alu_oe", "REQ_OUTPUT_ENABLES", alu_oe, alu_oe, alu_oe);
        ctl_alu_oe = 1'b0; apply_delay;
        test_signal_pair("alu_oe", "REQ_OUTPUT_ENABLES", alu_oe, alu_oe, alu_oe);

        // Individual signal tests: alu_shift_oe
        ctl_alu_shift_oe = 1'b0; apply_delay;
        test_signal_pair("alu_shift_oe", "REQ_OUTPUT_ENABLES", alu_shift_oe, alu_shift_oe, alu_shift_oe);
        ctl_alu_shift_oe = 1'b1; apply_delay;
        test_signal_pair("alu_shift_oe", "REQ_OUTPUT_ENABLES", alu_shift_oe, alu_shift_oe, alu_shift_oe);
        ctl_alu_shift_oe = 1'b0; apply_delay;
        test_signal_pair("alu_shift_oe", "REQ_OUTPUT_ENABLES", alu_shift_oe, alu_shift_oe, alu_shift_oe);

        // Individual signal tests: alu_op2_oe
        ctl_alu_op2_oe = 1'b0; apply_delay;
        test_signal_pair("alu_op2_oe", "REQ_OUTPUT_ENABLES", alu_op2_oe, alu_op2_oe, alu_op2_oe);
        ctl_alu_op2_oe = 1'b1; apply_delay;
        test_signal_pair("alu_op2_oe", "REQ_OUTPUT_ENABLES", alu_op2_oe, alu_op2_oe, alu_op2_oe);
        ctl_alu_op2_oe = 1'b0; apply_delay;
        test_signal_pair("alu_op2_oe", "REQ_OUTPUT_ENABLES", alu_op2_oe, alu_op2_oe, alu_op2_oe);

        // Individual signal tests: alu_res_oe
        ctl_alu_res_oe = 1'b0; apply_delay;
        test_signal_pair("alu_res_oe", "REQ_OUTPUT_ENABLES", alu_res_oe, alu_res_oe, alu_res_oe);
        ctl_alu_res_oe = 1'b1; apply_delay;
        test_signal_pair("alu_res_oe", "REQ_OUTPUT_ENABLES", alu_res_oe, alu_res_oe, alu_res_oe);
        ctl_alu_res_oe = 1'b0; apply_delay;
        test_signal_pair("alu_res_oe", "REQ_OUTPUT_ENABLES", alu_res_oe, alu_res_oe, alu_res_oe);

        // Individual signal tests: alu_op1_oe
        ctl_alu_op1_oe = 1'b0; apply_delay;
        test_signal_pair("alu_op1_oe", "REQ_OUTPUT_ENABLES", alu_op1_oe, alu_op1_oe, alu_op1_oe);
        ctl_alu_op1_oe = 1'b1; apply_delay;
        test_signal_pair("alu_op1_oe", "REQ_OUTPUT_ENABLES", alu_op1_oe, alu_op1_oe, alu_op1_oe);
        ctl_alu_op1_oe = 1'b0; apply_delay;
        test_signal_pair("alu_op1_oe", "REQ_OUTPUT_ENABLES", alu_op1_oe, alu_op1_oe, alu_op1_oe);

        // Individual signal tests: alu_bs_oe
        ctl_alu_bs_oe = 1'b0; apply_delay;
        test_signal_pair("alu_bs_oe", "REQ_OUTPUT_ENABLES", alu_bs_oe, alu_bs_oe, alu_bs_oe);
        ctl_alu_bs_oe = 1'b1; apply_delay;
        test_signal_pair("alu_bs_oe", "REQ_OUTPUT_ENABLES", alu_bs_oe, alu_bs_oe, alu_bs_oe);
        ctl_alu_bs_oe = 1'b0; apply_delay;
        test_signal_pair("alu_bs_oe", "REQ_OUTPUT_ENABLES", alu_bs_oe, alu_bs_oe, alu_bs_oe);

        // All low test
        set_all_inputs(1'b0);
        apply_delay;
        check_output("alu_oe", alu_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_shift_oe", alu_shift_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_op2_oe", alu_op2_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_res_oe", alu_res_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_op1_oe", alu_op1_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_bs_oe", alu_bs_oe, 1'b0, "REQ_OUTPUT_ENABLES");

        // All high test
        set_all_inputs(1'b1);
        apply_delay;
        check_output("alu_oe", alu_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_shift_oe", alu_shift_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_op2_oe", alu_op2_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_res_oe", alu_res_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_op1_oe", alu_op1_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_bs_oe", alu_bs_oe, 1'b1, "REQ_OUTPUT_ENABLES");

        // Alternating pattern tests for output enables
        $display("Testing [REQ_OUTPUT_ENABLES] alternating patterns...");
        set_all_inputs(1'b0);
        apply_delay;

        // Alternating 1: 101010
        ctl_alu_oe = 1'b0;
        ctl_alu_shift_oe = 1'b1;
        ctl_alu_op2_oe = 1'b0;
        ctl_alu_res_oe = 1'b1;
        ctl_alu_op1_oe = 1'b0;
        ctl_alu_bs_oe = 1'b1;
        apply_delay;
        check_output("alu_oe", alu_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_shift_oe", alu_shift_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_op2_oe", alu_op2_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_res_oe", alu_res_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_op1_oe", alu_op1_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_bs_oe", alu_bs_oe, 1'b1, "REQ_OUTPUT_ENABLES");

        // Alternating 0: 010101
        ctl_alu_oe = 1'b1;
        ctl_alu_shift_oe = 1'b0;
        ctl_alu_op2_oe = 1'b1;
        ctl_alu_res_oe = 1'b0;
        ctl_alu_op1_oe = 1'b1;
        ctl_alu_bs_oe = 1'b0;
        apply_delay;
        check_output("alu_oe", alu_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_shift_oe", alu_shift_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_op2_oe", alu_op2_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_res_oe", alu_res_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_op1_oe", alu_op1_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_bs_oe", alu_bs_oe, 1'b0, "REQ_OUTPUT_ENABLES");

        // ============================================
        // [REQ_OPERAND_SELECTS] Tests
        // ============================================
        $display("Testing [REQ_OPERAND_SELECTS]...");

        // Reset all to 0
        set_all_inputs(1'b0);
        apply_delay;

        // Individual signal tests: alu_op1_sel_bus
        ctl_alu_op1_sel_bus = 1'b0; apply_delay;
        test_signal_pair("alu_op1_sel_bus", "REQ_OPERAND_SELECTS", alu_op1_sel_bus, alu_op1_sel_bus, alu_op1_sel_bus);
        ctl_alu_op1_sel_bus = 1'b1; apply_delay;
        test_signal_pair("alu_op1_sel_bus", "REQ_OPERAND_SELECTS", alu_op1_sel_bus, alu_op1_sel_bus, alu_op1_sel_bus);
        ctl_alu_op1_sel_bus = 1'b0; apply_delay;
        test_signal_pair("alu_op1_sel_bus", "REQ_OPERAND_SELECTS", alu_op1_sel_bus, alu_op1_sel_bus, alu_op1_sel_bus);

        // Individual signal tests: alu_op1_sel_low
        ctl_alu_op1_sel_low = 1'b0; apply_delay;
        test_signal_pair("alu_op1_sel_low", "REQ_OPERAND_SELECTS", alu_op1_sel_low, alu_op1_sel_low, alu_op1_sel_low);
        ctl_alu_op1_sel_low = 1'b1; apply_delay;
        test_signal_pair("alu_op1_sel_low", "REQ_OPERAND_SELECTS", alu_op1_sel_low, alu_op1_sel_low, alu_op1_sel_low);
        ctl_alu_op1_sel_low = 1'b0; apply_delay;
        test_signal_pair("alu_op1_sel_low", "REQ_OPERAND_SELECTS", alu_op1_sel_low, alu_op1_sel_low, alu_op1_sel_low);

        // Individual signal tests: alu_op1_sel_zero
        ctl_alu_op1_sel_zero = 1'b0; apply_delay;
        test_signal_pair("alu_op1_sel_zero", "REQ_OPERAND_SELECTS", alu_op1_sel_zero, alu_op1_sel_zero, alu_op1_sel_zero);
        ctl_alu_op1_sel_zero = 1'b1; apply_delay;
        test_signal_pair("alu_op1_sel_zero", "REQ_OPERAND_SELECTS", alu_op1_sel_zero, alu_op1_sel_zero, alu_op1_sel_zero);
        ctl_alu_op1_sel_zero = 1'b0; apply_delay;
        test_signal_pair("alu_op1_sel_zero", "REQ_OPERAND_SELECTS", alu_op1_sel_zero, alu_op1_sel_zero, alu_op1_sel_zero);

        // Individual signal tests: alu_op2_sel_zero
        ctl_alu_op2_sel_zero = 1'b0; apply_delay;
        test_signal_pair("alu_op2_sel_zero", "REQ_OPERAND_SELECTS", alu_op2_sel_zero, alu_op2_sel_zero, alu_op2_sel_zero);
        ctl_alu_op2_sel_zero = 1'b1; apply_delay;
        test_signal_pair("alu_op2_sel_zero", "REQ_OPERAND_SELECTS", alu_op2_sel_zero, alu_op2_sel_zero, alu_op2_sel_zero);
        ctl_alu_op2_sel_zero = 1'b0; apply_delay;
        test_signal_pair("alu_op2_sel_zero", "REQ_OPERAND_SELECTS", alu_op2_sel_zero, alu_op2_sel_zero, alu_op2_sel_zero);

        // Individual signal tests: alu_op2_sel_bus
        ctl_alu_op2_sel_bus = 1'b0; apply_delay;
        test_signal_pair("alu_op2_sel_bus", "REQ_OPERAND_SELECTS", alu_op2_sel_bus, alu_op2_sel_bus, alu_op2_sel_bus);
        ctl_alu_op2_sel_bus = 1'b1; apply_delay;
        test_signal_pair("alu_op2_sel_bus", "REQ_OPERAND_SELECTS", alu_op2_sel_bus, alu_op2_sel_bus, alu_op2_sel_bus);
        ctl_alu_op2_sel_bus = 1'b0; apply_delay;
        test_signal_pair("alu_op2_sel_bus", "REQ_OPERAND_SELECTS", alu_op2_sel_bus, alu_op2_sel_bus, alu_op2_sel_bus);

        // Individual signal tests: alu_op2_sel_lq
        ctl_alu_op2_sel_lq = 1'b0; apply_delay;
        test_signal_pair("alu_op2_sel_lq", "REQ_OPERAND_SELECTS", alu_op2_sel_lq, alu_op2_sel_lq, alu_op2_sel_lq);
        ctl_alu_op2_sel_lq = 1'b1; apply_delay;
        test_signal_pair("alu_op2_sel_lq", "REQ_OPERAND_SELECTS", alu_op2_sel_lq, alu_op2_sel_lq, alu_op2_sel_lq);
        ctl_alu_op2_sel_lq = 1'b0; apply_delay;
        test_signal_pair("alu_op2_sel_lq", "REQ_OPERAND_SELECTS", alu_op2_sel_lq, alu_op2_sel_lq, alu_op2_sel_lq);

        // Individual signal tests: alu_sel_op2_neg
        ctl_alu_sel_op2_neg = 1'b0; apply_delay;
        test_signal_pair("alu_sel_op2_neg", "REQ_OPERAND_SELECTS", alu_sel_op2_neg, alu_sel_op2_neg, alu_sel_op2_neg);
        ctl_alu_sel_op2_neg = 1'b1; apply_delay;
        test_signal_pair("alu_sel_op2_neg", "REQ_OPERAND_SELECTS", alu_sel_op2_neg, alu_sel_op2_neg, alu_sel_op2_neg);
        ctl_alu_sel_op2_neg = 1'b0; apply_delay;
        test_signal_pair("alu_sel_op2_neg", "REQ_OPERAND_SELECTS", alu_sel_op2_neg, alu_sel_op2_neg, alu_sel_op2_neg);

        // Individual signal tests: alu_sel_op2_high
        ctl_alu_sel_op2_high = 1'b0; apply_delay;
        test_signal_pair("alu_sel_op2_high", "REQ_OPERAND_SELECTS", alu_sel_op2_high, alu_sel_op2_high, alu_sel_op2_high);
        ctl_alu_sel_op2_high = 1'b1; apply_delay;
        test_signal_pair("alu_sel_op2_high", "REQ_OPERAND_SELECTS", alu_sel_op2_high, alu_sel_op2_high, alu_sel_op2_high);
        ctl_alu_sel_op2_high = 1'b0; apply_delay;
        test_signal_pair("alu_sel_op2_high", "REQ_OPERAND_SELECTS", alu_sel_op2_high, alu_sel_op2_high, alu_sel_op2_high);

        // All low test for operand selects
        set_all_inputs(1'b0);
        apply_delay;
        check_output("alu_op1_sel_bus", alu_op1_sel_bus, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_low", alu_op1_sel_low, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_zero", alu_op1_sel_zero, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_zero", alu_op2_sel_zero, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_bus", alu_op2_sel_bus, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_lq", alu_op2_sel_lq, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_neg", alu_sel_op2_neg, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_high", alu_sel_op2_high, 1'b0, "REQ_OPERAND_SELECTS");

        // All high test for operand selects
        set_all_inputs(1'b1);
        apply_delay;
        check_output("alu_op1_sel_bus", alu_op1_sel_bus, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_low", alu_op1_sel_low, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_zero", alu_op1_sel_zero, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_zero", alu_op2_sel_zero, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_bus", alu_op2_sel_bus, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_lq", alu_op2_sel_lq, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_neg", alu_sel_op2_neg, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_high", alu_sel_op2_high, 1'b1, "REQ_OPERAND_SELECTS");

        // Alternating pattern tests for operand selects
        $display("Testing [REQ_OPERAND_SELECTS] alternating patterns...");
        set_all_inputs(1'b0);
        apply_delay;

        // Alternating 1: 10101010
        ctl_alu_op1_sel_bus = 1'b1;
        ctl_alu_op1_sel_low = 1'b0;
        ctl_alu_op1_sel_zero = 1'b1;
        ctl_alu_op2_sel_zero = 1'b0;
        ctl_alu_op2_sel_bus = 1'b1;
        ctl_alu_op2_sel_lq = 1'b0;
        ctl_alu_sel_op2_neg = 1'b1;
        ctl_alu_sel_op2_high = 1'b0;
        apply_delay;
        check_output("alu_op1_sel_bus", alu_op1_sel_bus, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_low", alu_op1_sel_low, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_zero", alu_op1_sel_zero, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_zero", alu_op2_sel_zero, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_bus", alu_op2_sel_bus, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_lq", alu_op2_sel_lq, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_neg", alu_sel_op2_neg, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_high", alu_sel_op2_high, 1'b0, "REQ_OPERAND_SELECTS");

        // Alternating 0: 01010101
        ctl_alu_op1_sel_bus = 1'b0;
        ctl_alu_op1_sel_low = 1'b1;
        ctl_alu_op1_sel_zero = 1'b0;
        ctl_alu_op2_sel_zero = 1'b1;
        ctl_alu_op2_sel_bus = 1'b0;
        ctl_alu_op2_sel_lq = 1'b1;
        ctl_alu_sel_op2_neg = 1'b0;
        ctl_alu_sel_op2_high = 1'b1;
        apply_delay;
        check_output("alu_op1_sel_bus", alu_op1_sel_bus, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_low", alu_op1_sel_low, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_zero", alu_op1_sel_zero, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_zero", alu_op2_sel_zero, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_bus", alu_op2_sel_bus, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_lq", alu_op2_sel_lq, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_neg", alu_sel_op2_neg, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_high", alu_sel_op2_high, 1'b1, "REQ_OPERAND_SELECTS");

        // ============================================
        // [REQ_CORE_FLAGS] Tests
        // ============================================
        $display("Testing [REQ_CORE_FLAGS]...");

        // Reset all to 0
        set_all_inputs(1'b0);
        apply_delay;

        // Individual signal tests: alu_core_R
        ctl_alu_core_R = 1'b0; apply_delay;
        test_signal_pair("alu_core_R", "REQ_CORE_FLAGS", alu_core_R, alu_core_R, alu_core_R);
        ctl_alu_core_R = 1'b1; apply_delay;
        test_signal_pair("alu_core_R", "REQ_CORE_FLAGS", alu_core_R, alu_core_R, alu_core_R);
        ctl_alu_core_R = 1'b0; apply_delay;
        test_signal_pair("alu_core_R", "REQ_CORE_FLAGS", alu_core_R, alu_core_R, alu_core_R);

        // Individual signal tests: alu_core_V
        ctl_alu_core_V = 1'b0; apply_delay;
        test_signal_pair("alu_core_V", "REQ_CORE_FLAGS", alu_core_V, alu_core_V, alu_core_V);
        ctl_alu_core_V = 1'b1; apply_delay;
        test_signal_pair("alu_core_V", "REQ_CORE_FLAGS", alu_core_V, alu_core_V, alu_core_V);
        ctl_alu_core_V = 1'b0; apply_delay;
        test_signal_pair("alu_core_V", "REQ_CORE_FLAGS", alu_core_V, alu_core_V, alu_core_V);

        // Individual signal tests: alu_core_S
        ctl_alu_core_S = 1'b0; apply_delay;
        test_signal_pair("alu_core_S", "REQ_CORE_FLAGS", alu_core_S, alu_core_S, alu_core_S);
        ctl_alu_core_S = 1'b1; apply_delay;
        test_signal_pair("alu_core_S", "REQ_CORE_FLAGS", alu_core_S, alu_core_S, alu_core_S);
        ctl_alu_core_S = 1'b0; apply_delay;
        test_signal_pair("alu_core_S", "REQ_CORE_FLAGS", alu_core_S, alu_core_S, alu_core_S);

        // All low test for core flags
        set_all_inputs(1'b0);
        apply_delay;
        check_output("alu_core_R", alu_core_R, 1'b0, "REQ_CORE_FLAGS");
        check_output("alu_core_V", alu_core_V, 1'b0, "REQ_CORE_FLAGS");
        check_output("alu_core_S", alu_core_S, 1'b0, "REQ_CORE_FLAGS");

        // All high test for core flags
        set_all_inputs(1'b1);
        apply_delay;
        check_output("alu_core_R", alu_core_R, 1'b1, "REQ_CORE_FLAGS");
        check_output("alu_core_V", alu_core_V, 1'b1, "REQ_CORE_FLAGS");
        check_output("alu_core_S", alu_core_S, 1'b1, "REQ_CORE_FLAGS");

        // Alternating pattern tests for core flags
        $display("Testing [REQ_CORE_FLAGS] alternating patterns...");
        set_all_inputs(1'b0);
        apply_delay;

        // Alternating 1: 101
        ctl_alu_core_R = 1'b1;
        ctl_alu_core_V = 1'b0;
        ctl_alu_core_S = 1'b1;
        apply_delay;
        check_output("alu_core_R", alu_core_R, 1'b1, "REQ_CORE_FLAGS");
        check_output("alu_core_V", alu_core_V, 1'b0, "REQ_CORE_FLAGS");
        check_output("alu_core_S", alu_core_S, 1'b1, "REQ_CORE_FLAGS");

        // Alternating 0: 010
        ctl_alu_core_R = 1'b0;
        ctl_alu_core_V = 1'b1;
        ctl_alu_core_S = 1'b0;
        apply_delay;
        check_output("alu_core_R", alu_core_R, 1'b0, "REQ_CORE_FLAGS");
        check_output("alu_core_V", alu_core_V, 1'b1, "REQ_CORE_FLAGS");
        check_output("alu_core_S", alu_core_S, 1'b0, "REQ_CORE_FLAGS");

        // ============================================
        // Corner case: Rapid toggling
        // ============================================
        $display("Testing rapid toggling...");
        repeat (5) begin
            ctl_alu_oe = 1'b1;
            #1;
            check_output("alu_oe", alu_oe, 1'b1, "REQ_OUTPUT_ENABLES");
            ctl_alu_oe = 1'b0;
            #1;
            check_output("alu_oe", alu_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
