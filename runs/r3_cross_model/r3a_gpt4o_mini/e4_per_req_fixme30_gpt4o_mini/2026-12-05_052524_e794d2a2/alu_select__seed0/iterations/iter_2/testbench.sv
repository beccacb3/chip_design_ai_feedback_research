`timescale 1ns/1ps

// ===== Requirement Group: REQ_OUTPUT_ENABLES =====
module tb_REQ_OUTPUT_ENABLES;
    reg __req_done = 1'b0;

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
        input reg expected_value;
        input reg actual_value;
        input string signal_name;
        begin
            if (expected_value !== actual_value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] Expected %0b for %s, got %0b", expected_value, signal_name, actual_value); end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize all inputs to known state
        ctl_alu_oe = 0; ctl_alu_shift_oe = 0; ctl_alu_op2_oe = 0; ctl_alu_res_oe = 0; 
        ctl_alu_op1_oe = 0; ctl_alu_bs_oe = 0;
        ctl_alu_op1_sel_bus = 0; ctl_alu_op1_sel_low = 0; ctl_alu_op1_sel_zero = 0;
        ctl_alu_op2_sel_zero = 0; ctl_alu_op2_sel_bus = 0; ctl_alu_op2_sel_lq = 0;
        ctl_alu_sel_op2_neg = 0; ctl_alu_sel_op2_high = 0;
        ctl_alu_core_R = 0; ctl_alu_core_V = 0; ctl_alu_core_S = 0;

        // Case 1: All outputs low
        #1; // Wait for a delta cycle
        check_output(0, alu_oe, "alu_oe");
        check_output(0, alu_shift_oe, "alu_shift_oe");
        check_output(0, alu_op2_oe, "alu_op2_oe");
        check_output(0, alu_res_oe, "alu_res_oe");
        check_output(0, alu_op1_oe, "alu_op1_oe");
        check_output(0, alu_bs_oe, "alu_bs_oe");

        // Case 2: All outputs high
        ctl_alu_oe = 1; ctl_alu_shift_oe = 1; ctl_alu_op2_oe = 1; ctl_alu_res_oe = 1; 
        ctl_alu_op1_oe = 1; ctl_alu_bs_oe = 1;
        #1; // Wait for a delta cycle
        check_output(1, alu_oe, "alu_oe");
        check_output(1, alu_shift_oe, "alu_shift_oe");
        check_output(1, alu_op2_oe, "alu_op2_oe");
        check_output(1, alu_res_oe, "alu_res_oe");
        check_output(1, alu_op1_oe, "alu_op1_oe");
        check_output(1, alu_bs_oe, "alu_bs_oe");

        // Case 3: Alternating 0s and 1s
        ctl_alu_oe = 0; ctl_alu_shift_oe = 1; ctl_alu_op2_oe = 0; ctl_alu_res_oe = 1; 
        ctl_alu_op1_oe = 0; ctl_alu_bs_oe = 1;
        #1; // Wait for a delta cycle
        check_output(0, alu_oe, "alu_oe");
        check_output(1, alu_shift_oe, "alu_shift_oe");
        check_output(0, alu_op2_oe, "alu_op2_oe");
        check_output(1, alu_res_oe, "alu_res_oe");
        check_output(0, alu_op1_oe, "alu_op1_oe");
        check_output(1, alu_bs_oe, "alu_bs_oe");

        // Case 4: Alternating 1s and 0s
        ctl_alu_oe = 1; ctl_alu_shift_oe = 0; ctl_alu_op2_oe = 1; ctl_alu_res_oe = 0; 
        ctl_alu_op1_oe = 1; ctl_alu_bs_oe = 0;
        #1; // Wait for a delta cycle
        check_output(1, alu_oe, "alu_oe");
        check_output(0, alu_shift_oe, "alu_shift_oe");
        check_output(1, alu_op2_oe, "alu_op2_oe");
        check_output(0, alu_res_oe, "alu_res_oe");
        check_output(1, alu_op1_oe, "alu_op1_oe");
        check_output(0, alu_bs_oe, "alu_bs_oe");

        // Case 5: Random values
        ctl_alu_oe = 1; ctl_alu_shift_oe = 0; ctl_alu_op2_oe = 1; ctl_alu_res_oe = 1; 
        ctl_alu_op1_oe = 0; ctl_alu_bs_oe = 1;
        #1; // Wait for a delta cycle
        check_output(1, alu_oe, "alu_oe");
        check_output(0, alu_shift_oe, "alu_shift_oe");
        check_output(1, alu_op2_oe, "alu_op2_oe");
        check_output(1, alu_res_oe, "alu_res_oe");
        check_output(0, alu_op1_oe, "alu_op1_oe");
        check_output(1, alu_bs_oe, "alu_bs_oe");

        // All tests passed
        $display("PASS: [REQ_OUTPUT_ENABLES]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_CORE_FLAGS =====
module tb_REQ_CORE_FLAGS;
    reg __req_done = 1'b0;

    // DUT signals
    reg ctl_alu_core_R;
    reg ctl_alu_core_V;
    reg ctl_alu_core_S;
    wire alu_core_R;
    wire alu_core_V;
    wire alu_core_S;

    // Instantiate the DUT
    alu_select dut (
        .ctl_alu_core_R(ctl_alu_core_R),
        .ctl_alu_core_V(ctl_alu_core_V),
        .ctl_alu_core_S(ctl_alu_core_S),
        .alu_core_R(alu_core_R),
        .alu_core_V(alu_core_V),
        .alu_core_S(alu_core_S)
    );

    // Task to check output against expected value
    task check_output(input logic expected_R, input logic expected_V, input logic expected_S);
        if (alu_core_R !== expected_R) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] Expected alu_core_R = %0b, got %0b", expected_R, alu_core_R); end
        end
        if (alu_core_V !== expected_V) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] Expected alu_core_V = %0b, got %0b", expected_V, alu_core_V); end
        end
        if (alu_core_S !== expected_S) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] Expected alu_core_S = %0b, got %0b", expected_S, alu_core_S); end
        end
    endtask

    initial begin
        // Test cases
        // Test case: alu_core_r_0
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b0, 1'b0, 1'b0);

        // Test case: alu_core_r_1
        ctl_alu_core_R = 1'b1; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b1, 1'b0, 1'b0);

        // Test case: alu_core_v_0
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b0, 1'b0, 1'b0);

        // Test case: alu_core_v_1
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b1; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b0, 1'b1, 1'b0);

        // Test case: alu_core_s_0
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b0, 1'b0, 1'b0);

        // Test case: alu_core_s_1
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b1;
        #1 check_output(1'b0, 1'b0, 1'b1);

        // Test case: all_low
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b0, 1'b0, 1'b0);

        // Test case: all_high
        ctl_alu_core_R = 1'b1; ctl_alu_core_V = 1'b1; ctl_alu_core_S = 1'b1;
        #1 check_output(1'b1, 1'b1, 1'b1);

        // Test case: alternating_0
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b1; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b0, 1'b1, 1'b0);
        ctl_alu_core_R = 1'b1; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b1;
        #1 check_output(1'b1, 1'b0, 1'b1);

        // Test case: alternating_1
        ctl_alu_core_R = 1'b1; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b1;
        #1 check_output(1'b1, 1'b0, 1'b1);
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b1; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b0, 1'b1, 1'b0);

        // If all tests pass
        $display("PASS: [REQ_CORE_FLAGS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module alu_select_combined_tb;
    tb_REQ_OUTPUT_ENABLES u_REQ_OUTPUT_ENABLES();
    tb_REQ_CORE_FLAGS u_REQ_CORE_FLAGS();

    initial begin
        wait (u_REQ_OUTPUT_ENABLES.__req_done && u_REQ_CORE_FLAGS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
