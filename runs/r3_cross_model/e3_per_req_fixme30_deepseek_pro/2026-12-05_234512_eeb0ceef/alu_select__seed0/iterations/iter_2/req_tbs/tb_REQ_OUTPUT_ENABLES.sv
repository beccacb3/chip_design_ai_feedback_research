module tb_REQ_OUTPUT_ENABLES;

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

    // Instantiate DUT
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
    task check_output(input logic actual, input logic expected, input integer sig_id);
        #1; // Allow for propagation delay
        if (actual !== expected) begin
            case (sig_id)
                0: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_oe mismatch: expected %b, got %b", expected, actual);
                1: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_shift_oe mismatch: expected %b, got %b", expected, actual);
                2: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_op2_oe mismatch: expected %b, got %b", expected, actual);
                3: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_res_oe mismatch: expected %b, got %b", expected, actual);
                4: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_op1_oe mismatch: expected %b, got %b", expected, actual);
                5: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_bs_oe mismatch: expected %b, got %b", expected, actual);
                6: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_op1_sel_bus mismatch: expected %b, got %b", expected, actual);
                7: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_op1_sel_low mismatch: expected %b, got %b", expected, actual);
                8: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_op1_sel_zero mismatch: expected %b, got %b", expected, actual);
                9: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_op2_sel_zero mismatch: expected %b, got %b", expected, actual);
                10: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_op2_sel_bus mismatch: expected %b, got %b", expected, actual);
                11: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_op2_sel_lq mismatch: expected %b, got %b", expected, actual);
                12: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_sel_op2_neg mismatch: expected %b, got %b", expected, actual);
                13: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_sel_op2_high mismatch: expected %b, got %b", expected, actual);
                14: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_core_R mismatch: expected %b, got %b", expected, actual);
                15: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_core_V mismatch: expected %b, got %b", expected, actual);
                16: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal alu_core_S mismatch: expected %b, got %b", expected, actual);
                default: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Unknown signal id %0d", sig_id);
            endcase
        end
    endtask

    // Task to check all output enable signals
    task check_output_enables(
        input logic exp_alu_oe,
        input logic exp_alu_shift_oe,
        input logic exp_alu_op2_oe,
        input logic exp_alu_res_oe,
        input logic exp_alu_op1_oe,
        input logic exp_alu_bs_oe
    );
        check_output(alu_oe, exp_alu_oe, 0);
        check_output(alu_shift_oe, exp_alu_shift_oe, 1);
        check_output(alu_op2_oe, exp_alu_op2_oe, 2);
        check_output(alu_res_oe, exp_alu_res_oe, 3);
        check_output(alu_op1_oe, exp_alu_op1_oe, 4);
        check_output(alu_bs_oe, exp_alu_bs_oe, 5);
    endtask

    // Task to check all other outputs (non-enable) are at expected value
    task check_other_outputs(input logic exp_val);
        check_output(alu_op1_sel_bus, exp_val, 6);
        check_output(alu_op1_sel_low, exp_val, 7);
        check_output(alu_op1_sel_zero, exp_val, 8);
        check_output(alu_op2_sel_zero, exp_val, 9);
        check_output(alu_op2_sel_bus, exp_val, 10);
        check_output(alu_op2_sel_lq, exp_val, 11);
        check_output(alu_sel_op2_neg, exp_val, 12);
        check_output(alu_sel_op2_high, exp_val, 13);
        check_output(alu_core_R, exp_val, 14);
        check_output(alu_core_V, exp_val, 15);
        check_output(alu_core_S, exp_val, 16);
    endtask

    // Task to apply a single enable signal high and check
    task test_single_enable_high(
        input integer sig_id,
        input logic exp_alu_oe,
        input logic exp_alu_shift_oe,
        input logic exp_alu_op2_oe,
        input logic exp_alu_res_oe,
        input logic exp_alu_op1_oe,
        input logic exp_alu_bs_oe
    );
        // Set all inputs to 0
        set_all_inputs(1'b0);
        // Drive the specific signal high based on sig_id
        case (sig_id)
            0: ctl_alu_oe = 1'b1;
            1: ctl_alu_shift_oe = 1'b1;
            2: ctl_alu_op2_oe = 1'b1;
            3: ctl_alu_res_oe = 1'b1;
            4: ctl_alu_op1_oe = 1'b1;
            5: ctl_alu_bs_oe = 1'b1;
            default: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Unknown signal id %0d in test_single_enable_high", sig_id);
        endcase
        #1;
        check_output_enables(exp_alu_oe, exp_alu_shift_oe, exp_alu_op2_oe,
                             exp_alu_res_oe, exp_alu_op1_oe, exp_alu_bs_oe);
        check_other_outputs(1'b0);
    endtask

    // Task to apply a single enable signal low (others high) and check
    task test_single_enable_low(
        input integer sig_id,
        input logic exp_alu_oe,
        input logic exp_alu_shift_oe,
        input logic exp_alu_op2_oe,
        input logic exp_alu_res_oe,
        input logic exp_alu_op1_oe,
        input logic exp_alu_bs_oe
    );
        // Set all inputs to 1
        set_all_inputs(1'b1);
        // Drive the specific signal low based on sig_id
        case (sig_id)
            0: ctl_alu_oe = 1'b0;
            1: ctl_alu_shift_oe = 1'b0;
            2: ctl_alu_op2_oe = 1'b0;
            3: ctl_alu_res_oe = 1'b0;
            4: ctl_alu_op1_oe = 1'b0;
            5: ctl_alu_bs_oe = 1'b0;
            default: $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Unknown signal id %0d in test_single_enable_low", sig_id);
        endcase
        #1;
        check_output_enables(exp_alu_oe, exp_alu_shift_oe, exp_alu_op2_oe,
                             exp_alu_res_oe, exp_alu_op1_oe, exp_alu_bs_oe);
        check_other_outputs(1'b1);
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs to 0
        set_all_inputs(1'b0);
        #10;

        // Test: all_low
        $display("Test: all_low");
        set_all_inputs(1'b0);
        #1;
        check_output_enables(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        check_other_outputs(1'b0);

        // Test: all_high
        $display("Test: all_high");
        set_all_inputs(1'b1);
        #1;
        check_output_enables(1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1);
        check_other_outputs(1'b1);

        // Test: alu_oe_1 (single high)
        $display("Test: alu_oe_1");
        test_single_enable_high(0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test: alu_oe_0 (single low)
        $display("Test: alu_oe_0");
        test_single_enable_low(0, 1'b0, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1);

        // Test: alu_shift_oe_1
        $display("Test: alu_shift_oe_1");
        test_single_enable_high(1, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test: alu_shift_oe_0
        $display("Test: alu_shift_oe_0");
        test_single_enable_low(1, 1'b1, 1'b0, 1'b1, 1'b1, 1'b1, 1'b1);

        // Test: alu_op2_oe_1
        $display("Test: alu_op2_oe_1");
        test_single_enable_high(2, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0);

        // Test: alu_op2_oe_0
        $display("Test: alu_op2_oe_0");
        test_single_enable_low(2, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1, 1'b1);

        // Test: alu_res_oe_1
        $display("Test: alu_res_oe_1");
        test_single_enable_high(3, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0);

        // Test: alu_res_oe_0
        $display("Test: alu_res_oe_0");
        test_single_enable_low(3, 1'b1, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1);

        // Test: alu_op1_oe_1
        $display("Test: alu_op1_oe_1");
        test_single_enable_high(4, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0);

        // Test: alu_op1_oe_0
        $display("Test: alu_op1_oe_0");
        test_single_enable_low(4, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0, 1'b1);

        // Test: alu_bs_oe_1
        $display("Test: alu_bs_oe_1");
        test_single_enable_high(5, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        // Test: alu_bs_oe_0
        $display("Test: alu_bs_oe_0");
        test_single_enable_low(5, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0);

        // Test: alternating_0 (checkerboard pattern starting with 0)
        $display("Test: alternating_0");
        ctl_alu_oe = 1'b0;
        ctl_alu_shift_oe = 1'b1;
        ctl_alu_op2_oe = 1'b0;
        ctl_alu_res_oe = 1'b1;
        ctl_alu_op1_oe = 1'b0;
        ctl_alu_bs_oe = 1'b1;
        // Set other inputs to 0
        ctl_alu_op1_sel_bus = 1'b0;
        ctl_alu_op1_sel_low = 1'b0;
        ctl_alu_op1_sel_zero = 1'b0;
        ctl_alu_op2_sel_zero = 1'b0;
        ctl_alu_op2_sel_bus = 1'b0;
        ctl_alu_op2_sel_lq = 1'b0;
        ctl_alu_sel_op2_neg = 1'b0;
        ctl_alu_sel_op2_high = 1'b0;
        ctl_alu_core_R = 1'b0;
        ctl_alu_core_V = 1'b0;
        ctl_alu_core_S = 1'b0;
        #1;
        check_output_enables(1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1);
        check_other_outputs(1'b0);

        // Test: alternating_1 (checkerboard pattern starting with 1)
        $display("Test: alternating_1");
        ctl_alu_oe = 1'b1;
        ctl_alu_shift_oe = 1'b0;
        ctl_alu_op2_oe = 1'b1;
        ctl_alu_res_oe = 1'b0;
        ctl_alu_op1_oe = 1'b1;
        ctl_alu_bs_oe = 1'b0;
        // Set other inputs to 1
        ctl_alu_op1_sel_bus = 1'b1;
        ctl_alu_op1_sel_low = 1'b1;
        ctl_alu_op1_sel_zero = 1'b1;
        ctl_alu_op2_sel_zero = 1'b1;
        ctl_alu_op2_sel_bus = 1'b1;
        ctl_alu_op2_sel_lq = 1'b1;
        ctl_alu_sel_op2_neg = 1'b1;
        ctl_alu_sel_op2_high = 1'b1;
        ctl_alu_core_R = 1'b1;
        ctl_alu_core_V = 1'b1;
        ctl_alu_core_S = 1'b1;
        #1;
        check_output_enables(1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0);
        check_other_outputs(1'b1);

        // All tests passed
        $display("PASS: [REQ_OUTPUT_ENABLES]");
        $finish;
    end

endmodule
