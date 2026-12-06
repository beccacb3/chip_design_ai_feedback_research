module tb_alu_select;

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
        input logic expected_oe;
        input logic expected_shift_oe;
        input logic expected_op2_oe;
        input logic expected_res_oe;
        input logic expected_op1_oe;
        input logic expected_bs_oe;
        input logic expected_op1_sel_bus;
        input logic expected_op1_sel_low;
        input logic expected_op1_sel_zero;
        input logic expected_op2_sel_zero;
        input logic expected_op2_sel_bus;
        input logic expected_op2_sel_lq;
        input logic expected_sel_op2_neg;
        input logic expected_sel_op2_high;
        input logic expected_core_R;
        input logic expected_core_V;
        input logic expected_core_S;

        if (alu_oe !== expected_oe) $fatal(1, "[REQ_OUTPUT_ENABLES] FAIL: alu_oe mismatch");
        if (alu_shift_oe !== expected_shift_oe) $fatal(1, "[REQ_OUTPUT_ENABLES] FAIL: alu_shift_oe mismatch");
        if (alu_op2_oe !== expected_op2_oe) $fatal(1, "[REQ_OUTPUT_ENABLES] FAIL: alu_op2_oe mismatch");
        if (alu_res_oe !== expected_res_oe) $fatal(1, "[REQ_OUTPUT_ENABLES] FAIL: alu_res_oe mismatch");
        if (alu_op1_oe !== expected_op1_oe) $fatal(1, "[REQ_OUTPUT_ENABLES] FAIL: alu_op1_oe mismatch");
        if (alu_bs_oe !== expected_bs_oe) $fatal(1, "[REQ_OUTPUT_ENABLES] FAIL: alu_bs_oe mismatch");
        if (alu_op1_sel_bus !== expected_op1_sel_bus) $fatal(1, "[REQ_OPERAND_SELECTS] FAIL: alu_op1_sel_bus mismatch");
        if (alu_op1_sel_low !== expected_op1_sel_low) $fatal(1, "[REQ_OPERAND_SELECTS] FAIL: alu_op1_sel_low mismatch");
        if (alu_op1_sel_zero !== expected_op1_sel_zero) $fatal(1, "[REQ_OPERAND_SELECTS] FAIL: alu_op1_sel_zero mismatch");
        if (alu_op2_sel_zero !== expected_op2_sel_zero) $fatal(1, "[REQ_OPERAND_SELECTS] FAIL: alu_op2_sel_zero mismatch");
        if (alu_op2_sel_bus !== expected_op2_sel_bus) $fatal(1, "[REQ_OPERAND_SELECTS] FAIL: alu_op2_sel_bus mismatch");
        if (alu_op2_sel_lq !== expected_op2_sel_lq) $fatal(1, "[REQ_OPERAND_SELECTS] FAIL: alu_op2_sel_lq mismatch");
        if (alu_sel_op2_neg !== expected_sel_op2_neg) $fatal(1, "[REQ_OPERAND_SELECTS] FAIL: alu_sel_op2_neg mismatch");
        if (alu_sel_op2_high !== expected_sel_op2_high) $fatal(1, "[REQ_OPERAND_SELECTS] FAIL: alu_sel_op2_high mismatch");
        if (alu_core_R !== expected_core_R) $fatal(1, "[REQ_CORE_FLAGS] FAIL: alu_core_R mismatch");
        if (alu_core_V !== expected_core_V) $fatal(1, "[REQ_CORE_FLAGS] FAIL: alu_core_V mismatch");
        if (alu_core_S !== expected_core_S) $fatal(1, "[REQ_CORE_FLAGS] FAIL: alu_core_S mismatch");
    endtask

    // Test procedure
    initial begin
        // Test all combinations of output enables
        ctl_alu_oe = 0; ctl_alu_shift_oe = 0; ctl_alu_op2_oe = 0; ctl_alu_res_oe = 0; 
        ctl_alu_op1_oe = 0; ctl_alu_bs_oe = 0; ctl_alu_op1_sel_bus = 0; 
        ctl_alu_op1_sel_low = 0; ctl_alu_op1_sel_zero = 0; ctl_alu_op2_sel_zero = 0; 
        ctl_alu_op2_sel_bus = 0; ctl_alu_op2_sel_lq = 0; ctl_alu_sel_op2_neg = 0; 
        ctl_alu_sel_op2_high = 0; ctl_alu_core_R = 0; ctl_alu_core_V = 0; ctl_alu_core_S = 0;
        #10;
        check_output(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);

        ctl_alu_oe = 1; #10;
        check_output(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);

        ctl_alu_shift_oe = 1; #10;
        check_output(1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);

        ctl_alu_op2_oe = 1; #10;
        check_output(1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);

        ctl_alu_res_oe = 1; #10;
        check_output(1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);

        ctl_alu_op1_oe = 1; #10;
        check_output(1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);

        ctl_alu_bs_oe = 1; #10;
        check_output(1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);

        // Test operand selects
        ctl_alu_op1_sel_bus = 1; #10;
        check_output(1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0);

        ctl_alu_op1_sel_low = 1; #10;
        check_output(1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0);

        ctl_alu_op1_sel_zero = 1; #10;
        check_output(1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0);

        ctl_alu_op2_sel_zero = 1; #10;
        check_output(1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0);

        ctl_alu_op2_sel_bus = 1; #10;
        check_output(1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0);

        ctl_alu_op2_sel_lq = 1; #10;
        check_output(1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0);

        ctl_alu_sel_op2_neg = 1; #10;
        check_output(1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0);

        ctl_alu_sel_op2_high = 1; #10;
        check_output(1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0);

        // Test core flags
        ctl_alu_core_R = 1; #10;
        check_output(1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0);

        ctl_alu_core_V = 1; #10;
        check_output(1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1);

        ctl_alu_core_S = 1; #10;
        check_output(1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1);

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
