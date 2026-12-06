`timescale 1ns/1ps

// ===== Requirement Group: REQ_OUTPUT_ENABLES =====
module tb_REQ_OUTPUT_ENABLES;
    reg __req_done = 1'b0;

    // DUT inputs (reg for driving)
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

    // DUT outputs (wire for monitoring)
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

    // Instantiate DUT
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
    task set_all_inputs;
        input val;
        begin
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
        end
    endtask

    // Task to check a single output against expected value
    task check_output;
        input actual;
        input expected;
        input [8*32:1] signal_name;
        begin
            if (actual !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Signal %s mismatch: expected %b, got %b",
                       signal_name, expected, actual); end
            end
        end
    endtask

    // Task to check all outputs against expected values
    task check_all_outputs;
        input exp_alu_oe;
        input exp_alu_shift_oe;
        input exp_alu_op2_oe;
        input exp_alu_res_oe;
        input exp_alu_op1_oe;
        input exp_alu_bs_oe;
        input exp_alu_op1_sel_bus;
        input exp_alu_op1_sel_low;
        input exp_alu_op1_sel_zero;
        input exp_alu_op2_sel_zero;
        input exp_alu_op2_sel_bus;
        input exp_alu_op2_sel_lq;
        input exp_alu_sel_op2_neg;
        input exp_alu_sel_op2_high;
        input exp_alu_core_R;
        input exp_alu_core_V;
        input exp_alu_core_S;
        begin
            #1; // Allow propagation delay
            check_output(alu_oe, exp_alu_oe, "alu_oe");
            check_output(alu_shift_oe, exp_alu_shift_oe, "alu_shift_oe");
            check_output(alu_op2_oe, exp_alu_op2_oe, "alu_op2_oe");
            check_output(alu_res_oe, exp_alu_res_oe, "alu_res_oe");
            check_output(alu_op1_oe, exp_alu_op1_oe, "alu_op1_oe");
            check_output(alu_bs_oe, exp_alu_bs_oe, "alu_bs_oe");
            check_output(alu_op1_sel_bus, exp_alu_op1_sel_bus, "alu_op1_sel_bus");
            check_output(alu_op1_sel_low, exp_alu_op1_sel_low, "alu_op1_sel_low");
            check_output(alu_op1_sel_zero, exp_alu_op1_sel_zero, "alu_op1_sel_zero");
            check_output(alu_op2_sel_zero, exp_alu_op2_sel_zero, "alu_op2_sel_zero");
            check_output(alu_op2_sel_bus, exp_alu_op2_sel_bus, "alu_op2_sel_bus");
            check_output(alu_op2_sel_lq, exp_alu_op2_sel_lq, "alu_op2_sel_lq");
            check_output(alu_sel_op2_neg, exp_alu_sel_op2_neg, "alu_sel_op2_neg");
            check_output(alu_sel_op2_high, exp_alu_sel_op2_high, "alu_sel_op2_high");
            check_output(alu_core_R, exp_alu_core_R, "alu_core_R");
            check_output(alu_core_V, exp_alu_core_V, "alu_core_V");
            check_output(alu_core_S, exp_alu_core_S, "alu_core_S");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs to 0
        set_all_inputs(1'b0);
        #10;

        // Test alu_oe_0 and alu_oe_1
        $display("Testing alu_oe_0 and alu_oe_1");
        set_all_inputs(1'b0);
        ctl_alu_oe = 1'b0;
        #1;
        check_output(alu_oe, 1'b0, "alu_oe");
        set_all_inputs(1'b0);
        ctl_alu_oe = 1'b1;
        #1;
        check_output(alu_oe, 1'b1, "alu_oe");

        // Test alu_shift_oe_0 and alu_shift_oe_1
        $display("Testing alu_shift_oe_0 and alu_shift_oe_1");
        set_all_inputs(1'b0);
        ctl_alu_shift_oe = 1'b0;
        #1;
        check_output(alu_shift_oe, 1'b0, "alu_shift_oe");
        set_all_inputs(1'b0);
        ctl_alu_shift_oe = 1'b1;
        #1;
        check_output(alu_shift_oe, 1'b1, "alu_shift_oe");

        // Test alu_op2_oe_0 and alu_op2_oe_1
        $display("Testing alu_op2_oe_0 and alu_op2_oe_1");
        set_all_inputs(1'b0);
        ctl_alu_op2_oe = 1'b0;
        #1;
        check_output(alu_op2_oe, 1'b0, "alu_op2_oe");
        set_all_inputs(1'b0);
        ctl_alu_op2_oe = 1'b1;
        #1;
        check_output(alu_op2_oe, 1'b1, "alu_op2_oe");

        // Test alu_res_oe_0 and alu_res_oe_1
        $display("Testing alu_res_oe_0 and alu_res_oe_1");
        set_all_inputs(1'b0);
        ctl_alu_res_oe = 1'b0;
        #1;
        check_output(alu_res_oe, 1'b0, "alu_res_oe");
        set_all_inputs(1'b0);
        ctl_alu_res_oe = 1'b1;
        #1;
        check_output(alu_res_oe, 1'b1, "alu_res_oe");

        // Test alu_op1_oe_0 and alu_op1_oe_1
        $display("Testing alu_op1_oe_0 and alu_op1_oe_1");
        set_all_inputs(1'b0);
        ctl_alu_op1_oe = 1'b0;
        #1;
        check_output(alu_op1_oe, 1'b0, "alu_op1_oe");
        set_all_inputs(1'b0);
        ctl_alu_op1_oe = 1'b1;
        #1;
        check_output(alu_op1_oe, 1'b1, "alu_op1_oe");

        // Test alu_bs_oe_0 and alu_bs_oe_1
        $display("Testing alu_bs_oe_0 and alu_bs_oe_1");
        set_all_inputs(1'b0);
        ctl_alu_bs_oe = 1'b0;
        #1;
        check_output(alu_bs_oe, 1'b0, "alu_bs_oe");
        set_all_inputs(1'b0);
        ctl_alu_bs_oe = 1'b1;
        #1;
        check_output(alu_bs_oe, 1'b1, "alu_bs_oe");

        // Test all_low scenario
        $display("Testing all_low");
        set_all_inputs(1'b0);
        check_all_outputs(
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0
        );

        // Test all_high scenario
        $display("Testing all_high");
        set_all_inputs(1'b1);
        check_all_outputs(
            1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
            1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
            1'b1, 1'b1, 1'b1, 1'b1, 1'b1
        );

        // Test alternating_0 pattern (even-indexed signals 0, odd-indexed 1)
        $display("Testing alternating_0");
        ctl_alu_oe = 1'b0;
        ctl_alu_shift_oe = 1'b1;
        ctl_alu_op2_oe = 1'b0;
        ctl_alu_res_oe = 1'b1;
        ctl_alu_op1_oe = 1'b0;
        ctl_alu_bs_oe = 1'b1;
        ctl_alu_op1_sel_bus = 1'b0;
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
        check_all_outputs(
            1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
            1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1,
            1'b0, 1'b1, 1'b0, 1'b1, 1'b0
        );

        // Test alternating_1 pattern (even-indexed signals 1, odd-indexed 0)
        $display("Testing alternating_1");
        ctl_alu_oe = 1'b1;
        ctl_alu_shift_oe = 1'b0;
        ctl_alu_op2_oe = 1'b1;
        ctl_alu_res_oe = 1'b0;
        ctl_alu_op1_oe = 1'b1;
        ctl_alu_bs_oe = 1'b0;
        ctl_alu_op1_sel_bus = 1'b1;
        ctl_alu_op1_sel_low = 1'b0;
        ctl_alu_op1_sel_zero = 1'b1;
        ctl_alu_op2_sel_zero = 1'b0;
        ctl_alu_op2_sel_bus = 1'b1;
        ctl_alu_op2_sel_lq = 1'b0;
        ctl_alu_sel_op2_neg = 1'b1;
        ctl_alu_sel_op2_high = 1'b0;
        ctl_alu_core_R = 1'b1;
        ctl_alu_core_V = 1'b0;
        ctl_alu_core_S = 1'b1;
        check_all_outputs(
            1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
            1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0,
            1'b1, 1'b0, 1'b1, 1'b0, 1'b1
        );

        // All tests passed
        $display("PASS: [REQ_OUTPUT_ENABLES]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_SELECTS =====
module tb_REQ_OPERAND_SELECTS;
    reg __req_done = 1'b0;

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
    task set_all_inputs;
        input integer val;
        begin
            ctl_alu_oe           = val[0];
            ctl_alu_shift_oe     = val[0];
            ctl_alu_op2_oe       = val[0];
            ctl_alu_res_oe       = val[0];
            ctl_alu_op1_oe       = val[0];
            ctl_alu_bs_oe        = val[0];
            ctl_alu_op1_sel_bus  = val[0];
            ctl_alu_op1_sel_low  = val[0];
            ctl_alu_op1_sel_zero = val[0];
            ctl_alu_op2_sel_zero = val[0];
            ctl_alu_op2_sel_bus  = val[0];
            ctl_alu_op2_sel_lq   = val[0];
            ctl_alu_sel_op2_neg  = val[0];
            ctl_alu_sel_op2_high = val[0];
            ctl_alu_core_R       = val[0];
            ctl_alu_core_V       = val[0];
            ctl_alu_core_S       = val[0];
        end
    endtask

    // Task to check a single output against expected value
    task check_output;
        input [8*32-1:0] name;
        input integer actual;
        input integer expected;
        begin
            if (actual !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] %0s mismatch: expected %0d, got %0d", name, expected, actual); end
            end
        end
    endtask

    // Task to check all operand-related outputs
    task check_operand_outputs;
        input integer exp_op1_sel_bus;
        input integer exp_op1_sel_low;
        input integer exp_op1_sel_zero;
        input integer exp_op2_sel_zero;
        input integer exp_op2_sel_bus;
        input integer exp_op2_sel_lq;
        input integer exp_sel_op2_neg;
        input integer exp_sel_op2_high;
        begin
            // Allow combinational propagation
            #1;
            check_output("alu_op1_sel_bus",  alu_op1_sel_bus,  exp_op1_sel_bus);
            check_output("alu_op1_sel_low",  alu_op1_sel_low,  exp_op1_sel_low);
            check_output("alu_op1_sel_zero", alu_op1_sel_zero, exp_op1_sel_zero);
            check_output("alu_op2_sel_zero", alu_op2_sel_zero, exp_op2_sel_zero);
            check_output("alu_op2_sel_bus",  alu_op2_sel_bus,  exp_op2_sel_bus);
            check_output("alu_op2_sel_lq",   alu_op2_sel_lq,   exp_op2_sel_lq);
            check_output("alu_sel_op2_neg",  alu_sel_op2_neg,  exp_sel_op2_neg);
            check_output("alu_sel_op2_high", alu_sel_op2_high, exp_sel_op2_high);
        end
    endtask

    // Task to test a single operand signal (0 and 1)
    task test_single_operand_signal;
        input [8*32-1:0] signal_name;
        reg [8*32-1:0] sig;
        begin
            sig = signal_name;

            // Test with value 0
            set_all_inputs(1);
            #1;
            case (sig)
                "alu_op1_sel_bus":  ctl_alu_op1_sel_bus  = 1'b0;
                "alu_op1_sel_low":  ctl_alu_op1_sel_low  = 1'b0;
                "alu_op1_sel_zero": ctl_alu_op1_sel_zero = 1'b0;
                "alu_op2_sel_zero": ctl_alu_op2_sel_zero = 1'b0;
                "alu_op2_sel_bus":  ctl_alu_op2_sel_bus  = 1'b0;
                "alu_op2_sel_lq":   ctl_alu_op2_sel_lq   = 1'b0;
                "alu_sel_op2_neg":  ctl_alu_sel_op2_neg  = 1'b0;
                "alu_sel_op2_high": ctl_alu_sel_op2_high = 1'b0;
                default: begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] Unknown signal name: %0s", sig); end
            endcase
            #1;
            case (sig)
                "alu_op1_sel_bus":  check_output(sig, alu_op1_sel_bus,  0);
                "alu_op1_sel_low":  check_output(sig, alu_op1_sel_low,  0);
                "alu_op1_sel_zero": check_output(sig, alu_op1_sel_zero, 0);
                "alu_op2_sel_zero": check_output(sig, alu_op2_sel_zero, 0);
                "alu_op2_sel_bus":  check_output(sig, alu_op2_sel_bus,  0);
                "alu_op2_sel_lq":   check_output(sig, alu_op2_sel_lq,   0);
                "alu_sel_op2_neg":  check_output(sig, alu_sel_op2_neg,  0);
                "alu_sel_op2_high": check_output(sig, alu_sel_op2_high, 0);
            endcase

            // Test with value 1
            set_all_inputs(0);
            #1;
            case (sig)
                "alu_op1_sel_bus":  ctl_alu_op1_sel_bus  = 1'b1;
                "alu_op1_sel_low":  ctl_alu_op1_sel_low  = 1'b1;
                "alu_op1_sel_zero": ctl_alu_op1_sel_zero = 1'b1;
                "alu_op2_sel_zero": ctl_alu_op2_sel_zero = 1'b1;
                "alu_op2_sel_bus":  ctl_alu_op2_sel_bus  = 1'b1;
                "alu_op2_sel_lq":   ctl_alu_op2_sel_lq   = 1'b1;
                "alu_sel_op2_neg":  ctl_alu_sel_op2_neg  = 1'b1;
                "alu_sel_op2_high": ctl_alu_sel_op2_high = 1'b1;
                default: begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] Unknown signal name: %0s", sig); end
            endcase
            #1;
            case (sig)
                "alu_op1_sel_bus":  check_output(sig, alu_op1_sel_bus,  1);
                "alu_op1_sel_low":  check_output(sig, alu_op1_sel_low,  1);
                "alu_op1_sel_zero": check_output(sig, alu_op1_sel_zero, 1);
                "alu_op2_sel_zero": check_output(sig, alu_op2_sel_zero, 1);
                "alu_op2_sel_bus":  check_output(sig, alu_op2_sel_bus,  1);
                "alu_op2_sel_lq":   check_output(sig, alu_op2_sel_lq,   1);
                "alu_sel_op2_neg":  check_output(sig, alu_sel_op2_neg,  1);
                "alu_sel_op2_high": check_output(sig, alu_sel_op2_high, 1);
            endcase
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs to 0
        set_all_inputs(0);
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
        set_all_inputs(0);
        #1;
        check_operand_outputs(0, 0, 0, 0, 0, 0, 0, 0);

        // ------------------------------------------------------------
        // Scenario: all_high
        // ------------------------------------------------------------
        set_all_inputs(1);
        #1;
        check_operand_outputs(1, 1, 1, 1, 1, 1, 1, 1);

        // ------------------------------------------------------------
        // Scenario: alternating_0
        // Pattern: operand signals = 0, others = 1
        // ------------------------------------------------------------
        set_all_inputs(1);
        ctl_alu_op1_sel_bus  = 1'b0;
        ctl_alu_op1_sel_low  = 1'b0;
        ctl_alu_op1_sel_zero = 1'b0;
        ctl_alu_op2_sel_zero = 1'b0;
        ctl_alu_op2_sel_bus  = 1'b0;
        ctl_alu_op2_sel_lq   = 1'b0;
        ctl_alu_sel_op2_neg  = 1'b0;
        ctl_alu_sel_op2_high = 1'b0;
        #1;
        check_operand_outputs(0, 0, 0, 0, 0, 0, 0, 0);

        // ------------------------------------------------------------
        // Scenario: alternating_1
        // Pattern: operand signals = 1, others = 0
        // ------------------------------------------------------------
        set_all_inputs(0);
        ctl_alu_op1_sel_bus  = 1'b1;
        ctl_alu_op1_sel_low  = 1'b1;
        ctl_alu_op1_sel_zero = 1'b1;
        ctl_alu_op2_sel_zero = 1'b1;
        ctl_alu_op2_sel_bus  = 1'b1;
        ctl_alu_op2_sel_lq   = 1'b1;
        ctl_alu_sel_op2_neg  = 1'b1;
        ctl_alu_sel_op2_high = 1'b1;
        #1;
        check_operand_outputs(1, 1, 1, 1, 1, 1, 1, 1);

        // All checks passed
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_R mismatch: expected %b, got %b", exp_R, alu_core_R); end
        end
        if (alu_core_V !== exp_V) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_V mismatch: expected %b, got %b", exp_V, alu_core_V); end
        end
        if (alu_core_S !== exp_S) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_S mismatch: expected %b, got %b", exp_S, alu_core_S); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] Non-core outputs affected by core inputs"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] Non-core outputs affected by core inputs"); end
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
