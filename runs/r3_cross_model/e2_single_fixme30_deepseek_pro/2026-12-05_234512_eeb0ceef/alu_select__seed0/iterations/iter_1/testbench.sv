// Self-checking testbench for alu_select module
// Tests all forwarding paths and corner cases per specification

module tb_alu_select;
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
        ctl_alu_oe           = val;
        ctl_alu_shift_oe     = val;
        ctl_alu_op2_oe       = val;
        ctl_alu_res_oe       = val;
        ctl_alu_op1_oe       = val;
        ctl_alu_bs_oe        = val;
        ctl_alu_op1_sel_bus  = val;
        ctl_alu_op1_sel_low  = val;
        ctl_alu_op1_sel_zero = val;
        ctl_alu_op2_sel_zero = val;
        ctl_alu_op2_sel_bus  = val;
        ctl_alu_op2_sel_lq   = val;
        ctl_alu_sel_op2_neg  = val;
        ctl_alu_sel_op2_high = val;
        ctl_alu_core_R       = val;
        ctl_alu_core_V       = val;
        ctl_alu_core_S       = val;
    endtask

    // Task to apply delay for propagation
    task apply_delay;
        #1;
    endtask

    // Task to check a single output against expected value
    // Accepts the actual value directly as a logic argument to avoid
    // function-return elaboration issues in Icarus Verilog.
    task check_output(
        input string signal_name,
        input logic actual,
        input logic expected,
        input string req_id
    );
        if (actual !== expected) begin
            $fatal(1, "FAIL [%s]: %s expected %b, got %b", req_id, signal_name, expected, actual);
        end
    endtask

    // Task to drive a specific input signal by name
    task drive_input(input string sig_name, input logic val);
        case (sig_name)
            "ctl_alu_oe":           ctl_alu_oe = val;
            "ctl_alu_shift_oe":     ctl_alu_shift_oe = val;
            "ctl_alu_op2_oe":       ctl_alu_op2_oe = val;
            "ctl_alu_res_oe":       ctl_alu_res_oe = val;
            "ctl_alu_op1_oe":       ctl_alu_op1_oe = val;
            "ctl_alu_bs_oe":        ctl_alu_bs_oe = val;
            "ctl_alu_op1_sel_bus":  ctl_alu_op1_sel_bus = val;
            "ctl_alu_op1_sel_low":  ctl_alu_op1_sel_low = val;
            "ctl_alu_op1_sel_zero": ctl_alu_op1_sel_zero = val;
            "ctl_alu_op2_sel_zero": ctl_alu_op2_sel_zero = val;
            "ctl_alu_op2_sel_bus":  ctl_alu_op2_sel_bus = val;
            "ctl_alu_op2_sel_lq":   ctl_alu_op2_sel_lq = val;
            "ctl_alu_sel_op2_neg":  ctl_alu_sel_op2_neg = val;
            "ctl_alu_sel_op2_high": ctl_alu_sel_op2_high = val;
            "ctl_alu_core_R":       ctl_alu_core_R = val;
            "ctl_alu_core_V":       ctl_alu_core_V = val;
            "ctl_alu_core_S":       ctl_alu_core_S = val;
            default: $fatal(1, "FAIL: Unknown input signal %s", sig_name);
        endcase
    endtask

    // Task to test a single signal with 0->1->0 sequence
    // Drives the named input and directly checks the corresponding output wire.
    task test_signal_0_1_0(
        input string signal_name,
        input string req_id
    );
        // Drive 0
        drive_input(signal_name, 1'b0);
        apply_delay;
        check_output_by_name(signal_name, 1'b0, req_id);

        // Drive 1
        drive_input(signal_name, 1'b1);
        apply_delay;
        check_output_by_name(signal_name, 1'b1, req_id);

        // Drive 0
        drive_input(signal_name, 1'b0);
        apply_delay;
        check_output_by_name(signal_name, 1'b0, req_id);
    endtask

    // Helper task to check output by signal name without using a function return.
    // Directly reads the DUT output wire and passes it to check_output.
    task check_output_by_name(
        input string sig_name,
        input logic expected,
        input string req_id
    );
        case (sig_name)
            "ctl_alu_oe":           check_output("alu_oe",           alu_oe,           expected, req_id);
            "ctl_alu_shift_oe":     check_output("alu_shift_oe",     alu_shift_oe,     expected, req_id);
            "ctl_alu_op2_oe":       check_output("alu_op2_oe",       alu_op2_oe,       expected, req_id);
            "ctl_alu_res_oe":       check_output("alu_res_oe",       alu_res_oe,       expected, req_id);
            "ctl_alu_op1_oe":       check_output("alu_op1_oe",       alu_op1_oe,       expected, req_id);
            "ctl_alu_bs_oe":        check_output("alu_bs_oe",        alu_bs_oe,        expected, req_id);
            "ctl_alu_op1_sel_bus":  check_output("alu_op1_sel_bus",  alu_op1_sel_bus,  expected, req_id);
            "ctl_alu_op1_sel_low":  check_output("alu_op1_sel_low",  alu_op1_sel_low,  expected, req_id);
            "ctl_alu_op1_sel_zero": check_output("alu_op1_sel_zero", alu_op1_sel_zero, expected, req_id);
            "ctl_alu_op2_sel_zero": check_output("alu_op2_sel_zero", alu_op2_sel_zero, expected, req_id);
            "ctl_alu_op2_sel_bus":  check_output("alu_op2_sel_bus",  alu_op2_sel_bus,  expected, req_id);
            "ctl_alu_op2_sel_lq":   check_output("alu_op2_sel_lq",   alu_op2_sel_lq,   expected, req_id);
            "ctl_alu_sel_op2_neg":  check_output("alu_sel_op2_neg",  alu_sel_op2_neg,  expected, req_id);
            "ctl_alu_sel_op2_high": check_output("alu_sel_op2_high", alu_sel_op2_high, expected, req_id);
            "ctl_alu_core_R":       check_output("alu_core_R",       alu_core_R,       expected, req_id);
            "ctl_alu_core_V":       check_output("alu_core_V",       alu_core_V,       expected, req_id);
            "ctl_alu_core_S":       check_output("alu_core_S",       alu_core_S,       expected, req_id);
            default: $fatal(1, "FAIL: Unknown signal name %s", sig_name);
        endcase
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs to 0
        set_all_inputs(1'b0);
        apply_delay;

        // ============================================
        // [REQ_OUTPUT_ENABLES] Tests
        // ============================================
        $display("Testing [REQ_OUTPUT_ENABLES]...");

        // Individual signal tests
        test_signal_0_1_0("ctl_alu_oe",       "REQ_OUTPUT_ENABLES");
        test_signal_0_1_0("ctl_alu_shift_oe", "REQ_OUTPUT_ENABLES");
        test_signal_0_1_0("ctl_alu_op2_oe",   "REQ_OUTPUT_ENABLES");
        test_signal_0_1_0("ctl_alu_res_oe",   "REQ_OUTPUT_ENABLES");
        test_signal_0_1_0("ctl_alu_op1_oe",   "REQ_OUTPUT_ENABLES");
        test_signal_0_1_0("ctl_alu_bs_oe",    "REQ_OUTPUT_ENABLES");

        // All low test
        set_all_inputs(1'b0);
        apply_delay;
        check_output("alu_oe",       alu_oe,       1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_shift_oe", alu_shift_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_op2_oe",   alu_op2_oe,   1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_res_oe",   alu_res_oe,   1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_op1_oe",   alu_op1_oe,   1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_bs_oe",    alu_bs_oe,    1'b0, "REQ_OUTPUT_ENABLES");

        // All high test
        set_all_inputs(1'b1);
        apply_delay;
        check_output("alu_oe",       alu_oe,       1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_shift_oe", alu_shift_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_op2_oe",   alu_op2_oe,   1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_res_oe",   alu_res_oe,   1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_op1_oe",   alu_op1_oe,   1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_bs_oe",    alu_bs_oe,    1'b1, "REQ_OUTPUT_ENABLES");

        // Alternating pattern tests for output enables
        $display("Testing [REQ_OUTPUT_ENABLES] alternating patterns...");
        set_all_inputs(1'b0);
        apply_delay;

        // Alternating 1: 101010
        ctl_alu_oe       = 1'b0;
        ctl_alu_shift_oe = 1'b1;
        ctl_alu_op2_oe   = 1'b0;
        ctl_alu_res_oe   = 1'b1;
        ctl_alu_op1_oe   = 1'b0;
        ctl_alu_bs_oe    = 1'b1;
        apply_delay;
        check_output("alu_oe",       alu_oe,       1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_shift_oe", alu_shift_oe, 1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_op2_oe",   alu_op2_oe,   1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_res_oe",   alu_res_oe,   1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_op1_oe",   alu_op1_oe,   1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_bs_oe",    alu_bs_oe,    1'b1, "REQ_OUTPUT_ENABLES");

        // Alternating 0: 010101
        ctl_alu_oe       = 1'b1;
        ctl_alu_shift_oe = 1'b0;
        ctl_alu_op2_oe   = 1'b1;
        ctl_alu_res_oe   = 1'b0;
        ctl_alu_op1_oe   = 1'b1;
        ctl_alu_bs_oe    = 1'b0;
        apply_delay;
        check_output("alu_oe",       alu_oe,       1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_shift_oe", alu_shift_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_op2_oe",   alu_op2_oe,   1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_res_oe",   alu_res_oe,   1'b0, "REQ_OUTPUT_ENABLES");
        check_output("alu_op1_oe",   alu_op1_oe,   1'b1, "REQ_OUTPUT_ENABLES");
        check_output("alu_bs_oe",    alu_bs_oe,    1'b0, "REQ_OUTPUT_ENABLES");

        // ============================================
        // [REQ_OPERAND_SELECTS] Tests
        // ============================================
        $display("Testing [REQ_OPERAND_SELECTS]...");

        // Reset all to 0
        set_all_inputs(1'b0);
        apply_delay;

        // Individual signal tests
        test_signal_0_1_0("ctl_alu_op1_sel_bus",  "REQ_OPERAND_SELECTS");
        test_signal_0_1_0("ctl_alu_op1_sel_low",  "REQ_OPERAND_SELECTS");
        test_signal_0_1_0("ctl_alu_op1_sel_zero", "REQ_OPERAND_SELECTS");
        test_signal_0_1_0("ctl_alu_op2_sel_zero", "REQ_OPERAND_SELECTS");
        test_signal_0_1_0("ctl_alu_op2_sel_bus",  "REQ_OPERAND_SELECTS");
        test_signal_0_1_0("ctl_alu_op2_sel_lq",   "REQ_OPERAND_SELECTS");
        test_signal_0_1_0("ctl_alu_sel_op2_neg",  "REQ_OPERAND_SELECTS");
        test_signal_0_1_0("ctl_alu_sel_op2_high", "REQ_OPERAND_SELECTS");

        // All low test for operand selects
        set_all_inputs(1'b0);
        apply_delay;
        check_output("alu_op1_sel_bus",  alu_op1_sel_bus,  1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_low",  alu_op1_sel_low,  1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_zero", alu_op1_sel_zero, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_zero", alu_op2_sel_zero, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_bus",  alu_op2_sel_bus,  1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_lq",   alu_op2_sel_lq,   1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_neg",  alu_sel_op2_neg,  1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_high", alu_sel_op2_high, 1'b0, "REQ_OPERAND_SELECTS");

        // All high test for operand selects
        set_all_inputs(1'b1);
        apply_delay;
        check_output("alu_op1_sel_bus",  alu_op1_sel_bus,  1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_low",  alu_op1_sel_low,  1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_zero", alu_op1_sel_zero, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_zero", alu_op2_sel_zero, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_bus",  alu_op2_sel_bus,  1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_lq",   alu_op2_sel_lq,   1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_neg",  alu_sel_op2_neg,  1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_high", alu_sel_op2_high, 1'b1, "REQ_OPERAND_SELECTS");

        // Alternating pattern tests for operand selects
        $display("Testing [REQ_OPERAND_SELECTS] alternating patterns...");
        set_all_inputs(1'b0);
        apply_delay;

        // Alternating 1: 10101010
        ctl_alu_op1_sel_bus  = 1'b1;
        ctl_alu_op1_sel_low  = 1'b0;
        ctl_alu_op1_sel_zero = 1'b1;
        ctl_alu_op2_sel_zero = 1'b0;
        ctl_alu_op2_sel_bus  = 1'b1;
        ctl_alu_op2_sel_lq   = 1'b0;
        ctl_alu_sel_op2_neg  = 1'b1;
        ctl_alu_sel_op2_high = 1'b0;
        apply_delay;
        check_output("alu_op1_sel_bus",  alu_op1_sel_bus,  1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_low",  alu_op1_sel_low,  1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_zero", alu_op1_sel_zero, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_zero", alu_op2_sel_zero, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_bus",  alu_op2_sel_bus,  1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_lq",   alu_op2_sel_lq,   1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_neg",  alu_sel_op2_neg,  1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_high", alu_sel_op2_high, 1'b0, "REQ_OPERAND_SELECTS");

        // Alternating 0: 01010101
        ctl_alu_op1_sel_bus  = 1'b0;
        ctl_alu_op1_sel_low  = 1'b1;
        ctl_alu_op1_sel_zero = 1'b0;
        ctl_alu_op2_sel_zero = 1'b1;
        ctl_alu_op2_sel_bus  = 1'b0;
        ctl_alu_op2_sel_lq   = 1'b1;
        ctl_alu_sel_op2_neg  = 1'b0;
        ctl_alu_sel_op2_high = 1'b1;
        apply_delay;
        check_output("alu_op1_sel_bus",  alu_op1_sel_bus,  1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_low",  alu_op1_sel_low,  1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op1_sel_zero", alu_op1_sel_zero, 1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_zero", alu_op2_sel_zero, 1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_bus",  alu_op2_sel_bus,  1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_op2_sel_lq",   alu_op2_sel_lq,   1'b1, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_neg",  alu_sel_op2_neg,  1'b0, "REQ_OPERAND_SELECTS");
        check_output("alu_sel_op2_high", alu_sel_op2_high, 1'b1, "REQ_OPERAND_SELECTS");

        // ============================================
        // [REQ_CORE_FLAGS] Tests
        // ============================================
        $display("Testing [REQ_CORE_FLAGS]...");

        // Reset all to 0
        set_all_inputs(1'b0);
        apply_delay;

        // Individual signal tests
        test_signal_0_1_0("ctl_alu_core_R", "REQ_CORE_FLAGS");
        test_signal_0_1_0("ctl_alu_core_V", "REQ_CORE_FLAGS");
        test_signal_0_1_0("ctl_alu_core_S", "REQ_CORE_FLAGS");

        // All low test for core flags
        set_all_inputs(1'b0);
        apply_delay;
        check_output("alu_core_R", alu_core_R, 1'b0, "REQ_CORE_FLAGS");
        check_output("alu_core_V", alu_core_V, 1'b0, "REQ_CORE_FLAGS");
        check_output("alu_core_S", alu_core_S, 1'b0, "REQ_CORE_FLAGS");

        // All high test for core flags
        set_all_inputs(1'b1);
        apply_delay;
        check_output("alu_core_R", alu_core_R, 1'b1, "REQ_CORE_FLAGS");
        check_output("alu_core_V", alu_core_V, 1'b1, "REQ_CORE_FLAGS");
        check_output("alu_core_S", alu_core_S, 1'b1, "REQ_CORE_FLAGS");

        // Alternating pattern tests for core flags
        $display("Testing [REQ_CORE_FLAGS] alternating patterns...");
        set_all_inputs(1'b0);
        apply_delay;

        // Alternating 1: 101
        ctl_alu_core_R = 1'b1;
        ctl_alu_core_V = 1'b0;
        ctl_alu_core_S = 1'b1;
        apply_delay;
        check_output("alu_core_R", alu_core_R, 1'b1, "REQ_CORE_FLAGS");
        check_output("alu_core_V", alu_core_V, 1'b0, "REQ_CORE_FLAGS");
        check_output("alu_core_S", alu_core_S, 1'b1, "REQ_CORE_FLAGS");

        // Alternating 0: 010
        ctl_alu_core_R = 1'b0;
        ctl_alu_core_V = 1'b1;
        ctl_alu_core_S = 1'b0;
        apply_delay;
        check_output("alu_core_R", alu_core_R, 1'b0, "REQ_CORE_FLAGS");
        check_output("alu_core_V", alu_core_V, 1'b1, "REQ_CORE_FLAGS");
        check_output("alu_core_S", alu_core_S, 1'b0, "REQ_CORE_FLAGS");

        // ============================================
        // Corner case: Rapid toggling
        // ============================================
        $display("Testing rapid toggling...");
        repeat (5) begin
            ctl_alu_oe = 1'b1;
            #1;
            check_output("alu_oe", alu_oe, 1'b1, "REQ_OUTPUT_ENABLES");
            ctl_alu_oe = 1'b0;
            #1;
            check_output("alu_oe", alu_oe, 1'b0, "REQ_OUTPUT_ENABLES");
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
