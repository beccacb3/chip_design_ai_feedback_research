// Self-checking testbench for alu_select module
// Tests all input-to-output forwarding with corner cases
// Uses procedural checks and $fatal for failures

module tb_alu_select;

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

    // Delay for signal propagation
    `define WAIT_DELAY #1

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
    task check_output(input wire actual, input logic expected, input string signal_name, input string req_id);
        `WAIT_DELAY;
        if (actual !== expected) begin
            $fatal(1, "FAIL [%s]: %s expected %b, got %b", req_id, signal_name, expected, actual);
        end
    endtask

    // Task to check all output enable signals
    task check_output_enables(input logic [5:0] expected);
        check_output(alu_oe, expected[5], "alu_oe", "REQ_OUTPUT_ENABLES");
        check_output(alu_shift_oe, expected[4], "alu_shift_oe", "REQ_OUTPUT_ENABLES");
        check_output(alu_op2_oe, expected[3], "alu_op2_oe", "REQ_OUTPUT_ENABLES");
        check_output(alu_res_oe, expected[2], "alu_res_oe", "REQ_OUTPUT_ENABLES");
        check_output(alu_op1_oe, expected[1], "alu_op1_oe", "REQ_OUTPUT_ENABLES");
        check_output(alu_bs_oe, expected[0], "alu_bs_oe", "REQ_OUTPUT_ENABLES");
    endtask

    // Task to check all operand select signals
    task check_operand_selects(input logic [7:0] expected);
        check_output(alu_op1_sel_bus, expected[7], "alu_op1_sel_bus", "REQ_OPERAND_SELECTS");
        check_output(alu_op1_sel_low, expected[6], "alu_op1_sel_low", "REQ_OPERAND_SELECTS");
        check_output(alu_op1_sel_zero, expected[5], "alu_op1_sel_zero", "REQ_OPERAND_SELECTS");
        check_output(alu_op2_sel_zero, expected[4], "alu_op2_sel_zero", "REQ_OPERAND_SELECTS");
        check_output(alu_op2_sel_bus, expected[3], "alu_op2_sel_bus", "REQ_OPERAND_SELECTS");
        check_output(alu_op2_sel_lq, expected[2], "alu_op2_sel_lq", "REQ_OPERAND_SELECTS");
        check_output(alu_sel_op2_neg, expected[1], "alu_sel_op2_neg", "REQ_OPERAND_SELECTS");
        check_output(alu_sel_op2_high, expected[0], "alu_sel_op2_high", "REQ_OPERAND_SELECTS");
    endtask

    // Task to check all core flag signals
    task check_core_flags(input logic [2:0] expected);
        check_output(alu_core_R, expected[2], "alu_core_R", "REQ_CORE_FLAGS");
        check_output(alu_core_V, expected[1], "alu_core_V", "REQ_CORE_FLAGS");
        check_output(alu_core_S, expected[0], "alu_core_S", "REQ_CORE_FLAGS");
    endtask

    // Task to test individual signal toggling for output enables
    task test_output_enable_single(input string signal_name, input integer bit_idx);
        logic [5:0] expected_val;
        // Test 0
        set_all_inputs(1'b0);
        case (bit_idx)
            5: ctl_alu_oe = 1'b0;
            4: ctl_alu_shift_oe = 1'b0;
            3: ctl_alu_op2_oe = 1'b0;
            2: ctl_alu_res_oe = 1'b0;
            1: ctl_alu_op1_oe = 1'b0;
            0: ctl_alu_bs_oe = 1'b0;
        endcase
        expected_val = 6'b000000;
        check_output_enables(expected_val);

        // Test 1
        set_all_inputs(1'b0);
        case (bit_idx)
            5: ctl_alu_oe = 1'b1;
            4: ctl_alu_shift_oe = 1'b1;
            3: ctl_alu_op2_oe = 1'b1;
            2: ctl_alu_res_oe = 1'b1;
            1: ctl_alu_op1_oe = 1'b1;
            0: ctl_alu_bs_oe = 1'b1;
        endcase
        expected_val = 6'b000000;
        expected_val[bit_idx] = 1'b1;
        check_output_enables(expected_val);
    endtask

    // Task to test individual signal toggling for operand selects
    task test_operand_select_single(input string signal_name, input integer bit_idx);
        logic [7:0] expected_val;
        // Test 0
        set_all_inputs(1'b0);
        case (bit_idx)
            7: ctl_alu_op1_sel_bus = 1'b0;
            6: ctl_alu_op1_sel_low = 1'b0;
            5: ctl_alu_op1_sel_zero = 1'b0;
            4: ctl_alu_op2_sel_zero = 1'b0;
            3: ctl_alu_op2_sel_bus = 1'b0;
            2: ctl_alu_op2_sel_lq = 1'b0;
            1: ctl_alu_sel_op2_neg = 1'b0;
            0: ctl_alu_sel_op2_high = 1'b0;
        endcase
        expected_val = 8'b00000000;
        check_operand_selects(expected_val);

        // Test 1
        set_all_inputs(1'b0);
        case (bit_idx)
            7: ctl_alu_op1_sel_bus = 1'b1;
            6: ctl_alu_op1_sel_low = 1'b1;
            5: ctl_alu_op1_sel_zero = 1'b1;
            4: ctl_alu_op2_sel_zero = 1'b1;
            3: ctl_alu_op2_sel_bus = 1'b1;
            2: ctl_alu_op2_sel_lq = 1'b1;
            1: ctl_alu_sel_op2_neg = 1'b1;
            0: ctl_alu_sel_op2_high = 1'b1;
        endcase
        expected_val = 8'b00000000;
        expected_val[bit_idx] = 1'b1;
        check_operand_selects(expected_val);
    endtask

    // Task to test individual signal toggling for core flags
    task test_core_flag_single(input string signal_name, input integer bit_idx);
        logic [2:0] expected_val;
        // Test 0
        set_all_inputs(1'b0);
        case (bit_idx)
            2: ctl_alu_core_R = 1'b0;
            1: ctl_alu_core_V = 1'b0;
            0: ctl_alu_core_S = 1'b0;
        endcase
        expected_val = 3'b000;
        check_core_flags(expected_val);

        // Test 1
        set_all_inputs(1'b0);
        case (bit_idx)
            2: ctl_alu_core_R = 1'b1;
            1: ctl_alu_core_V = 1'b1;
            0: ctl_alu_core_S = 1'b1;
        endcase
        expected_val = 3'b000;
        expected_val[bit_idx] = 1'b1;
        check_core_flags(expected_val);
    endtask

    // Main test sequence
    initial begin
        integer i;

        $display("Starting alu_select testbench...");

        // Initialize all inputs to 0
        set_all_inputs(1'b0);
        `WAIT_DELAY;

        // ============================================
        // [REQ_OUTPUT_ENABLES] Tests
        // ============================================
        $display("Testing [REQ_OUTPUT_ENABLES]...");

        // Test each output enable signal individually (0 and 1)
        test_output_enable_single("alu_oe", 5);
        test_output_enable_single("alu_shift_oe", 4);
        test_output_enable_single("alu_op2_oe", 3);
        test_output_enable_single("alu_res_oe", 2);
        test_output_enable_single("alu_op1_oe", 1);
        test_output_enable_single("alu_bs_oe", 0);

        // All low
        set_all_inputs(1'b0);
        check_output_enables(6'b000000);

        // All high
        set_all_inputs(1'b1);
        check_output_enables(6'b111111);

        // Alternating pattern 0: 010101
        set_all_inputs(1'b0);
        ctl_alu_oe = 1'b0;
        ctl_alu_shift_oe = 1'b1;
        ctl_alu_op2_oe = 1'b0;
        ctl_alu_res_oe = 1'b1;
        ctl_alu_op1_oe = 1'b0;
        ctl_alu_bs_oe = 1'b1;
        check_output_enables(6'b010101);

        // Alternating pattern 1: 101010
        set_all_inputs(1'b0);
        ctl_alu_oe = 1'b1;
        ctl_alu_shift_oe = 1'b0;
        ctl_alu_op2_oe = 1'b1;
        ctl_alu_res_oe = 1'b0;
        ctl_alu_op1_oe = 1'b1;
        ctl_alu_bs_oe = 1'b0;
        check_output_enables(6'b101010);

        // ============================================
        // [REQ_OPERAND_SELECTS] Tests
        // ============================================
        $display("Testing [REQ_OPERAND_SELECTS]...");

        // Test each operand select signal individually (0 and 1)
        test_operand_select_single("alu_op1_sel_bus", 7);
        test_operand_select_single("alu_op1_sel_low", 6);
        test_operand_select_single("alu_op1_sel_zero", 5);
        test_operand_select_single("alu_op2_sel_zero", 4);
        test_operand_select_single("alu_op2_sel_bus", 3);
        test_operand_select_single("alu_op2_sel_lq", 2);
        test_operand_select_single("alu_sel_op2_neg", 1);
        test_operand_select_single("alu_sel_op2_high", 0);

        // All low
        set_all_inputs(1'b0);
        check_operand_selects(8'b00000000);

        // All high
        set_all_inputs(1'b1);
        check_operand_selects(8'b11111111);

        // Alternating pattern 0: 01010101
        set_all_inputs(1'b0);
        ctl_alu_op1_sel_bus = 1'b0;
        ctl_alu_op1_sel_low = 1'b1;
        ctl_alu_op1_sel_zero = 1'b0;
        ctl_alu_op2_sel_zero = 1'b1;
        ctl_alu_op2_sel_bus = 1'b0;
        ctl_alu_op2_sel_lq = 1'b1;
        ctl_alu_sel_op2_neg = 1'b0;
        ctl_alu_sel_op2_high = 1'b1;
        check_operand_selects(8'b01010101);

        // Alternating pattern 1: 10101010
        set_all_inputs(1'b0);
        ctl_alu_op1_sel_bus = 1'b1;
        ctl_alu_op1_sel_low = 1'b0;
        ctl_alu_op1_sel_zero = 1'b1;
        ctl_alu_op2_sel_zero = 1'b0;
        ctl_alu_op2_sel_bus = 1'b1;
        ctl_alu_op2_sel_lq = 1'b0;
        ctl_alu_sel_op2_neg = 1'b1;
        ctl_alu_sel_op2_high = 1'b0;
        check_operand_selects(8'b10101010);

        // ============================================
        // [REQ_CORE_FLAGS] Tests
        // ============================================
        $display("Testing [REQ_CORE_FLAGS]...");

        // Test each core flag signal individually (0 and 1)
        test_core_flag_single("alu_core_R", 2);
        test_core_flag_single("alu_core_V", 1);
        test_core_flag_single("alu_core_S", 0);

        // All low
        set_all_inputs(1'b0);
        check_core_flags(3'b000);

        // All high
        set_all_inputs(1'b1);
        check_core_flags(3'b111);

        // Alternating pattern 0: 010
        set_all_inputs(1'b0);
        ctl_alu_core_R = 1'b0;
        ctl_alu_core_V = 1'b1;
        ctl_alu_core_S = 1'b0;
        check_core_flags(3'b010);

        // Alternating pattern 1: 101
        set_all_inputs(1'b0);
        ctl_alu_core_R = 1'b1;
        ctl_alu_core_V = 1'b0;
        ctl_alu_core_S = 1'b1;
        check_core_flags(3'b101);

        // ============================================
        // Cross-domain isolation test
        // ============================================
        $display("Testing cross-domain isolation...");

        // Verify that output enable changes don't affect operand selects or core flags
        set_all_inputs(1'b0);
        ctl_alu_oe = 1'b1;
        ctl_alu_shift_oe = 1'b1;
        `WAIT_DELAY;
        check_operand_selects(8'b00000000);
        check_core_flags(3'b000);

        // Verify that operand select changes don't affect output enables or core flags
        set_all_inputs(1'b0);
        ctl_alu_op1_sel_bus = 1'b1;
        ctl_alu_op2_sel_lq = 1'b1;
        `WAIT_DELAY;
        check_output_enables(6'b000000);
        check_core_flags(3'b000);

        // Verify that core flag changes don't affect output enables or operand selects
        set_all_inputs(1'b0);
        ctl_alu_core_R = 1'b1;
        ctl_alu_core_V = 1'b1;
        ctl_alu_core_S = 1'b1;
        `WAIT_DELAY;
        check_output_enables(6'b000000);
        check_operand_selects(8'b00000000);

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
