`timescale 1ns/1ps

// ===== Requirement Group: REQ_OUTPUT_ENABLES =====
module tb_REQ_OUTPUT_ENABLES;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] %s mismatch: expected %b, got %b",
                   signal_name, expected, actual); end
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
        if (alu_op1_sel_bus !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op1_sel_bus mismatch"); end
        if (alu_op1_sel_low !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op1_sel_low mismatch"); end
        if (alu_op1_sel_zero !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op1_sel_zero mismatch"); end
        if (alu_op2_sel_zero !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op2_sel_zero mismatch"); end
        if (alu_op2_sel_bus !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op2_sel_bus mismatch"); end
        if (alu_op2_sel_lq !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op2_sel_lq mismatch"); end
        if (alu_sel_op2_neg !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_sel_op2_neg mismatch"); end
        if (alu_sel_op2_high !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_sel_op2_high mismatch"); end
        if (alu_core_R !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_core_R mismatch"); end
        if (alu_core_V !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_core_V mismatch"); end
        if (alu_core_S !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_core_S mismatch"); end

        // All tests passed
        $display("PASS: [REQ_OUTPUT_ENABLES]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_SELECTS =====
module tb_REQ_OPERAND_SELECTS;
    reg __req_done = 1'b0;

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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_oe mismatch: expected %b, got %b", ctl_alu_oe, alu_oe); end
            if (alu_shift_oe !== ctl_alu_shift_oe)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_shift_oe mismatch: expected %b, got %b", ctl_alu_shift_oe, alu_shift_oe); end
            if (alu_op2_oe !== ctl_alu_op2_oe)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op2_oe mismatch: expected %b, got %b", ctl_alu_op2_oe, alu_op2_oe); end
            if (alu_res_oe !== ctl_alu_res_oe)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_res_oe mismatch: expected %b, got %b", ctl_alu_res_oe, alu_res_oe); end
            if (alu_op1_oe !== ctl_alu_op1_oe)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op1_oe mismatch: expected %b, got %b", ctl_alu_op1_oe, alu_op1_oe); end
            if (alu_bs_oe !== ctl_alu_bs_oe)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_bs_oe mismatch: expected %b, got %b", ctl_alu_bs_oe, alu_bs_oe); end
            if (alu_op1_sel_bus !== ctl_alu_op1_sel_bus)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op1_sel_bus mismatch: expected %b, got %b", ctl_alu_op1_sel_bus, alu_op1_sel_bus); end
            if (alu_op1_sel_low !== ctl_alu_op1_sel_low)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op1_sel_low mismatch: expected %b, got %b", ctl_alu_op1_sel_low, alu_op1_sel_low); end
            if (alu_op1_sel_zero !== ctl_alu_op1_sel_zero)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op1_sel_zero mismatch: expected %b, got %b", ctl_alu_op1_sel_zero, alu_op1_sel_zero); end
            if (alu_op2_sel_zero !== ctl_alu_op2_sel_zero)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op2_sel_zero mismatch: expected %b, got %b", ctl_alu_op2_sel_zero, alu_op2_sel_zero); end
            if (alu_op2_sel_bus !== ctl_alu_op2_sel_bus)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op2_sel_bus mismatch: expected %b, got %b", ctl_alu_op2_sel_bus, alu_op2_sel_bus); end
            if (alu_op2_sel_lq !== ctl_alu_op2_sel_lq)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_op2_sel_lq mismatch: expected %b, got %b", ctl_alu_op2_sel_lq, alu_op2_sel_lq); end
            if (alu_sel_op2_neg !== ctl_alu_sel_op2_neg)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_sel_op2_neg mismatch: expected %b, got %b", ctl_alu_sel_op2_neg, alu_sel_op2_neg); end
            if (alu_sel_op2_high !== ctl_alu_sel_op2_high)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_sel_op2_high mismatch: expected %b, got %b", ctl_alu_sel_op2_high, alu_sel_op2_high); end
            if (alu_core_R !== ctl_alu_core_R)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_core_R mismatch: expected %b, got %b", ctl_alu_core_R, alu_core_R); end
            if (alu_core_V !== ctl_alu_core_V)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_core_V mismatch: expected %b, got %b", ctl_alu_core_V, alu_core_V); end
            if (alu_core_S !== ctl_alu_core_S)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] alu_core_S mismatch: expected %b, got %b", ctl_alu_core_S, alu_core_S); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_CORE_FLAGS =====
module tb_REQ_CORE_FLAGS;
    reg __req_done = 1'b0;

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

    // Task to check core flag outputs against expected values
    task check_core_flags(input logic exp_R, exp_V, exp_S);
        #1; // Allow propagation delay
        if (alu_core_R !== exp_R) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_R mismatch: expected %b, got %b", exp_R, alu_core_R); end
        end
        if (alu_core_V !== exp_V) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_V mismatch: expected %b, got %b", exp_V, alu_core_V); end
        end
        if (alu_core_S !== exp_S) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_S mismatch: expected %b, got %b", exp_S, alu_core_S); end
        end
    endtask

    // Task to apply core flag inputs and check outputs
    task apply_and_check_core(input logic R, V, S);
        ctl_alu_core_R = R;
        ctl_alu_core_V = V;
        ctl_alu_core_S = S;
        check_core_flags(R, V, S);
    endtask

    // Initial block for test execution
    initial begin
        // Initialize all inputs to 0
        set_all_inputs(1'b0);
        #1;

        // Scenario: alu_core_r_0
        apply_and_check_core(1'b0, 1'b0, 1'b0);

        // Scenario: alu_core_r_1
        apply_and_check_core(1'b1, 1'b0, 1'b0);

        // Scenario: alu_core_v_0
        apply_and_check_core(1'b0, 1'b0, 1'b0);

        // Scenario: alu_core_v_1
        apply_and_check_core(1'b0, 1'b1, 1'b0);

        // Scenario: alu_core_s_0
        apply_and_check_core(1'b0, 1'b0, 1'b0);

        // Scenario: alu_core_s_1
        apply_and_check_core(1'b0, 1'b0, 1'b1);

        // Scenario: all_low
        set_all_inputs(1'b0);
        check_core_flags(1'b0, 1'b0, 1'b0);

        // Scenario: all_high
        set_all_inputs(1'b1);
        check_core_flags(1'b1, 1'b1, 1'b1);

        // Scenario: alternating_0
        // Pattern: R=0, V=1, S=0
        apply_and_check_core(1'b0, 1'b1, 1'b0);

        // Scenario: alternating_1
        // Pattern: R=1, V=0, S=1
        apply_and_check_core(1'b1, 1'b0, 1'b1);

        // Additional check: Verify that other outputs are not affected by core flag changes
        // Set core flags to known state, change non-core inputs, verify core flags remain stable
        ctl_alu_core_R = 1'b1;
        ctl_alu_core_V = 1'b0;
        ctl_alu_core_S = 1'b1;
        ctl_alu_oe = 1'b1;
        ctl_alu_shift_oe = 1'b0;
        #1;
        if (alu_core_R !== 1'b1 || alu_core_V !== 1'b0 || alu_core_S !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] Core flags changed unexpectedly when non-core inputs toggled"); end
        end

        $display("PASS: [REQ_CORE_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module alu_select_combined_tb;
    tb_REQ_OUTPUT_ENABLES u_REQ_OUTPUT_ENABLES();
    tb_REQ_OPERAND_SELECTS u_REQ_OPERAND_SELECTS();
    tb_REQ_CORE_FLAGS u_REQ_CORE_FLAGS();

    initial begin
        wait (u_REQ_OUTPUT_ENABLES.__req_done && u_REQ_OPERAND_SELECTS.__req_done && u_REQ_CORE_FLAGS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
