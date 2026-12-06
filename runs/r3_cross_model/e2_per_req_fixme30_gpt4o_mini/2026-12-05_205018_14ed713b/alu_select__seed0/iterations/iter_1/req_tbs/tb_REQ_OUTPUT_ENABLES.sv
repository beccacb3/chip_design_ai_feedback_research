module tb_REQ_OUTPUT_ENABLES;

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
    task check_outputs;
        input logic expected_alu_oe;
        input logic expected_alu_shift_oe;
        input logic expected_alu_op2_oe;
        input logic expected_alu_res_oe;
        input logic expected_alu_op1_oe;
        input logic expected_alu_bs_oe;
        begin
            if (alu_oe !== expected_alu_oe) 
                $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_oe mismatch");
            if (alu_shift_oe !== expected_alu_shift_oe) 
                $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_shift_oe mismatch");
            if (alu_op2_oe !== expected_alu_op2_oe) 
                $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op2_oe mismatch");
            if (alu_res_oe !== expected_alu_res_oe) 
                $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_res_oe mismatch");
            if (alu_op1_oe !== expected_alu_op1_oe) 
                $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op1_oe mismatch");
            if (alu_bs_oe !== expected_alu_bs_oe) 
                $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_bs_oe mismatch");
        end
    endtask

    // Test scenarios
    initial begin
        // Test all outputs low
        ctl_alu_oe = 0; ctl_alu_shift_oe = 0; ctl_alu_op2_oe = 0; 
        ctl_alu_res_oe = 0; ctl_alu_op1_oe = 0; ctl_alu_bs_oe = 0;
        #1; // Allow time for DUT to settle
        check_outputs(0, 0, 0, 0, 0, 0);

        // Test all outputs high
        ctl_alu_oe = 1; ctl_alu_shift_oe = 1; ctl_alu_op2_oe = 1; 
        ctl_alu_res_oe = 1; ctl_alu_op1_oe = 1; ctl_alu_bs_oe = 1;
        #1; // Allow time for DUT to settle
        check_outputs(1, 1, 1, 1, 1, 1);

        // Test alternating 0s and 1s
        ctl_alu_oe = 0; ctl_alu_shift_oe = 1; ctl_alu_op2_oe = 0; 
        ctl_alu_res_oe = 1; ctl_alu_op1_oe = 0; ctl_alu_bs_oe = 1;
        #1; // Allow time for DUT to settle
        check_outputs(0, 1, 0, 1, 0, 1);

        // Test alternating 1s and 0s
        ctl_alu_oe = 1; ctl_alu_shift_oe = 0; ctl_alu_op2_oe = 1; 
        ctl_alu_res_oe = 0; ctl_alu_op1_oe = 1; ctl_alu_bs_oe = 0;
        #1; // Allow time for DUT to settle
        check_outputs(1, 0, 1, 0, 1, 0);

        // Test specific combinations
        ctl_alu_oe = 1; ctl_alu_shift_oe = 0; ctl_alu_op2_oe = 1; 
        ctl_alu_res_oe = 1; ctl_alu_op1_oe = 0; ctl_alu_bs_oe = 0;
        #1; // Allow time for DUT to settle
        check_outputs(1, 0, 1, 1, 0, 0);

        // Test another specific combination
        ctl_alu_oe = 0; ctl_alu_shift_oe = 1; ctl_alu_op2_oe = 0; 
        ctl_alu_res_oe = 0; ctl_alu_op1_oe = 1; ctl_alu_bs_oe = 1;
        #1; // Allow time for DUT to settle
        check_outputs(0, 1, 0, 0, 1, 1);

        // If all tests pass
        $display("PASS: [REQ_OUTPUT_ENABLES]");
        $finish;
    end

endmodule
