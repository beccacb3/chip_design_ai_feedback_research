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
    task test_signal_pair(
        input string signal_name,
        input string req_id,
        ref logic input_sig,
        ref wire output_sig
    );
        // Test with 0
        input_sig = 1'b0;
        apply_delay;
        check_output(signal_name, output_sig, 1'b0, req_id);

        // Test with 1
        input_sig = 1'b1;
        apply_delay;
        check_output(signal_name, output_sig, 1'b1, req_id);

        // Return to 0
        input_sig = 1'b0;
        apply_delay;
        check_output(signal_name, output_sig, 1'b0, req_id);
    endtask

    // Task to test alternating pattern for a group of signals
    task test_alternating_group(
        input string req_id,
        ref logic [5:0] oe_inputs,
        ref wire [5:0] oe_outputs,
        input string oe_names [6],
        ref logic [9:0] sel_inputs,
        ref wire [9:0] sel_outputs,
        input string sel_names [10],
        ref logic [2:0] core_inputs,
        ref wire [2:0] core_outputs,
        input string core_names [3]
    );
        integer i;
        // Set all to 0 first
        oe_inputs = 6'b000000;
        sel_inputs = 10'b0000000000;
        core_inputs = 3'b000;
        apply_delay;

        // Test alternating pattern: 101010...
        oe_inputs = 6'b101010;
        sel_inputs = 10'b1010101010;
        core_inputs = 3'b101;
        apply_delay;

        // Check each bit
        for (i = 0; i < 6; i = i + 1) begin
            check_output(oe_names[i], oe_outputs[i], oe_inputs[i], req_id);
        end
        for (i = 0; i < 10; i = i + 1) begin
            check_output(sel_names[i], sel_outputs[i], sel_inputs[i], req_id);
        end
        for (i = 0; i < 3; i = i + 1) begin
            check_output(core_names[i], core_outputs[i], core_inputs[i], req_id);
        end

        // Test alternating pattern: 010101...
        oe_inputs = 6'b010101;
        sel_inputs = 10'b0101010101;
        core_inputs = 3'b010;
        apply_delay;

        for (i = 0; i < 6; i = i + 1) begin
            check_output(oe_names[i], oe_outputs[i], oe_inputs[i], req_id);
        end
        for (i = 0; i < 10; i = i + 1) begin
            check_output(sel_names[i], sel_outputs[i], sel_inputs[i], req_id);
        end
        for (i = 0; i < 3; i = i + 1) begin
            check_output(core_names[i], core_outputs[i], core_inputs[i], req_id);
        end
    endtask

    // Main test sequence
    initial begin
        // Signal name arrays for alternating tests
        string oe_names [6];
        string sel_names [10];
        string core_names [3];

        oe_names[0] = "alu_oe";
        oe_names[1] = "alu_shift_oe";
        oe_names[2] = "alu_op2_oe";
        oe_names[3] = "alu_res_oe";
        oe_names[4] = "alu_op1_oe";
        oe_names[5] = "alu_bs_oe";

        sel_names[0] = "alu_op1_sel_bus";
        sel_names[1] = "alu_op1_sel_low";
        sel_names[2] = "alu_op1_sel_zero";
        sel_names[3] = "alu_op2_sel_zero";
        sel_names[4] = "alu_op2_sel_bus";
        sel_names[5] = "alu_op2_sel_lq";
        sel_names[6] = "alu_sel_op2_neg";
        sel_names[7] = "alu_sel_op2_high";
        sel_names[8] = "alu_core_R";
        sel_names[9] = "alu_core_V";

        core_names[0] = "alu_core_R";
        core_names[1] = "alu_core_V";
        core_names[2] = "alu_core_S";

        // Initialize all inputs to 0
        set_all_inputs(1'b0);
        apply_delay;

        // ============================================
        // [REQ_OUTPUT_ENABLES] Tests
        // ============================================
        $display("Testing [REQ_OUTPUT_ENABLES]...");

        // Individual signal tests
        test_signal_pair("alu_oe", "REQ_OUTPUT_ENABLES", ctl_alu_oe, alu_oe);
        test_signal_pair("alu_shift_oe", "REQ_OUTPUT_ENABLES", ctl_alu_shift_oe, alu_shift_oe);
        test_signal_pair("alu_op2_oe", "REQ_OUTPUT_ENABLES", ctl_alu_op2_oe, alu_op2_oe);
        test_signal_pair("alu_res_oe", "REQ_OUTPUT_ENABLES", ctl_alu_res_oe, alu_res_oe);
        test_signal_pair("alu_op1_oe", "REQ_OUTPUT_ENABLES", ctl_alu_op1_oe, alu_op1_oe);
        test_signal_pair("alu_bs_oe", "REQ_OUTPUT_ENABLES", ctl_alu_bs_oe, alu_bs_oe);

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

        // ============================================
        // [REQ_OPERAND_SELECTS] Tests
        // ============================================
        $display("Testing [REQ_OPERAND_SELECTS]...");

        // Reset all to 0
        set_all_inputs(1'b0);
        apply_delay;

        // Individual signal tests
        test_signal_pair("alu_op1_sel_bus", "REQ_OPERAND_SELECTS", ctl_alu_op1_sel_bus, alu_op1_sel_bus);
        test_signal_pair("alu_op1_sel_low", "REQ_OPERAND_SELECTS", ctl_alu_op1_sel_low, alu_op1_sel_low);
        test_signal_pair("alu_op1_sel_zero", "REQ_OPERAND_SELECTS", ctl_alu_op1_sel_zero, alu_op1_sel_zero);
        test_signal_pair("alu_op2_sel_zero", "REQ_OPERAND_SELECTS", ctl_alu_op2_sel_zero, alu_op2_sel_zero);
        test_signal_pair("alu_op2_sel_bus", "REQ_OPERAND_SELECTS", ctl_alu_op2_sel_bus, alu_op2_sel_bus);
        test_signal_pair("alu_op2_sel_lq", "REQ_OPERAND_SELECTS", ctl_alu_op2_sel_lq, alu_op2_sel_lq);
        test_signal_pair("alu_sel_op2_neg", "REQ_OPERAND_SELECTS", ctl_alu_sel_op2_neg, alu_sel_op2_neg);
        test_signal_pair("alu_sel_op2_high", "REQ_OPERAND_SELECTS", ctl_alu_sel_op2_high, alu_sel_op2_high);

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

        // ============================================
        // [REQ_CORE_FLAGS] Tests
        // ============================================
        $display("Testing [REQ_CORE_FLAGS]...");

        // Reset all to 0
        set_all_inputs(1'b0);
        apply_delay;

        // Individual signal tests
        test_signal_pair("alu_core_R", "REQ_CORE_FLAGS", ctl_alu_core_R, alu_core_R);
        test_signal_pair("alu_core_V", "REQ_CORE_FLAGS", ctl_alu_core_V, alu_core_V);
        test_signal_pair("alu_core_S", "REQ_CORE_FLAGS", ctl_alu_core_S, alu_core_S);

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

        // ============================================
        // Alternating pattern tests for all groups
        // ============================================
        $display("Testing alternating patterns...");

        // Reset all to 0
        set_all_inputs(1'b0);
        apply_delay;

        // Test alternating patterns for output enables
        begin
            logic [5:0] oe_in;
            wire [5:0] oe_out;
            assign oe_in = {ctl_alu_bs_oe, ctl_alu_op1_oe, ctl_alu_res_oe, ctl_alu_op2_oe, ctl_alu_shift_oe, ctl_alu_oe};
            assign oe_out = {alu_bs_oe, alu_op1_oe, alu_res_oe, alu_op2_oe, alu_shift_oe, alu_oe};

            // Alternating 1
            oe_in = 6'b101010;
            apply_delay;
            check_output("alu_oe", alu_oe, 1'b0, "REQ_OUTPUT_ENABLES");
            check_output("alu_shift_oe", alu_shift_oe, 1'b1, "REQ_OUTPUT_ENABLES");
            check_output("alu_op2_oe", alu_op2_oe, 1'b0, "REQ_OUTPUT_ENABLES");
            check_output("alu_res_oe", alu_res_oe, 1'b1, "REQ_OUTPUT_ENABLES");
            check_output("alu_op1_oe", alu_op1_oe, 1'b0, "REQ_OUTPUT_ENABLES");
            check_output("alu_bs_oe", alu_bs_oe, 1'b1, "REQ_OUTPUT_ENABLES");

            // Alternating 0
            oe_in = 6'b010101;
            apply_delay;
            check_output("alu_oe", alu_oe, 1'b1, "REQ_OUTPUT_ENABLES");
            check_output("alu_shift_oe", alu_shift_oe, 1'b0, "REQ_OUTPUT_ENABLES");
            check_output("alu_op2_oe", alu_op2_oe, 1'b1, "REQ_OUTPUT_ENABLES");
            check_output("alu_res_oe", alu_res_oe, 1'b0, "REQ_OUTPUT_ENABLES");
            check_output("alu_op1_oe", alu_op1_oe, 1'b1, "REQ_OUTPUT_ENABLES");
            check_output("alu_bs_oe", alu_bs_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        end

        // Test alternating patterns for operand selects
        begin
            // Alternating 1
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

            // Alternating 0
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
        end

        // Test alternating patterns for core flags
        begin
            // Alternating 1
            ctl_alu_core_R = 1'b1;
            ctl_alu_core_V = 1'b0;
            ctl_alu_core_S = 1'b1;
            apply_delay;
            check_output("alu_core_R", alu_core_R, 1'b1, "REQ_CORE_FLAGS");
            check_output("alu_core_V", alu_core_V, 1'b0, "REQ_CORE_FLAGS");
            check_output("alu_core_S", alu_core_S, 1'b1, "REQ_CORE_FLAGS");

            // Alternating 0
            ctl_alu_core_R = 1'b0;
            ctl_alu_core_V = 1'b1;
            ctl_alu_core_S = 1'b0;
            apply_delay;
            check_output("alu_core_R", alu_core_R, 1'b0, "REQ_CORE_FLAGS");
            check_output("alu_core_V", alu_core_V, 1'b1, "REQ_CORE_FLAGS");
            check_output("alu_core_S", alu_core_S, 1'b0, "REQ_CORE_FLAGS");
        end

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
