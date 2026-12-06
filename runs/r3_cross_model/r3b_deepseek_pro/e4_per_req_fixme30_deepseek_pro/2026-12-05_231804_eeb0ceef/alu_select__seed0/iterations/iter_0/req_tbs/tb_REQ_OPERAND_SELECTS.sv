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

    // Task to set all inputs and check all outputs after a small delay
    task automatic check_all;
        input [16:0] inputs_val; // 17 inputs packed into one vector
        begin
            // Unpack inputs
            ctl_alu_oe          = inputs_val[16];
            ctl_alu_shift_oe    = inputs_val[15];
            ctl_alu_op2_oe      = inputs_val[14];
            ctl_alu_res_oe      = inputs_val[13];
            ctl_alu_op1_oe      = inputs_val[12];
            ctl_alu_bs_oe       = inputs_val[11];
            ctl_alu_op1_sel_bus = inputs_val[10];
            ctl_alu_op1_sel_low = inputs_val[9];
            ctl_alu_op1_sel_zero= inputs_val[8];
            ctl_alu_op2_sel_zero= inputs_val[7];
            ctl_alu_op2_sel_bus = inputs_val[6];
            ctl_alu_op2_sel_lq  = inputs_val[5];
            ctl_alu_sel_op2_neg = inputs_val[4];
            ctl_alu_sel_op2_high= inputs_val[3];
            ctl_alu_core_R      = inputs_val[2];
            ctl_alu_core_V      = inputs_val[1];
            ctl_alu_core_S      = inputs_val[0];

            #1; // Allow propagation delay

            // Check all outputs match corresponding inputs
            if (alu_oe !== ctl_alu_oe)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_oe mismatch: expected %b, got %b", ctl_alu_oe, alu_oe);
            if (alu_shift_oe !== ctl_alu_shift_oe)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_shift_oe mismatch: expected %b, got %b", ctl_alu_shift_oe, alu_shift_oe);
            if (alu_op2_oe !== ctl_alu_op2_oe)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op2_oe mismatch: expected %b, got %b", ctl_alu_op2_oe, alu_op2_oe);
            if (alu_res_oe !== ctl_alu_res_oe)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_res_oe mismatch: expected %b, got %b", ctl_alu_res_oe, alu_res_oe);
            if (alu_op1_oe !== ctl_alu_op1_oe)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op1_oe mismatch: expected %b, got %b", ctl_alu_op1_oe, alu_op1_oe);
            if (alu_bs_oe !== ctl_alu_bs_oe)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_bs_oe mismatch: expected %b, got %b", ctl_alu_bs_oe, alu_bs_oe);
            if (alu_op1_sel_bus !== ctl_alu_op1_sel_bus)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op1_sel_bus mismatch: expected %b, got %b", ctl_alu_op1_sel_bus, alu_op1_sel_bus);
            if (alu_op1_sel_low !== ctl_alu_op1_sel_low)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op1_sel_low mismatch: expected %b, got %b", ctl_alu_op1_sel_low, alu_op1_sel_low);
            if (alu_op1_sel_zero !== ctl_alu_op1_sel_zero)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op1_sel_zero mismatch: expected %b, got %b", ctl_alu_op1_sel_zero, alu_op1_sel_zero);
            if (alu_op2_sel_zero !== ctl_alu_op2_sel_zero)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op2_sel_zero mismatch: expected %b, got %b", ctl_alu_op2_sel_zero, alu_op2_sel_zero);
            if (alu_op2_sel_bus !== ctl_alu_op2_sel_bus)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op2_sel_bus mismatch: expected %b, got %b", ctl_alu_op2_sel_bus, alu_op2_sel_bus);
            if (alu_op2_sel_lq !== ctl_alu_op2_sel_lq)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op2_sel_lq mismatch: expected %b, got %b", ctl_alu_op2_sel_lq, alu_op2_sel_lq);
            if (alu_sel_op2_neg !== ctl_alu_sel_op2_neg)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_sel_op2_neg mismatch: expected %b, got %b", ctl_alu_sel_op2_neg, alu_sel_op2_neg);
            if (alu_sel_op2_high !== ctl_alu_sel_op2_high)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_sel_op2_high mismatch: expected %b, got %b", ctl_alu_sel_op2_high, alu_sel_op2_high);
            if (alu_core_R !== ctl_alu_core_R)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_core_R mismatch: expected %b, got %b", ctl_alu_core_R, alu_core_R);
            if (alu_core_V !== ctl_alu_core_V)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_core_V mismatch: expected %b, got %b", ctl_alu_core_V, alu_core_V);
            if (alu_core_S !== ctl_alu_core_S)
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_core_S mismatch: expected %b, got %b", ctl_alu_core_S, alu_core_S);
        end
    endtask

    // Task to set only operand select signals, keeping others at 0
    task automatic check_operand_selects;
        input op1_sel_bus;
        input op1_sel_low;
        input op1_sel_zero;
        input op2_sel_zero;
        input op2_sel_bus;
        input op2_sel_lq;
        input sel_op2_neg;
        input sel_op2_high;
        reg [16:0] inputs_val;
        begin
            inputs_val = 0; // All other control signals 0
            inputs_val[10] = op1_sel_bus;
            inputs_val[9]  = op1_sel_low;
            inputs_val[8]  = op1_sel_zero;
            inputs_val[7]  = op2_sel_zero;
            inputs_val[6]  = op2_sel_bus;
            inputs_val[5]  = op2_sel_lq;
            inputs_val[4]  = sel_op2_neg;
            inputs_val[3]  = sel_op2_high;
            check_all(inputs_val);
        end
    endtask

    // Main test sequence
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

        // Scenario: alu_op1_sel_bus_0
        check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Scenario: alu_op1_sel_bus_1
        check_operand_selects(1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Scenario: alu_op1_sel_low_0
        check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Scenario: alu_op1_sel_low_1
        check_operand_selects(1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Scenario: alu_op1_sel_zero_0
        check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Scenario: alu_op1_sel_zero_1
        check_operand_selects(1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Scenario: alu_op2_sel_zero_0
        check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Scenario: alu_op2_sel_zero_1
        check_operand_selects(1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0);

        // Scenario: alu_op2_sel_bus_0
        check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Scenario: alu_op2_sel_bus_1
        check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0);

        // Scenario: alu_op2_sel_lq_0
        check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Scenario: alu_op2_sel_lq_1
        check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0);

        // Scenario: alu_sel_op2_neg_0
        check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Scenario: alu_sel_op2_neg_1
        check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0);

        // Scenario: alu_sel_op2_high_0
        check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Scenario: alu_sel_op2_high_1
        check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        // Scenario: all_low (all operand selects 0)
        check_operand_selects(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Scenario: all_high (all operand selects 1)
        check_operand_selects(1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1);

        // Scenario: alternating_0 (op1_sel_bus=0, op1_sel_low=1, op1_sel_zero=0, op2_sel_zero=1, op2_sel_bus=0, op2_sel_lq=1, sel_op2_neg=0, sel_op2_high=1)
        check_operand_selects(1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1);

        // Scenario: alternating_1 (op1_sel_bus=1, op1_sel_low=0, op1_sel_zero=1, op2_sel_zero=0, op2_sel_bus=1, op2_sel_lq=0, sel_op2_neg=1, sel_op2_high=0)
        check_operand_selects(1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0);

        // Additional check: verify that non-operand-select signals also pass through correctly
        // when operand selects are toggled, to ensure no cross-interference.
        // Set all inputs to a known pattern and verify all outputs.
        begin
            reg [16:0] pattern;
            pattern = 17'b10101010101010101;
            check_all(pattern);
            pattern = 17'b01010101010101010;
            check_all(pattern);
            pattern = 17'b11111111111111111;
            check_all(pattern);
            pattern = 17'b00000000000000000;
            check_all(pattern);
        end

        $display("PASS: [REQ_OPERAND_SELECTS]");
        $finish;
    end

endmodule
