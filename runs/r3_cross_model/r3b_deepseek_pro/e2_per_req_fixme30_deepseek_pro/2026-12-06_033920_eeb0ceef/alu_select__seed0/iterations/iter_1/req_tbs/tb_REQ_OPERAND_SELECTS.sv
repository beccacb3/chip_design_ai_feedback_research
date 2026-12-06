module tb_REQ_OPERAND_SELECTS;

    // DUT inputs (reg) and outputs (wire)
    reg  ctl_alu_oe;
    reg  ctl_alu_shift_oe;
    reg  ctl_alu_op2_oe;
    reg  ctl_alu_res_oe;
    reg  ctl_alu_op1_oe;
    reg  ctl_alu_bs_oe;
    reg  ctl_alu_op1_sel_bus;
    reg  ctl_alu_op1_sel_low;
    reg  ctl_alu_op1_sel_zero;
    reg  ctl_alu_op2_sel_zero;
    reg  ctl_alu_op2_sel_bus;
    reg  ctl_alu_op2_sel_lq;
    reg  ctl_alu_sel_op2_neg;
    reg  ctl_alu_sel_op2_high;
    reg  ctl_alu_core_R;
    reg  ctl_alu_core_V;
    reg  ctl_alu_core_S;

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

    // Task to set all inputs to a given value (0 or 1)
    task set_all_inputs(input logic val);
        ctl_alu_oe           = val;
        ctl_alu_shift_oe     = val;
        ctl_alu_op2_oe       = val;
        ctl_alu_res_oe       = val;
        ctl_alu_op1_oe       = val;
        ctl_alu_bs_oe        = val;
        ctl_alu_op1_sel_bus  = val;
        ctl_alu_op1_sel_low  = val;
        ctl_alu_op1_sel_zero = val;
        ctl_alu_op2_sel_zero = val;
        ctl_alu_op2_sel_bus  = val;
        ctl_alu_op2_sel_lq   = val;
        ctl_alu_sel_op2_neg  = val;
        ctl_alu_sel_op2_high = val;
        ctl_alu_core_R       = val;
        ctl_alu_core_V       = val;
        ctl_alu_core_S       = val;
    endtask

    // Task to check a single output against expected value
    task check_output(input string name, input logic actual, input logic expected);
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s mismatch: expected %b, got %b", name, expected, actual);
        end
    endtask

    // Task to check all operand-related outputs
    task check_operand_outputs(
        input logic exp_op1_sel_bus,
        input logic exp_op1_sel_low,
        input logic exp_op1_sel_zero,
        input logic exp_op2_sel_zero,
        input logic exp_op2_sel_bus,
        input logic exp_op2_sel_lq,
        input logic exp_sel_op2_neg,
        input logic exp_sel_op2_high
    );
        #1; // Allow propagation delay
        check_output("alu_op1_sel_bus",  alu_op1_sel_bus,  exp_op1_sel_bus);
        check_output("alu_op1_sel_low",  alu_op1_sel_low,  exp_op1_sel_low);
        check_output("alu_op1_sel_zero", alu_op1_sel_zero, exp_op1_sel_zero);
        check_output("alu_op2_sel_zero", alu_op2_sel_zero, exp_op2_sel_zero);
        check_output("alu_op2_sel_bus",  alu_op2_sel_bus,  exp_op2_sel_bus);
        check_output("alu_op2_sel_lq",   alu_op2_sel_lq,   exp_op2_sel_lq);
        check_output("alu_sel_op2_neg",  alu_sel_op2_neg,  exp_sel_op2_neg);
        check_output("alu_sel_op2_high", alu_sel_op2_high, exp_sel_op2_high);
    endtask

    // Task to test a single operand signal (0 and 1) without ref ports
    task test_single_operand_signal(input string signal_name);
        // Test with value 0
        set_all_inputs(1'b1);
        #1;
        case (signal_name)
            "alu_op1_sel_bus":  ctl_alu_op1_sel_bus  = 1'b0;
            "alu_op1_sel_low":  ctl_alu_op1_sel_low  = 1'b0;
            "alu_op1_sel_zero": ctl_alu_op1_sel_zero = 1'b0;
            "alu_op2_sel_zero": ctl_alu_op2_sel_zero = 1'b0;
            "alu_op2_sel_bus":  ctl_alu_op2_sel_bus  = 1'b0;
            "alu_op2_sel_lq":   ctl_alu_op2_sel_lq   = 1'b0;
            "alu_sel_op2_neg":  ctl_alu_sel_op2_neg  = 1'b0;
            "alu_sel_op2_high": ctl_alu_sel_op2_high = 1'b0;
            default: $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] Unknown signal name: %s", signal_name);
        endcase
        #1;
        case (signal_name)
            "alu_op1_sel_bus":  check_output(signal_name, alu_op1_sel_bus,  1'b0);
            "alu_op1_sel_low":  check_output(signal_name, alu_op1_sel_low,  1'b0);
            "alu_op1_sel_zero": check_output(signal_name, alu_op1_sel_zero, 1'b0);
            "alu_op2_sel_zero": check_output(signal_name, alu_op2_sel_zero, 1'b0);
            "alu_op2_sel_bus":  check_output(signal_name, alu_op2_sel_bus,  1'b0);
            "alu_op2_sel_lq":   check_output(signal_name, alu_op2_sel_lq,   1'b0);
            "alu_sel_op2_neg":  check_output(signal_name, alu_sel_op2_neg,  1'b0);
            "alu_sel_op2_high": check_output(signal_name, alu_sel_op2_high, 1'b0);
        endcase

        // Test with value 1
        set_all_inputs(1'b0);
        #1;
        case (signal_name)
            "alu_op1_sel_bus":  ctl_alu_op1_sel_bus  = 1'b1;
            "alu_op1_sel_low":  ctl_alu_op1_sel_low  = 1'b1;
            "alu_op1_sel_zero": ctl_alu_op1_sel_zero = 1'b1;
            "alu_op2_sel_zero": ctl_alu_op2_sel_zero = 1'b1;
            "alu_op2_sel_bus":  ctl_alu_op2_sel_bus  = 1'b1;
            "alu_op2_sel_lq":   ctl_alu_op2_sel_lq   = 1'b1;
            "alu_sel_op2_neg":  ctl_alu_sel_op2_neg  = 1'b1;
            "alu_sel_op2_high": ctl_alu_sel_op2_high = 1'b1;
            default: $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] Unknown signal name: %s", signal_name);
        endcase
        #1;
        case (signal_name)
            "alu_op1_sel_bus":  check_output(signal_name, alu_op1_sel_bus,  1'b1);
            "alu_op1_sel_low":  check_output(signal_name, alu_op1_sel_low,  1'b1);
            "alu_op1_sel_zero": check_output(signal_name, alu_op1_sel_zero, 1'b1);
            "alu_op2_sel_zero": check_output(signal_name, alu_op2_sel_zero, 1'b1);
            "alu_op2_sel_bus":  check_output(signal_name, alu_op2_sel_bus,  1'b1);
            "alu_op2_sel_lq":   check_output(signal_name, alu_op2_sel_lq,   1'b1);
            "alu_sel_op2_neg":  check_output(signal_name, alu_sel_op2_neg,  1'b1);
            "alu_sel_op2_high": check_output(signal_name, alu_sel_op2_high, 1'b1);
        endcase
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs to 0
        set_all_inputs(1'b0);
        #10;

        // ------------------------------------------------------------
        // Scenario: alu_op1_sel_bus_0 and alu_op1_sel_bus_1
        // ------------------------------------------------------------
        test_single_operand_signal("alu_op1_sel_bus");

        // ------------------------------------------------------------
        // Scenario: alu_op1_sel_low_0 and alu_op1_sel_low_1
        // ------------------------------------------------------------
        test_single_operand_signal("alu_op1_sel_low");

        // ------------------------------------------------------------
        // Scenario: alu_op1_sel_zero_0 and alu_op1_sel_zero_1
        // ------------------------------------------------------------
        test_single_operand_signal("alu_op1_sel_zero");

        // ------------------------------------------------------------
        // Scenario: alu_op2_sel_zero_0 and alu_op2_sel_zero_1
        // ------------------------------------------------------------
        test_single_operand_signal("alu_op2_sel_zero");

        // ------------------------------------------------------------
        // Scenario: alu_op2_sel_bus_0 and alu_op2_sel_bus_1
        // ------------------------------------------------------------
        test_single_operand_signal("alu_op2_sel_bus");

        // ------------------------------------------------------------
        // Scenario: alu_op2_sel_lq_0 and alu_op2_sel_lq_1
        // ------------------------------------------------------------
        test_single_operand_signal("alu_op2_sel_lq");

        // ------------------------------------------------------------
        // Scenario: alu_sel_op2_neg_0 and alu_sel_op2_neg_1
        // ------------------------------------------------------------
        test_single_operand_signal("alu_sel_op2_neg");

        // ------------------------------------------------------------
        // Scenario: alu_sel_op2_high_0 and alu_sel_op2_high_1
        // ------------------------------------------------------------
        test_single_operand_signal("alu_sel_op2_high");

        // ------------------------------------------------------------
        // Scenario: all_low
        // ------------------------------------------------------------
        set_all_inputs(1'b0);
        #1;
        check_operand_outputs(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // ------------------------------------------------------------
        // Scenario: all_high
        // ------------------------------------------------------------
        set_all_inputs(1'b1);
        #1;
        check_operand_outputs(1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1);

        // ------------------------------------------------------------
        // Scenario: alternating_0
        // Pattern: operand signals = 0, others = 1
        // ------------------------------------------------------------
        set_all_inputs(1'b1);
        ctl_alu_op1_sel_bus  = 1'b0;
        ctl_alu_op1_sel_low  = 1'b0;
        ctl_alu_op1_sel_zero = 1'b0;
        ctl_alu_op2_sel_zero = 1'b0;
        ctl_alu_op2_sel_bus  = 1'b0;
        ctl_alu_op2_sel_lq   = 1'b0;
        ctl_alu_sel_op2_neg  = 1'b0;
        ctl_alu_sel_op2_high = 1'b0;
        #1;
        check_operand_outputs(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // ------------------------------------------------------------
        // Scenario: alternating_1
        // Pattern: operand signals = 1, others = 0
        // ------------------------------------------------------------
        set_all_inputs(1'b0);
        ctl_alu_op1_sel_bus  = 1'b1;
        ctl_alu_op1_sel_low  = 1'b1;
        ctl_alu_op1_sel_zero = 1'b1;
        ctl_alu_op2_sel_zero = 1'b1;
        ctl_alu_op2_sel_bus  = 1'b1;
        ctl_alu_op2_sel_lq   = 1'b1;
        ctl_alu_sel_op2_neg  = 1'b1;
        ctl_alu_sel_op2_high = 1'b1;
        #1;
        check_operand_outputs(1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1);

        // All checks passed
        $display("PASS: [REQ_OPERAND_SELECTS]");
        $finish;
    end

endmodule
