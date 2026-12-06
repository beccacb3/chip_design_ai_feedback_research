module tb_REQ_CORE_FLAGS;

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

    // Task to set all non-core inputs to a known value
    task set_non_core_inputs(input logic val);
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
    endtask

    // Task to check core flag outputs against expected values
    task check_core_flags(input logic exp_R, exp_V, exp_S);
        #1; // Allow propagation delay
        if (alu_core_R !== exp_R) begin
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_R mismatch: expected %b, got %b", exp_R, alu_core_R);
        end
        if (alu_core_V !== exp_V) begin
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_V mismatch: expected %b, got %b", exp_V, alu_core_V);
        end
        if (alu_core_S !== exp_S) begin
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_S mismatch: expected %b, got %b", exp_S, alu_core_S);
        end
    endtask

    // Task to drive core inputs and check outputs
    task drive_and_check(input logic R, V, S);
        ctl_alu_core_R = R;
        ctl_alu_core_V = V;
        ctl_alu_core_S = S;
        check_core_flags(R, V, S);
    endtask

    // Initial block for test execution
    initial begin
        // Initialize all inputs to 0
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
        #1;

        // Scenario: alu_core_r_0
        set_non_core_inputs(1'b0);
        drive_and_check(1'b0, 1'b0, 1'b0);

        // Scenario: alu_core_r_1
        set_non_core_inputs(1'b0);
        drive_and_check(1'b1, 1'b0, 1'b0);

        // Scenario: alu_core_v_0
        set_non_core_inputs(1'b0);
        drive_and_check(1'b0, 1'b0, 1'b0);

        // Scenario: alu_core_v_1
        set_non_core_inputs(1'b0);
        drive_and_check(1'b0, 1'b1, 1'b0);

        // Scenario: alu_core_s_0
        set_non_core_inputs(1'b0);
        drive_and_check(1'b0, 1'b0, 1'b0);

        // Scenario: alu_core_s_1
        set_non_core_inputs(1'b0);
        drive_and_check(1'b0, 1'b0, 1'b1);

        // Scenario: all_low
        set_non_core_inputs(1'b0);
        drive_and_check(1'b0, 1'b0, 1'b0);

        // Scenario: all_high
        set_non_core_inputs(1'b1);
        drive_and_check(1'b1, 1'b1, 1'b1);

        // Scenario: alternating_0
        set_non_core_inputs(1'b0);
        drive_and_check(1'b0, 1'b1, 1'b0);
        set_non_core_inputs(1'b1);
        drive_and_check(1'b1, 1'b0, 1'b1);

        // Scenario: alternating_1
        set_non_core_inputs(1'b0);
        drive_and_check(1'b1, 1'b0, 1'b1);
        set_non_core_inputs(1'b1);
        drive_and_check(1'b0, 1'b1, 1'b0);

        // Additional check: verify non-core outputs are not affected by core inputs
        // Set core inputs to 1, non-core to 0
        set_non_core_inputs(1'b0);
        ctl_alu_core_R = 1;
        ctl_alu_core_V = 1;
        ctl_alu_core_S = 1;
        #1;
        if (alu_oe !== 1'b0 || alu_shift_oe !== 1'b0 || alu_op2_oe !== 1'b0 ||
            alu_res_oe !== 1'b0 || alu_op1_oe !== 1'b0 || alu_bs_oe !== 1'b0 ||
            alu_op1_sel_bus !== 1'b0 || alu_op1_sel_low !== 1'b0 || alu_op1_sel_zero !== 1'b0 ||
            alu_op2_sel_zero !== 1'b0 || alu_op2_sel_bus !== 1'b0 || alu_op2_sel_lq !== 1'b0 ||
            alu_sel_op2_neg !== 1'b0 || alu_sel_op2_high !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] Non-core outputs affected by core inputs");
        end

        // Set core inputs to 0, non-core to 1
        set_non_core_inputs(1'b1);
        ctl_alu_core_R = 0;
        ctl_alu_core_V = 0;
        ctl_alu_core_S = 0;
        #1;
        if (alu_oe !== 1'b1 || alu_shift_oe !== 1'b1 || alu_op2_oe !== 1'b1 ||
            alu_res_oe !== 1'b1 || alu_op1_oe !== 1'b1 || alu_bs_oe !== 1'b1 ||
            alu_op1_sel_bus !== 1'b1 || alu_op1_sel_low !== 1'b1 || alu_op1_sel_zero !== 1'b1 ||
            alu_op2_sel_zero !== 1'b1 || alu_op2_sel_bus !== 1'b1 || alu_op2_sel_lq !== 1'b1 ||
            alu_sel_op2_neg !== 1'b1 || alu_sel_op2_high !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] Non-core outputs affected by core inputs");
        end

        $display("PASS: [REQ_CORE_FLAGS]");
        $finish;
    end

endmodule
