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

    // Task to set all inputs to a given value
    task set_all_inputs;
        input val;
        begin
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
        end
    endtask

    // Task to check a single output against expected value
    task check_output;
        input actual;
        input expected;
        input [8*32-1:0] name;
        begin
            if (actual !== expected) begin
                $fatal(1, "FAIL: %s mismatch. Expected %b, got %b", name, expected, actual);
            end
        end
    endtask

    // Task to check all outputs against expected values
    task check_all_outputs;
        input exp_alu_oe;
        input exp_alu_shift_oe;
        input exp_alu_op2_oe;
        input exp_alu_res_oe;
        input exp_alu_op1_oe;
        input exp_alu_bs_oe;
        input exp_alu_op1_sel_bus;
        input exp_alu_op1_sel_low;
        input exp_alu_op1_sel_zero;
        input exp_alu_op2_sel_zero;
        input exp_alu_op2_sel_bus;
        input exp_alu_op2_sel_lq;
        input exp_alu_sel_op2_neg;
        input exp_alu_sel_op2_high;
        input exp_alu_core_R;
        input exp_alu_core_V;
        input exp_alu_core_S;
        begin
            #1; // Allow propagation delay
            check_output(alu_oe, exp_alu_oe, "alu_oe");
            check_output(alu_shift_oe, exp_alu_shift_oe, "alu_shift_oe");
            check_output(alu_op2_oe, exp_alu_op2_oe, "alu_op2_oe");
            check_output(alu_res_oe, exp_alu_res_oe, "alu_res_oe");
            check_output(alu_op1_oe, exp_alu_op1_oe, "alu_op1_oe");
            check_output(alu_bs_oe, exp_alu_bs_oe, "alu_bs_oe");
            check_output(alu_op1_sel_bus, exp_alu_op1_sel_bus, "alu_op1_sel_bus");
            check_output(alu_op1_sel_low, exp_alu_op1_sel_low, "alu_op1_sel_low");
            check_output(alu_op1_sel_zero, exp_alu_op1_sel_zero, "alu_op1_sel_zero");
            check_output(alu_op2_sel_zero, exp_alu_op2_sel_zero, "alu_op2_sel_zero");
            check_output(alu_op2_sel_bus, exp_alu_op2_sel_bus, "alu_op2_sel_bus");
            check_output(alu_op2_sel_lq, exp_alu_op2_sel_lq, "alu_op2_sel_lq");
            check_output(alu_sel_op2_neg, exp_alu_sel_op2_neg, "alu_sel_op2_neg");
            check_output(alu_sel_op2_high, exp_alu_sel_op2_high, "alu_sel_op2_high");
            check_output(alu_core_R, exp_alu_core_R, "alu_core_R");
            check_output(alu_core_V, exp_alu_core_V, "alu_core_V");
            check_output(alu_core_S, exp_alu_core_S, "alu_core_S");
        end
    endtask

    // Task to test a single input toggle
    task test_single_input_toggle;
        input [8*32-1:0] name;
        input toggle_val;
        begin
            // Test 0 -> 1
            set_all_inputs(1'b0);
            #1;
            check_output(alu_oe, 1'b0, name);
            // Set the specific input based on name
            case (name)
                "alu_oe": ctl_alu_oe = 1'b1;
                "alu_shift_oe": ctl_alu_shift_oe = 1'b1;
                "alu_op2_oe": ctl_alu_op2_oe = 1'b1;
                "alu_res_oe": ctl_alu_res_oe = 1'b1;
                "alu_op1_oe": ctl_alu_op1_oe = 1'b1;
                "alu_bs_oe": ctl_alu_bs_oe = 1'b1;
                "alu_op1_sel_bus": ctl_alu_op1_sel_bus = 1'b1;
                "alu_op1_sel_low": ctl_alu_op1_sel_low = 1'b1;
                "alu_op1_sel_zero": ctl_alu_op1_sel_zero = 1'b1;
                "alu_op2_sel_zero": ctl_alu_op2_sel_zero = 1'b1;
                "alu_op2_sel_bus": ctl_alu_op2_sel_bus = 1'b1;
                "alu_op2_sel_lq": ctl_alu_op2_sel_lq = 1'b1;
                "alu_sel_op2_neg": ctl_alu_sel_op2_neg = 1'b1;
                "alu_sel_op2_high": ctl_alu_sel_op2_high = 1'b1;
                "alu_core_R": ctl_alu_core_R = 1'b1;
                "alu_core_V": ctl_alu_core_V = 1'b1;
                "alu_core_S": ctl_alu_core_S = 1'b1;
            endcase
            #1;
            // Check the specific output
            case (name)
                "alu_oe": check_output(alu_oe, 1'b1, name);
                "alu_shift_oe": check_output(alu_shift_oe, 1'b1, name);
                "alu_op2_oe": check_output(alu_op2_oe, 1'b1, name);
                "alu_res_oe": check_output(alu_res_oe, 1'b1, name);
                "alu_op1_oe": check_output(alu_op1_oe, 1'b1, name);
                "alu_bs_oe": check_output(alu_bs_oe, 1'b1, name);
                "alu_op1_sel_bus": check_output(alu_op1_sel_bus, 1'b1, name);
                "alu_op1_sel_low": check_output(alu_op1_sel_low, 1'b1, name);
                "alu_op1_sel_zero": check_output(alu_op1_sel_zero, 1'b1, name);
                "alu_op2_sel_zero": check_output(alu_op2_sel_zero, 1'b1, name);
                "alu_op2_sel_bus": check_output(alu_op2_sel_bus, 1'b1, name);
                "alu_op2_sel_lq": check_output(alu_op2_sel_lq, 1'b1, name);
                "alu_sel_op2_neg": check_output(alu_sel_op2_neg, 1'b1, name);
                "alu_sel_op2_high": check_output(alu_sel_op2_high, 1'b1, name);
                "alu_core_R": check_output(alu_core_R, 1'b1, name);
                "alu_core_V": check_output(alu_core_V, 1'b1, name);
                "alu_core_S": check_output(alu_core_S, 1'b1, name);
            endcase
            // Test 1 -> 0
            case (name)
                "alu_oe": ctl_alu_oe = 1'b0;
                "alu_shift_oe": ctl_alu_shift_oe = 1'b0;
                "alu_op2_oe": ctl_alu_op2_oe = 1'b0;
                "alu_res_oe": ctl_alu_res_oe = 1'b0;
                "alu_op1_oe": ctl_alu_op1_oe = 1'b0;
                "alu_bs_oe": ctl_alu_bs_oe = 1'b0;
                "alu_op1_sel_bus": ctl_alu_op1_sel_bus = 1'b0;
                "alu_op1_sel_low": ctl_alu_op1_sel_low = 1'b0;
                "alu_op1_sel_zero": ctl_alu_op1_sel_zero = 1'b0;
                "alu_op2_sel_zero": ctl_alu_op2_sel_zero = 1'b0;
                "alu_op2_sel_bus": ctl_alu_op2_sel_bus = 1'b0;
                "alu_op2_sel_lq": ctl_alu_op2_sel_lq = 1'b0;
                "alu_sel_op2_neg": ctl_alu_sel_op2_neg = 1'b0;
                "alu_sel_op2_high": ctl_alu_sel_op2_high = 1'b0;
                "alu_core_R": ctl_alu_core_R = 1'b0;
                "alu_core_V": ctl_alu_core_V = 1'b0;
                "alu_core_S": ctl_alu_core_S = 1'b0;
            endcase
            #1;
            case (name)
                "alu_oe": check_output(alu_oe, 1'b0, name);
                "alu_shift_oe": check_output(alu_shift_oe, 1'b0, name);
                "alu_op2_oe": check_output(alu_op2_oe, 1'b0, name);
                "alu_res_oe": check_output(alu_res_oe, 1'b0, name);
                "alu_op1_oe": check_output(alu_op1_oe, 1'b0, name);
                "alu_bs_oe": check_output(alu_bs_oe, 1'b0, name);
                "alu_op1_sel_bus": check_output(alu_op1_sel_bus, 1'b0, name);
                "alu_op1_sel_low": check_output(alu_op1_sel_low, 1'b0, name);
                "alu_op1_sel_zero": check_output(alu_op1_sel_zero, 1'b0, name);
                "alu_op2_sel_zero": check_output(alu_op2_sel_zero, 1'b0, name);
                "alu_op2_sel_bus": check_output(alu_op2_sel_bus, 1'b0, name);
                "alu_op2_sel_lq": check_output(alu_op2_sel_lq, 1'b0, name);
                "alu_sel_op2_neg": check_output(alu_sel_op2_neg, 1'b0, name);
                "alu_sel_op2_high": check_output(alu_sel_op2_high, 1'b0, name);
                "alu_core_R": check_output(alu_core_R, 1'b0, name);
                "alu_core_V": check_output(alu_core_V, 1'b0, name);
                "alu_core_S": check_output(alu_core_S, 1'b0, name);
            endcase
            // Return to zero
            set_all_inputs(1'b0);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs to 0
        set_all_inputs(1'b0);
        #10;

        // Test 1: All zeros
        $display("Test 1: All inputs zero");
        check_all_outputs(0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);

        // Test 2: All ones
        $display("Test 2: All inputs one");
        set_all_inputs(1'b1);
        check_all_outputs(1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1);

        // Test 3: Individual input toggles
        $display("Test 3: Individual input toggles");
        set_all_inputs(1'b0);
        #1;

        test_single_input_toggle("alu_oe", 1'b0);
        test_single_input_toggle("alu_shift_oe", 1'b0);
        test_single_input_toggle("alu_op2_oe", 1'b0);
        test_single_input_toggle("alu_res_oe", 1'b0);
        test_single_input_toggle("alu_op1_oe", 1'b0);
        test_single_input_toggle("alu_bs_oe", 1'b0);
        test_single_input_toggle("alu_op1_sel_bus", 1'b0);
        test_single_input_toggle("alu_op1_sel_low", 1'b0);
        test_single_input_toggle("alu_op1_sel_zero", 1'b0);
        test_single_input_toggle("alu_op2_sel_zero", 1'b0);
        test_single_input_toggle("alu_op2_sel_bus", 1'b0);
        test_single_input_toggle("alu_op2_sel_lq", 1'b0);
        test_single_input_toggle("alu_sel_op2_neg", 1'b0);
        test_single_input_toggle("alu_sel_op2_high", 1'b0);
        test_single_input_toggle("alu_core_R", 1'b0);
        test_single_input_toggle("alu_core_V", 1'b0);
        test_single_input_toggle("alu_core_S", 1'b0);

        // Test 4: Walking ones pattern
        $display("Test 4: Walking ones pattern");
        for (int i = 0; i < 17; i++) begin
            set_all_inputs(1'b0);
            case (i)
                0: ctl_alu_oe = 1'b1;
                1: ctl_alu_shift_oe = 1'b1;
                2: ctl_alu_op2_oe = 1'b1;
                3: ctl_alu_res_oe = 1'b1;
                4: ctl_alu_op1_oe = 1'b1;
                5: ctl_alu_bs_oe = 1'b1;
                6: ctl_alu_op1_sel_bus = 1'b1;
                7: ctl_alu_op1_sel_low = 1'b1;
                8: ctl_alu_op1_sel_zero = 1'b1;
                9: ctl_alu_op2_sel_zero = 1'b1;
                10: ctl_alu_op2_sel_bus = 1'b1;
                11: ctl_alu_op2_sel_lq = 1'b1;
                12: ctl_alu_sel_op2_neg = 1'b1;
                13: ctl_alu_sel_op2_high = 1'b1;
                14: ctl_alu_core_R = 1'b1;
                15: ctl_alu_core_V = 1'b1;
                16: ctl_alu_core_S = 1'b1;
            endcase
            check_all_outputs(
                ctl_alu_oe,
                ctl_alu_shift_oe,
                ctl_alu_op2_oe,
                ctl_alu_res_oe,
                ctl_alu_op1_oe,
                ctl_alu_bs_oe,
                ctl_alu_op1_sel_bus,
                ctl_alu_op1_sel_low,
                ctl_alu_op1_sel_zero,
                ctl_alu_op2_sel_zero,
                ctl_alu_op2_sel_bus,
                ctl_alu_op2_sel_lq,
                ctl_alu_sel_op2_neg,
                ctl_alu_sel_op2_high,
                ctl_alu_core_R,
                ctl_alu_core_V,
                ctl_alu_core_S
            );
        end

        // Test 5: Walking zeros pattern
        $display("Test 5: Walking zeros pattern");
        for (int i = 0; i < 17; i++) begin
            set_all_inputs(1'b1);
            case (i)
                0: ctl_alu_oe = 1'b0;
                1: ctl_alu_shift_oe = 1'b0;
                2: ctl_alu_op2_oe = 1'b0;
                3: ctl_alu_res_oe = 1'b0;
                4: ctl_alu_op1_oe = 1'b0;
                5: ctl_alu_bs_oe = 1'b0;
                6: ctl_alu_op1_sel_bus = 1'b0;
                7: ctl_alu_op1_sel_low = 1'b0;
                8: ctl_alu_op1_sel_zero = 1'b0;
                9: ctl_alu_op2_sel_zero = 1'b0;
                10: ctl_alu_op2_sel_bus = 1'b0;
                11: ctl_alu_op2_sel_lq = 1'b0;
                12: ctl_alu_sel_op2_neg = 1'b0;
                13: ctl_alu_sel_op2_high = 1'b0;
                14: ctl_alu_core_R = 1'b0;
                15: ctl_alu_core_V = 1'b0;
                16: ctl_alu_core_S = 1'b0;
            endcase
            check_all_outputs(
                ctl_alu_oe,
                ctl_alu_shift_oe,
                ctl_alu_op2_oe,
                ctl_alu_res_oe,
                ctl_alu_op1_oe,
                ctl_alu_bs_oe,
                ctl_alu_op1_sel_bus,
                ctl_alu_op1_sel_low,
                ctl_alu_op1_sel_zero,
                ctl_alu_op2_sel_zero,
                ctl_alu_op2_sel_bus,
                ctl_alu_op2_sel_lq,
                ctl_alu_sel_op2_neg,
                ctl_alu_sel_op2_high,
                ctl_alu_core_R,
                ctl_alu_core_V,
                ctl_alu_core_S
            );
        end

        // Test 6: Check independence - toggle one while others are high
        $display("Test 6: Independence check (others high)");
        set_all_inputs(1'b1);
        ctl_alu_oe = 1'b0;
        #1;
        check_output(alu_oe, 1'b0, "alu_oe");
        check_output(alu_shift_oe, 1'b1, "alu_shift_oe");
        check_output(alu_op2_oe, 1'b1, "alu_op2_oe");
        check_output(alu_res_oe, 1'b1, "alu_res_oe");
        check_output(alu_op1_oe, 1'b1, "alu_op1_oe");
        check_output(alu_bs_oe, 1'b1, "alu_bs_oe");
        check_output(alu_op1_sel_bus, 1'b1, "alu_op1_sel_bus");
        check_output(alu_op1_sel_low, 1'b1, "alu_op1_sel_low");
        check_output(alu_op1_sel_zero, 1'b1, "alu_op1_sel_zero");
        check_output(alu_op2_sel_zero, 1'b1, "alu_op2_sel_zero");
        check_output(alu_op2_sel_bus, 1'b1, "alu_op2_sel_bus");
        check_output(alu_op2_sel_lq, 1'b1, "alu_op2_sel_lq");
        check_output(alu_sel_op2_neg, 1'b1, "alu_sel_op2_neg");
        check_output(alu_sel_op2_high, 1'b1, "alu_sel_op2_high");
        check_output(alu_core_R, 1'b1, "alu_core_R");
        check_output(alu_core_V, 1'b1, "alu_core_V");
        check_output(alu_core_S, 1'b1, "alu_core_S");

        // Test 7: Check independence - toggle one while others are low
        $display("Test 7: Independence check (others low)");
        set_all_inputs(1'b0);
        ctl_alu_shift_oe = 1'b1;
        #1;
        check_output(alu_oe, 1'b0, "alu_oe");
        check_output(alu_shift_oe, 1'b1, "alu_shift_oe");
        check_output(alu_op2_oe, 1'b0, "alu_op2_oe");
        check_output(alu_res_oe, 1'b0, "alu_res_oe");
        check_output(alu_op1_oe, 1'b0, "alu_op1_oe");
        check_output(alu_bs_oe, 1'b0, "alu_bs_oe");
        check_output(alu_op1_sel_bus, 1'b0, "alu_op1_sel_bus");
        check_output(alu_op1_sel_low, 1'b0, "alu_op1_sel_low");
        check_output(alu_op1_sel_zero, 1'b0, "alu_op1_sel_zero");
        check_output(alu_op2_sel_zero, 1'b0, "alu_op2_sel_zero");
        check_output(alu_op2_sel_bus, 1'b0, "alu_op2_sel_bus");
        check_output(alu_op2_sel_lq, 1'b0, "alu_op2_sel_lq");
        check_output(alu_sel_op2_neg, 1'b0, "alu_sel_op2_neg");
        check_output(alu_sel_op2_high, 1'b0, "alu_sel_op2_high");
        check_output(alu_core_R, 1'b0, "alu_core_R");
        check_output(alu_core_V, 1'b0, "alu_core_V");
        check_output(alu_core_S, 1'b0, "alu_core_S");

        // Test 8: Random pattern
        $display("Test 8: Random pattern");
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
        check_all_outputs(
            ctl_alu_oe,
            ctl_alu_shift_oe,
            ctl_alu_op2_oe,
            ctl_alu_res_oe,
            ctl_alu_op1_oe,
            ctl_alu_bs_oe,
            ctl_alu_op1_sel_bus,
            ctl_alu_op1_sel_low,
            ctl_alu_op1_sel_zero,
            ctl_alu_op2_sel_zero,
            ctl_alu_op2_sel_bus,
            ctl_alu_op2_sel_lq,
            ctl_alu_sel_op2_neg,
            ctl_alu_sel_op2_high,
            ctl_alu_core_R,
            ctl_alu_core_V,
            ctl_alu_core_S
        );

        // Test 9: Complementary random pattern
        $display("Test 9: Complementary random pattern");
        ctl_alu_oe = 1'b0;
        ctl_alu_shift_oe = 1'b1;
        ctl_alu_op2_oe = 1'b0;
        ctl_alu_res_oe = 1'b1;
        ctl_alu_op1_oe = 1'b0;
        ctl_alu_bs_oe = 1'b1;
        ctl_alu_op1_sel_bus = 1'b0;
        ctl_alu_op1_sel_low = 1'b1;
        ctl_alu_op1_sel_zero = 1'b0;
        ctl_alu_op2_sel_zero = 1'b1;
        ctl_alu_op2_sel_bus = 1'b0;
        ctl_alu_op2_sel_lq = 1'b1;
        ctl_alu_sel_op2_neg = 1'b0;
        ctl_alu_sel_op2_high = 1'b1;
        ctl_alu_core_R = 1'b0;
        ctl_alu_core_V = 1'b1;
        ctl_alu_core_S = 1'b0;
        check_all_outputs(
            ctl_alu_oe,
            ctl_alu_shift_oe,
            ctl_alu_op2_oe,
            ctl_alu_res_oe,
            ctl_alu_op1_oe,
            ctl_alu_bs_oe,
            ctl_alu_op1_sel_bus,
            ctl_alu_op1_sel_low,
            ctl_alu_op1_sel_zero,
            ctl_alu_op2_sel_zero,
            ctl_alu_op2_sel_bus,
            ctl_alu_op2_sel_lq,
            ctl_alu_sel_op2_neg,
            ctl_alu_sel_op2_high,
            ctl_alu_core_R,
            ctl_alu_core_V,
            ctl_alu_core_S
        );

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
