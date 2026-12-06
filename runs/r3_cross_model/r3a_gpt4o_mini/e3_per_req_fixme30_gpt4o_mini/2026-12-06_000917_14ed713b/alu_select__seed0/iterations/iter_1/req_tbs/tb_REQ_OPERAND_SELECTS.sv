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
        input logic expected_value;
        input logic actual_value;
        input reg [255:0] message;
        begin
            if (expected_value !== actual_value) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s", message);
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize control signals
        ctl_alu_oe = 0;
        ctl_alu_shift_oe = 0;
        ctl_alu_op2_oe = 0;
        ctl_alu_res_oe = 0;
        ctl_alu_op1_oe = 0;
        ctl_alu_bs_oe = 0;
        ctl_alu_op1_sel_bus = 0;
        ctl_alu_op1_sel_low = 0;
        ctl_alu_op1_sel_zero = 0;
        ctl_alu_op2_sel_zero = 0;
        ctl_alu_op2_sel_bus = 0;
        ctl_alu_op2_sel_lq = 0;
        ctl_alu_sel_op2_neg = 0;
        ctl_alu_sel_op2_high = 0;
        ctl_alu_core_R = 0;
        ctl_alu_core_V = 0;
        ctl_alu_core_S = 0;

        // Test cases for operand selection
        // Test all combinations of operand select signals
        ctl_alu_op1_sel_bus = 1; ctl_alu_op1_sel_low = 0; ctl_alu_op1_sel_zero = 0; #1;
        check_output(1, alu_op1_sel_bus, "alu_op1_sel_bus should be 1");
        check_output(0, alu_op1_sel_low, "alu_op1_sel_low should be 0");
        check_output(0, alu_op1_sel_zero, "alu_op1_sel_zero should be 0");

        ctl_alu_op1_sel_bus = 0; ctl_alu_op1_sel_low = 1; ctl_alu_op1_sel_zero = 0; #1;
        check_output(0, alu_op1_sel_bus, "alu_op1_sel_bus should be 0");
        check_output(1, alu_op1_sel_low, "alu_op1_sel_low should be 1");
        check_output(0, alu_op1_sel_zero, "alu_op1_sel_zero should be 0");

        ctl_alu_op1_sel_bus = 0; ctl_alu_op1_sel_low = 0; ctl_alu_op1_sel_zero = 1; #1;
        check_output(0, alu_op1_sel_bus, "alu_op1_sel_bus should be 0");
        check_output(0, alu_op1_sel_low, "alu_op1_sel_low should be 0");
        check_output(1, alu_op1_sel_zero, "alu_op1_sel_zero should be 1");

        // Test operand 2 selections
        ctl_alu_op2_sel_zero = 1; ctl_alu_op2_sel_bus = 0; ctl_alu_op2_sel_lq = 0; #1;
        check_output(1, alu_op2_sel_zero, "alu_op2_sel_zero should be 1");
        check_output(0, alu_op2_sel_bus, "alu_op2_sel_bus should be 0");
        check_output(0, alu_op2_sel_lq, "alu_op2_sel_lq should be 0");

        ctl_alu_op2_sel_zero = 0; ctl_alu_op2_sel_bus = 1; ctl_alu_op2_sel_lq = 0; #1;
        check_output(0, alu_op2_sel_zero, "alu_op2_sel_zero should be 0");
        check_output(1, alu_op2_sel_bus, "alu_op2_sel_bus should be 1");
        check_output(0, alu_op2_sel_lq, "alu_op2_sel_lq should be 0");

        ctl_alu_op2_sel_zero = 0; ctl_alu_op2_sel_bus = 0; ctl_alu_op2_sel_lq = 1; #1;
        check_output(0, alu_op2_sel_zero, "alu_op2_sel_zero should be 0");
        check_output(0, alu_op2_sel_bus, "alu_op2_sel_bus should be 0");
        check_output(1, alu_op2_sel_lq, "alu_op2_sel_lq should be 1");

        // Test negation and high selection
        ctl_alu_sel_op2_neg = 1; ctl_alu_sel_op2_high = 0; #1;
        check_output(1, alu_sel_op2_neg, "alu_sel_op2_neg should be 1");
        check_output(0, alu_sel_op2_high, "alu_sel_op2_high should be 0");

        ctl_alu_sel_op2_neg = 0; ctl_alu_sel_op2_high = 1; #1;
        check_output(0, alu_sel_op2_neg, "alu_sel_op2_neg should be 0");
        check_output(1, alu_sel_op2_high, "alu_sel_op2_high should be 1");

        // Test all low
        ctl_alu_op1_sel_bus = 0; ctl_alu_op1_sel_low = 0; ctl_alu_op1_sel_zero = 0;
        ctl_alu_op2_sel_zero = 0; ctl_alu_op2_sel_bus = 0; ctl_alu_op2_sel_lq = 0;
        ctl_alu_sel_op2_neg = 0; ctl_alu_sel_op2_high = 0; #1;
        check_output(0, alu_op1_sel_bus, "alu_op1_sel_bus should be 0");
        check_output(0, alu_op1_sel_low, "alu_op1_sel_low should be 0");
        check_output(0, alu_op1_sel_zero, "alu_op1_sel_zero should be 0");
        check_output(0, alu_op2_sel_zero, "alu_op2_sel_zero should be 0");
        check_output(0, alu_op2_sel_bus, "alu_op2_sel_bus should be 0");
        check_output(0, alu_op2_sel_lq, "alu_op2_sel_lq should be 0");
        check_output(0, alu_sel_op2_neg, "alu_sel_op2_neg should be 0");
        check_output(0, alu_sel_op2_high, "alu_sel_op2_high should be 0");

        // Test all high
        ctl_alu_op1_sel_bus = 1; ctl_alu_op1_sel_low = 1; ctl_alu_op1_sel_zero = 1;
        ctl_alu_op2_sel_zero = 1; ctl_alu_op2_sel_bus = 1; ctl_alu_op2_sel_lq = 1;
        ctl_alu_sel_op2_neg = 1; ctl_alu_sel_op2_high = 1; #1;
        check_output(1, alu_op1_sel_bus, "alu_op1_sel_bus should be 1");
        check_output(1, alu_op1_sel_low, "alu_op1_sel_low should be 1");
        check_output(1, alu_op1_sel_zero, "alu_op1_sel_zero should be 1");
        check_output(1, alu_op2_sel_zero, "alu_op2_sel_zero should be 1");
        check_output(1, alu_op2_sel_bus, "alu_op2_sel_bus should be 1");
        check_output(1, alu_op2_sel_lq, "alu_op2_sel_lq should be 1");
        check_output(1, alu_sel_op2_neg, "alu_sel_op2_neg should be 1");
        check_output(1, alu_sel_op2_high, "alu_sel_op2_high should be 1");

        // Test alternating values
        ctl_alu_op1_sel_bus = 1; ctl_alu_op1_sel_low = 0; ctl_alu_op1_sel_zero = 1;
        ctl_alu_op2_sel_zero = 0; ctl_alu_op2_sel_bus = 1; ctl_alu_op2_sel_lq = 0;
        ctl_alu_sel_op2_neg = 1; ctl_alu_sel_op2_high = 0; #1;
        check_output(1, alu_op1_sel_bus, "alu_op1_sel_bus should be 1");
        check_output(0, alu_op1_sel_low, "alu_op1_sel_low should be 0");
        check_output(1, alu_op1_sel_zero, "alu_op1_sel_zero should be 1");
        check_output(0, alu_op2_sel_zero, "alu_op2_sel_zero should be 0");
        check_output(1, alu_op2_sel_bus, "alu_op2_sel_bus should be 1");
        check_output(0, alu_op2_sel_lq, "alu_op2_sel_lq should be 0");
        check_output(1, alu_sel_op2_neg, "alu_sel_op2_neg should be 1");
        check_output(0, alu_sel_op2_high, "alu_sel_op2_high should be 0");

        // Final message if all tests pass
        $display("PASS: [REQ_OPERAND_SELECTS]");
        $finish;
    end

endmodule
