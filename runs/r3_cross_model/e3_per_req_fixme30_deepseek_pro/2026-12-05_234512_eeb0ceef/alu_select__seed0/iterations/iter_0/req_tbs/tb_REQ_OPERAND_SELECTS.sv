module tb_REQ_OPERAND_SELECTS;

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

    // Task to check a single output against expected value
    task check_output(input wire actual, input logic expected, input string signal_name);
        #1; // Allow propagation delay
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %s mismatch: expected %b, got %b",
                   signal_name, expected, actual);
        end
    endtask

    // Task to check all operand select outputs
    task check_operand_selects(
        input logic exp_op1_sel_bus,
        input logic exp_op1_sel_low,
        input logic exp_op1_sel_zero,
        input logic exp_op2_sel_zero,
        input logic exp_op2_sel_bus,
        input logic exp_op2_sel_lq,
        input logic exp_sel_op2_neg,
        input logic exp_sel_op2_high
    );
        check_output(alu_op1_sel_bus, exp_op1_sel_bus, "alu_op1_sel_bus");
        check_output(alu_op1_sel_low, exp_op1_sel_low, "alu_op1_sel_low");
        check_output(alu_op1_sel_zero, exp_op1_sel_zero, "alu_op1_sel_zero");
        check_output(alu_op2_sel_zero, exp_op2_sel_zero, "alu_op2_sel_zero");
        check_output(alu_op2_sel_bus, exp_op2_sel_bus, "alu_op2_sel_bus");
        check_output(alu_op2_sel_lq, exp_op2_sel_lq, "alu_op2_sel_lq");
        check_output(alu_sel_op2_neg, exp_sel_op2_neg, "alu_sel_op2_neg");
        check_output(alu_sel_op2_high, exp_sel_op2_high, "alu_sel_op2_high");
    endtask

    // Task to drive operand select inputs and check outputs
    task drive_and_check_operand_selects(
        input logic op1_sel_bus,
        input logic op1_sel_low,
        input logic op1_sel_zero,
        input logic op2_sel_zero,
        input logic op2_sel_bus,
        input logic op2_sel_lq,
        input logic sel_op2_neg,
        input logic sel_op2_high
    );
        ctl_alu_op1_sel_bus = op1_sel_bus;
        ctl_alu_op1_sel_low = op1_sel_low;
        ctl_alu_op1_sel_zero = op1_sel_zero;
        ctl_alu_op2_sel_zero = op2_sel_zero;
        ctl_alu_op2_sel_bus = op2_sel_bus;
        ctl_alu_op2_sel_lq = op2_sel_lq;
        ctl_alu_sel_op2_neg = sel_op2_neg;
        ctl_alu_sel_op2_high = sel_op2_high;

        check_operand_selects(
            op1_sel_bus,
            op1_sel_low,
            op1_sel_zero,
            op2_sel_zero,
            op2_sel_bus,
            op2_sel_lq,
            sel_op2_neg,
            sel_op2_high
        );
    endtask

    // Initial block for test execution
    initial begin
        // Initialize all inputs to 0
        set_all_inputs(1'b0);
        #10;

        // Test individual operand select signals at 0 and 1
        // alu_op1_sel_bus
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // alu_op1_sel_low
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // alu_op1_sel_zero
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // alu_op2_sel_zero
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0);

        // alu_op2_sel_bus
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0);

        // alu_op2_sel_lq
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0);

        // alu_sel_op2_neg
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0);

        // alu_sel_op2_high
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        // all_low scenario (all operand selects 0)
        drive_and_check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // all_high scenario (all operand selects 1)
        drive_and_check_operand_selects(1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1);

        // alternating_0 scenario (checkerboard pattern starting with 0)
        drive_and_check_operand_selects(1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1);

        // alternating_1 scenario (checkerboard pattern starting with 1)
        drive_and_check_operand_selects(1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0);

        // Verify that other control signals (non-operand-select) are also forwarded correctly
        // Test with all inputs set to 1
        set_all_inputs(1'b1);
        #1;
        check_output(alu_oe, 1'b1, "alu_oe");
        check_output(alu_shift_oe, 1'b1, "alu_shift_oe");
        check_output(alu_op2_oe, 1'b1, "alu_op2_oe");
        check_output(alu_res_oe, 1'b1, "alu_res_oe");
        check_output(alu_op1_oe, 1'b1, "alu_op1_oe");
        check_output(alu_bs_oe, 1'b1, "alu_bs_oe");
        check_output(alu_core_R, 1'b1, "alu_core_R");
        check_output(alu_core_V, 1'b1, "alu_core_V");
        check_output(alu_core_S, 1'b1, "alu_core_S");

        // Test with all inputs set to 0
        set_all_inputs(1'b0);
        #1;
        check_output(alu_oe, 1'b0, "alu_oe");
        check_output(alu_shift_oe, 1'b0, "alu_shift_oe");
        check_output(alu_op2_oe, 1'b0, "alu_op2_oe");
        check_output(alu_res_oe, 1'b0, "alu_res_oe");
        check_output(alu_op1_oe, 1'b0, "alu_op1_oe");
        check_output(alu_bs_oe, 1'b0, "alu_bs_oe");
        check_output(alu_core_R, 1'b0, "alu_core_R");
        check_output(alu_core_V, 1'b0, "alu_core_V");
        check_output(alu_core_S, 1'b0, "alu_core_S");

        $display("PASS: [REQ_OPERAND_SELECTS]");
        $finish;
    end

endmodule
