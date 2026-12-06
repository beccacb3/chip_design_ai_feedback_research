module tb_REQ_OUTPUT_ENABLES;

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

    // Task to check a single output enable signal
    task check_oe_signal(
        input string signal_name,
        input logic expected,
        input logic actual
    );
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %s mismatch: expected %b, got %b",
                   signal_name, expected, actual);
        end
    endtask

    // Task to check all output enable signals
    task check_all_oe_signals(
        input logic exp_alu_oe,
        input logic exp_alu_shift_oe,
        input logic exp_alu_op2_oe,
        input logic exp_alu_res_oe,
        input logic exp_alu_op1_oe,
        input logic exp_alu_bs_oe
    );
        check_oe_signal("alu_oe", exp_alu_oe, alu_oe);
        check_oe_signal("alu_shift_oe", exp_alu_shift_oe, alu_shift_oe);
        check_oe_signal("alu_op2_oe", exp_alu_op2_oe, alu_op2_oe);
        check_oe_signal("alu_res_oe", exp_alu_res_oe, alu_res_oe);
        check_oe_signal("alu_op1_oe", exp_alu_op1_oe, alu_op1_oe);
        check_oe_signal("alu_bs_oe", exp_alu_bs_oe, alu_bs_oe);
    endtask

    // Task to apply a small delay for propagation
    task apply_delay();
        #1;
    endtask

    // Test procedure
    initial begin
        // Initialize all inputs to 0
        set_all_inputs(1'b0);
        apply_delay();

        // Test: all_low (all output enables should be 0)
        $display("Test: all_low");
        check_all_oe_signals(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test: all_high (all output enables should be 1)
        $display("Test: all_high");
        set_all_inputs(1'b1);
        apply_delay();
        check_all_oe_signals(1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1);

        // Test: alu_oe_0 and alu_oe_1
        $display("Test: alu_oe_0");
        set_all_inputs(1'b0);
        ctl_alu_oe = 1'b0;
        apply_delay();
        check_oe_signal("alu_oe", 1'b0, alu_oe);

        $display("Test: alu_oe_1");
        ctl_alu_oe = 1'b1;
        apply_delay();
        check_oe_signal("alu_oe", 1'b1, alu_oe);

        // Test: alu_shift_oe_0 and alu_shift_oe_1
        $display("Test: alu_shift_oe_0");
        set_all_inputs(1'b0);
        ctl_alu_shift_oe = 1'b0;
        apply_delay();
        check_oe_signal("alu_shift_oe", 1'b0, alu_shift_oe);

        $display("Test: alu_shift_oe_1");
        ctl_alu_shift_oe = 1'b1;
        apply_delay();
        check_oe_signal("alu_shift_oe", 1'b1, alu_shift_oe);

        // Test: alu_op2_oe_0 and alu_op2_oe_1
        $display("Test: alu_op2_oe_0");
        set_all_inputs(1'b0);
        ctl_alu_op2_oe = 1'b0;
        apply_delay();
        check_oe_signal("alu_op2_oe", 1'b0, alu_op2_oe);

        $display("Test: alu_op2_oe_1");
        ctl_alu_op2_oe = 1'b1;
        apply_delay();
        check_oe_signal("alu_op2_oe", 1'b1, alu_op2_oe);

        // Test: alu_res_oe_0 and alu_res_oe_1
        $display("Test: alu_res_oe_0");
        set_all_inputs(1'b0);
        ctl_alu_res_oe = 1'b0;
        apply_delay();
        check_oe_signal("alu_res_oe", 1'b0, alu_res_oe);

        $display("Test: alu_res_oe_1");
        ctl_alu_res_oe = 1'b1;
        apply_delay();
        check_oe_signal("alu_res_oe", 1'b1, alu_res_oe);

        // Test: alu_op1_oe_0 and alu_op1_oe_1
        $display("Test: alu_op1_oe_0");
        set_all_inputs(1'b0);
        ctl_alu_op1_oe = 1'b0;
        apply_delay();
        check_oe_signal("alu_op1_oe", 1'b0, alu_op1_oe);

        $display("Test: alu_op1_oe_1");
        ctl_alu_op1_oe = 1'b1;
        apply_delay();
        check_oe_signal("alu_op1_oe", 1'b1, alu_op1_oe);

        // Test: alu_bs_oe_0 and alu_bs_oe_1
        $display("Test: alu_bs_oe_0");
        set_all_inputs(1'b0);
        ctl_alu_bs_oe = 1'b0;
        apply_delay();
        check_oe_signal("alu_bs_oe", 1'b0, alu_bs_oe);

        $display("Test: alu_bs_oe_1");
        ctl_alu_bs_oe = 1'b1;
        apply_delay();
        check_oe_signal("alu_bs_oe", 1'b1, alu_bs_oe);

        // Test: alternating_0 (alternating pattern starting with 0)
        $display("Test: alternating_0");
        set_all_inputs(1'b0);
        ctl_alu_oe = 1'b0;
        ctl_alu_shift_oe = 1'b1;
        ctl_alu_op2_oe = 1'b0;
        ctl_alu_res_oe = 1'b1;
        ctl_alu_op1_oe = 1'b0;
        ctl_alu_bs_oe = 1'b1;
        apply_delay();
        check_all_oe_signals(1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1);

        // Test: alternating_1 (alternating pattern starting with 1)
        $display("Test: alternating_1");
        set_all_inputs(1'b0);
        ctl_alu_oe = 1'b1;
        ctl_alu_shift_oe = 1'b0;
        ctl_alu_op2_oe = 1'b1;
        ctl_alu_res_oe = 1'b0;
        ctl_alu_op1_oe = 1'b1;
        ctl_alu_bs_oe = 1'b0;
        apply_delay();
        check_all_oe_signals(1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0);

        // Additional corner case: Verify that non-OE signals are also forwarded correctly
        // (though not part of REQ_OUTPUT_ENABLES, we ensure they don't interfere)
        $display("Test: non-OE signal forwarding check");
        set_all_inputs(1'b0);
        ctl_alu_op1_sel_bus = 1'b1;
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
        apply_delay();
        if (alu_op1_sel_bus !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op1_sel_bus mismatch");
        if (alu_op1_sel_low !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op1_sel_low mismatch");
        if (alu_op1_sel_zero !== 1'b0) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op1_sel_zero mismatch");
        if (alu_op2_sel_zero !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op2_sel_zero mismatch");
        if (alu_op2_sel_bus !== 1'b0) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op2_sel_bus mismatch");
        if (alu_op2_sel_lq !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op2_sel_lq mismatch");
        if (alu_sel_op2_neg !== 1'b0) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_sel_op2_neg mismatch");
        if (alu_sel_op2_high !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_sel_op2_high mismatch");
        if (alu_core_R !== 1'b0) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_core_R mismatch");
        if (alu_core_V !== 1'b1) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_core_V mismatch");
        if (alu_core_S !== 1'b0) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_core_S mismatch");

        // All tests passed
        $display("PASS: [REQ_OUTPUT_ENABLES]");
        $finish;
    end

endmodule
