module tb_REQ_OPERAND_SELECTS;

    // DUT signals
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

    // Instantiate the DUT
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

    // Task to check output against expected value
    task check_output;
        input logic expected_alu_oe;
        input logic expected_alu_shift_oe;
        input logic expected_alu_op2_oe;
        input logic expected_alu_res_oe;
        input logic expected_alu_op1_oe;
        input logic expected_alu_bs_oe;
        input logic expected_alu_op1_sel_bus;
        input logic expected_alu_op1_sel_low;
        input logic expected_alu_op1_sel_zero;
        input logic expected_alu_op2_sel_zero;
        input logic expected_alu_op2_sel_bus;
        input logic expected_alu_op2_sel_lq;
        input logic expected_alu_sel_op2_neg;
        input logic expected_alu_sel_op2_high;
        input logic expected_alu_core_R;
        input logic expected_alu_core_V;
        input logic expected_alu_core_S;

        if (alu_oe !== expected_alu_oe) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_oe mismatch");
        if (alu_shift_oe !== expected_alu_shift_oe) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_shift_oe mismatch");
        if (alu_op2_oe !== expected_alu_op2_oe) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op2_oe mismatch");
        if (alu_res_oe !== expected_alu_res_oe) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_res_oe mismatch");
        if (alu_op1_oe !== expected_alu_op1_oe) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op1_oe mismatch");
        if (alu_bs_oe !== expected_alu_bs_oe) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_bs_oe mismatch");
        if (alu_op1_sel_bus !== expected_alu_op1_sel_bus) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op1_sel_bus mismatch");
        if (alu_op1_sel_low !== expected_alu_op1_sel_low) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op1_sel_low mismatch");
        if (alu_op1_sel_zero !== expected_alu_op1_sel_zero) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op1_sel_zero mismatch");
        if (alu_op2_sel_zero !== expected_alu_op2_sel_zero) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op2_sel_zero mismatch");
        if (alu_op2_sel_bus !== expected_alu_op2_sel_bus) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op2_sel_bus mismatch");
        if (alu_op2_sel_lq !== expected_alu_op2_sel_lq) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op2_sel_lq mismatch");
        if (alu_sel_op2_neg !== expected_alu_sel_op2_neg) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_sel_op2_neg mismatch");
        if (alu_sel_op2_high !== expected_alu_sel_op2_high) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_sel_op2_high mismatch");
        if (alu_core_R !== expected_alu_core_R) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_core_R mismatch");
        if (alu_core_V !== expected_alu_core_V) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_core_V mismatch");
        if (alu_core_S !== expected_alu_core_S) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_core_S mismatch");
    endtask

    // Test procedure
    initial begin
        // Initialize all control signals to a known state
        ctl_alu_oe = 1'b0;
        ctl_alu_shift_oe = 1'b0;
        ctl_alu_op2_oe = 1'b0;
        ctl_alu_res_oe = 1'b0;
        ctl_alu_op1_oe = 1'b0;
        ctl_alu_bs_oe = 1'b0;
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

        // Test cases
        // Test case: alu_op1_sel_bus_0
        ctl_alu_op1_sel_bus = 1'b0;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test case: alu_op1_sel_bus_1
        ctl_alu_op1_sel_bus = 1'b1;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test case: alu_op1_sel_low_0
        ctl_alu_op1_sel_low = 1'b0;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test case: alu_op1_sel_low_1
        ctl_alu_op1_sel_low = 1'b1;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test case: alu_op1_sel_zero_0
        ctl_alu_op1_sel_zero = 1'b0;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test case: alu_op1_sel_zero_1
        ctl_alu_op1_sel_zero = 1'b1;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test case: alu_op2_sel_zero_0
        ctl_alu_op2_sel_zero = 1'b0;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test case: alu_op2_sel_zero_1
        ctl_alu_op2_sel_zero = 1'b1;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test case: alu_op2_sel_bus_0
        ctl_alu_op2_sel_bus = 1'b0;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test case: alu_op2_sel_bus_1
        ctl_alu_op2_sel_bus = 1'b1;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test case: alu_op2_sel_lq_0
        ctl_alu_op2_sel_lq = 1'b0;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test case: alu_op2_sel_lq_1
        ctl_alu_op2_sel_lq = 1'b1;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test case: alu_sel_op2_neg_0
        ctl_alu_sel_op2_neg = 1'b0;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test case: alu_sel_op2_neg_1
        ctl_alu_sel_op2_neg = 1'b1;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0);

        // Test case: alu_sel_op2_high_0
        ctl_alu_sel_op2_high = 1'b0;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test case: alu_sel_op2_high_1
        ctl_alu_sel_op2_high = 1'b1;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        // Test case: all_low
        ctl_alu_oe = 1'b0;
        ctl_alu_shift_oe = 1'b0;
        ctl_alu_op2_oe = 1'b0;
        ctl_alu_res_oe = 1'b0;
        ctl_alu_op1_oe = 1'b0;
        ctl_alu_bs_oe = 1'b0;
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
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test case: all_high
        ctl_alu_oe = 1'b1;
        ctl_alu_shift_oe = 1'b1;
        ctl_alu_op2_oe = 1'b1;
        ctl_alu_res_oe = 1'b1;
        ctl_alu_op1_oe = 1'b1;
        ctl_alu_bs_oe = 1'b1;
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
        check_output(1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1);

        // Test case: alternating_0
        ctl_alu_op1_sel_bus = 1'b0;
        ctl_alu_op1_sel_low = 1'b1;
        ctl_alu_op1_sel_zero = 1'b0;
        ctl_alu_op2_sel_zero = 1'b1;
        ctl_alu_op2_sel_bus = 1'b0;
        ctl_alu_op2_sel_lq = 1'b1;
        ctl_alu_sel_op2_neg = 1'b0;
        ctl_alu_sel_op2_high = 1'b1;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1);

        // Test case: alternating_1
        ctl_alu_op1_sel_bus = 1'b1;
        ctl_alu_op1_sel_low = 1'b0;
        ctl_alu_op1_sel_zero = 1'b1;
        ctl_alu_op2_sel_zero = 1'b0;
        ctl_alu_op2_sel_bus = 1'b1;
        ctl_alu_op2_sel_lq = 1'b0;
        ctl_alu_sel_op2_neg = 1'b1;
        ctl_alu_sel_op2_high = 1'b0;
        check_output(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0);

        $display("PASS: [REQ_OPERAND_SELECTS]");
        $finish;
    end

endmodule
