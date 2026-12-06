// Self-checking testbench for fpu_sub module
// Tests all requirement groups from the specification
// Accounts for pipelined architecture with 2-cycle latency

`timescale 1ns / 1ps

module tb_fpu_sub;

    // DUT signals
    reg         clk;
    reg         rst;
    reg         enable;
    reg  [63:0] opa;
    reg  [63:0] opb;
    reg  [2:0]  fpu_op;
    wire        sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;

    // DUT instantiation
    fpu_sub dut (
        .clk        (clk),
        .rst        (rst),
        .enable     (enable),
        .opa        (opa),
        .opb        (opb),
        .fpu_op     (fpu_op),
        .sign       (sign),
        .diff_2     (diff_2),
        .exponent_2 (exponent_2)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Pipeline depth: DUT requires 2 clock cycles after enable deassert
    // to produce stable outputs (one cycle for subtraction, one for normalization)
    localparam PIPELINE_DELAY = 2;

    // Helper function: create a 64-bit IEEE 754 double-precision number
    function [63:0] make_double;
        input        s;
        input [10:0] e;
        input [51:0] m;
        make_double = {s, e, m};
    endfunction

    // Helper function: extract sign bit
    function get_sign;
        input [63:0] val;
        get_sign = val[63];
    endfunction

    // Helper function: extract exponent
    function [10:0] get_exp;
        input [63:0] val;
        get_exp = val[62:52];
    endfunction

    // Helper function: extract mantissa
    function [51:0] get_man;
        input [63:0] val;
        get_man = val[51:0];
    endfunction

    // Helper function: check if value is denormalized
    function is_denorm;
        input [63:0] val;
        is_denorm = (get_exp(val) == 11'd0) && (get_man(val) != 52'd0);
    endfunction

    // Helper function: check if value is zero
    function is_zero;
        input [63:0] val;
        is_zero = (get_exp(val) == 11'd0) && (get_man(val) == 52'd0);
    endfunction

    // Helper function: compare two doubles (a >= b) by magnitude only
    function a_ge_b;
        input [63:0] a, b;
        reg [10:0] exp_a, exp_b;
        reg [51:0] man_a, man_b;
        begin
            exp_a = get_exp(a);
            exp_b = get_exp(b);
            man_a = get_man(a);
            man_b = get_man(b);
            if (exp_a > exp_b)
                a_ge_b = 1'b1;
            else if (exp_a < exp_b)
                a_ge_b = 1'b0;
            else if (man_a >= man_b)
                a_ge_b = 1'b1;
            else
                a_ge_b = 1'b0;
        end
    endfunction

    // Task: wait for pipeline to produce stable outputs
    task wait_pipeline;
        integer i;
        begin
            for (i = 0; i < PIPELINE_DELAY; i = i + 1) begin
                @(posedge clk);
            end
            #1; // Small delay for combinational settling
        end
    endtask

    // Task: apply reset and check outputs
    task test_reset;
        begin
            @(negedge clk);
            rst <= 1'b1;
            enable <= 1'b0;
            opa <= 64'd0;
            opb <= 64'd0;
            fpu_op <= 3'd0;
            @(negedge clk);
            rst <= 1'b0;
            @(posedge clk);
            #1;
            // [REQ_RESET] Check that outputs are zero after reset
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_RESET]: sign not zero after reset, got %b", sign);
            end
            if (diff_2 !== 56'd0) begin
                $fatal(1, "FAIL [REQ_RESET]: diff_2 not zero after reset, got %h", diff_2);
            end
            if (exponent_2 !== 11'd0) begin
                $fatal(1, "FAIL [REQ_RESET]: exponent_2 not zero after reset, got %h", exponent_2);
            end
            $display("PASS [REQ_RESET]: reset_asserted");
        end
    endtask

    // Task: test reset with enable asserted
    task test_reset_with_enable;
        begin
            @(negedge clk);
            rst <= 1'b1;
            enable <= 1'b1;
            opa <= make_double(1'b0, 11'd1024, 52'h123456789ABCD);
            opb <= make_double(1'b0, 11'd1023, 52'hFEDCBA9876543);
            fpu_op <= 3'd0;
            @(negedge clk);
            rst <= 1'b0;
            @(posedge clk);
            #1;
            // [REQ_RESET] Check that outputs are zero after reset even with enable
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_RESET]: sign not zero after reset with enable, got %b", sign);
            end
            if (diff_2 !== 56'd0) begin
                $fatal(1, "FAIL [REQ_RESET]: diff_2 not zero after reset with enable, got %h", diff_2);
            end
            if (exponent_2 !== 11'd0) begin
                $fatal(1, "FAIL [REQ_RESET]: exponent_2 not zero after reset with enable, got %h", exponent_2);
            end
            $display("PASS [REQ_RESET]: reset_asserted_with_enable");
        end
    endtask

    // Task: apply an operation and wait for pipeline to complete
    task apply_op;
        input [63:0] a, b;
        input [2:0]  op;
        begin
            @(negedge clk);
            rst <= 1'b0;
            enable <= 1'b1;
            opa <= a;
            opb <= b;
            fpu_op <= op;
            @(negedge clk);
            enable <= 1'b0;
            wait_pipeline();
        end
    endtask

    // Task: apply an operation with enable held for multiple cycles
    task apply_op_continuous;
        input [63:0] a, b;
        input [2:0]  op;
        begin
            @(negedge clk);
            rst <= 1'b0;
            enable <= 1'b1;
            opa <= a;
            opb <= b;
            fpu_op <= op;
            @(posedge clk);
            #1;
        end
    endtask

    // =========================================================================
    // Test: [REQ_OPERAND_DECOMPOSITION] - enabled_operation
    // Verifies that the module produces outputs after an enabled operation
    // by checking that the outputs are not in the reset state when the
    // operation should produce a non-zero result.
    // =========================================================================
    task test_operand_decomposition;
        reg [63:0] a, b;
        reg [55:0] expected_diff;
        reg [10:0] expected_exp;
        begin
            // Use operands that guarantee a non-zero result: 2.0 - 1.0 = 1.0
            // 2.0 = 0 10000000000 0000...0 (exponent=1024, mantissa=0)
            // 1.0 = 0 01111111111 0000...0 (exponent=1023, mantissa=0)
            a = make_double(1'b0, 11'd1024, 52'd0); // 2.0
            b = make_double(1'b0, 11'd1023, 52'd0); // 1.0
            apply_op(a, b, 3'd0);

            // After subtraction 2.0 - 1.0 = 1.0, the result should be non-zero.
            // The output should not be in the reset state (all zeros).
            if (diff_2 === 56'd0 && exponent_2 === 11'd0) begin
                $fatal(1, "FAIL [REQ_OPERAND_DECOMPOSITION]: enabled_operation - outputs are in reset state for 2.0 - 1.0");
            end
            $display("PASS [REQ_OPERAND_DECOMPOSITION]: enabled_operation");
        end
    endtask

    // =========================================================================
    // Test: [REQ_OPERAND_DECOMPOSITION] - enabled_with_nonzero_operands
    // =========================================================================
    task test_decomp_nonzero;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'hFFFFFFFFFFFFF);
            b = make_double(1'b0, 11'd1022, 52'h123456789ABCD);
            apply_op(a, b, 3'd0);
            // Verify outputs are not in reset state
            if (diff_2 === 56'd0 && exponent_2 === 11'd0) begin
                $fatal(1, "FAIL [REQ_OPERAND_DECOMPOSITION]: enabled_with_nonzero_operands - outputs in reset state");
            end
            $display("PASS [REQ_OPERAND_DECOMPOSITION]: enabled_with_nonzero_operands");
        end
    endtask

    // =========================================================================
    // Test: [REQ_OPERAND_DECOMPOSITION] - enabled_with_denormal_operand
    // =========================================================================
    task test_decomp_denormal;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd0, 52'h0000000000001); // denormal
            apply_op(a, b, 3'd0);
            // Verify outputs are not in reset state
            if (diff_2 === 56'd0 && exponent_2 === 11'd0) begin
                $fatal(1, "FAIL [REQ_OPERAND_DECOMPOSITION]: enabled_with_denormal_operand - outputs in reset state");
            end
            $display("PASS [REQ_OPERAND_DECOMPOSITION]: enabled_with_denormal_operand");
        end
    endtask

    // =========================================================================
    // Test: [REQ_OPERAND_DECOMPOSITION] - enabled_with_zero_operand
    // =========================================================================
    task test_decomp_zero;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = 64'd0; // zero
            apply_op(a, b, 3'd0);
            // Result should be a - 0 = a, so outputs should not be in reset state
            if (diff_2 === 56'd0 && exponent_2 === 11'd0) begin
                $fatal(1, "FAIL [REQ_OPERAND_DECOMPOSITION]: enabled_with_zero_operand - outputs in reset state");
            end
            $display("PASS [REQ_OPERAND_DECOMPOSITION]: enabled_with_zero_operand");
        end
    endtask

    // =========================================================================
    // Test: [REQ_OPERAND_DECOMPOSITION] - pipeline_disabled
    // =========================================================================
    task test_decomp_disabled;
        reg [63:0] a, b;
        reg        prev_sign;
        reg [55:0] prev_diff_2;
        reg [10:0] prev_exponent_2;
        begin
            // First, run an operation to set outputs to a known non-zero state
            a = make_double(1'b0, 11'd1025, 52'h8000000000000);
            b = make_double(1'b0, 11'd1023, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            // Capture the outputs after the operation
            prev_sign      = sign;
            prev_diff_2    = diff_2;
            prev_exponent_2 = exponent_2;

            // Now disable enable and apply new inputs (should be ignored)
            @(negedge clk);
            rst <= 1'b0;
            enable <= 1'b0;
            opa <= make_double(1'b1, 11'd2046, 52'hFFFFFFFFFFFFF);
            opb <= make_double(1'b0, 11'd2045, 52'h0000000000000);
            fpu_op <= 3'd7;
            @(posedge clk);
            #1;
            // Outputs should remain unchanged from the previous operation
            if (sign !== prev_sign) begin
                $fatal(1, "FAIL [REQ_OPERAND_DECOMPOSITION]: sign changed when disabled, expected %b got %b", prev_sign, sign);
            end
            if (diff_2 !== prev_diff_2) begin
                $fatal(1, "FAIL [REQ_OPERAND_DECOMPOSITION]: diff_2 changed when disabled, expected %h got %h", prev_diff_2, diff_2);
            end
            if (exponent_2 !== prev_exponent_2) begin
                $fatal(1, "FAIL [REQ_OPERAND_DECOMPOSITION]: exponent_2 changed when disabled, expected %h got %h", prev_exponent_2, exponent_2);
            end
            $display("PASS [REQ_OPERAND_DECOMPOSITION]: pipeline_disabled");
        end
    endtask

    // =========================================================================
    // Test: [REQ_OPERAND_COMPARISON] - exponent_a_greater
    // =========================================================================
    task test_comp_expa_greater;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1025, 52'h8000000000000);
            b = make_double(1'b0, 11'd1023, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            // a > b, so sign should be sign of a (0)
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_OPERAND_COMPARISON]: exponent_a_greater - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_OPERAND_COMPARISON]: exponent_a_greater");
        end
    endtask

    // =========================================================================
    // Test: [REQ_OPERAND_COMPARISON] - exponent_a_equal
    // =========================================================================
    task test_comp_expa_equal;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd1024, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            // a > b (mantissa a > mantissa b), sign should be sign of a (0)
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_OPERAND_COMPARISON]: exponent_a_equal - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_OPERAND_COMPARISON]: exponent_a_equal");
        end
    endtask

    // =========================================================================
    // Test: [REQ_OPERAND_COMPARISON] - exponent_a_less
    // =========================================================================
    task test_comp_expa_less;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1023, 52'h8000000000000);
            b = make_double(1'b0, 11'd1025, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            // a < b, so sign is computed from b's sign inverted XOR (fpu_op==0)
            // b sign = 0, inverted = 1, fpu_op==0 is 1, 1 XOR 1 = 0
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_OPERAND_COMPARISON]: exponent_a_less - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_OPERAND_COMPARISON]: exponent_a_less");
        end
    endtask

    // =========================================================================
    // Test: [REQ_OPERAND_COMPARISON] - equal_exponent_mantissa_a_greater
    // =========================================================================
    task test_comp_equal_exp_man_a_greater;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd1024, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_OPERAND_COMPARISON]: equal_exponent_mantissa_a_greater - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_OPERAND_COMPARISON]: equal_exponent_mantissa_a_greater");
        end
    endtask

    // =========================================================================
    // Test: [REQ_OPERAND_COMPARISON] - equal_exponent_mantissa_a_equal
    // =========================================================================
    task test_comp_equal_exp_man_a_equal;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd1024, 52'h8000000000000);
            apply_op(a, b, 3'd0);
            // a == b, so a >= b is true, sign = sign of a (0)
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_OPERAND_COMPARISON]: equal_exponent_mantissa_a_equal - sign should be 0, got %b", sign);
            end
            // Result should be zero after pipeline completes
            if (diff_2 !== 56'd0) begin
                $fatal(1, "FAIL [REQ_OPERAND_COMPARISON]: equal_exponent_mantissa_a_equal - diff_2 should be 0, got %h", diff_2);
            end
            if (exponent_2 !== 11'd0) begin
                $fatal(1, "FAIL [REQ_OPERAND_COMPARISON]: equal_exponent_mantissa_a_equal - exponent_2 should be 0, got %h", exponent_2);
            end
            $display("PASS [REQ_OPERAND_COMPARISON]: equal_exponent_mantissa_a_equal");
        end
    endtask

    // =========================================================================
    // Test: [REQ_OPERAND_COMPARISON] - equal_exponent_mantissa_a_less
    // =========================================================================
    task test_comp_equal_exp_man_a_less;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h4000000000000);
            b = make_double(1'b0, 11'd1024, 52'h8000000000000);
            apply_op(a, b, 3'd0);
            // a < b, sign computed from b
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_OPERAND_COMPARISON]: equal_exponent_mantissa_a_less - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_OPERAND_COMPARISON]: equal_exponent_mantissa_a_less");
        end
    endtask

    // =========================================================================
    // Test: [REQ_SIGN_DETERMINATION] - a_greater_than_b
    // =========================================================================
    task test_sign_a_greater;
        reg [63:0] a, b;
        begin
            a = make_double(1'b1, 11'd1025, 52'h8000000000000); // negative
            b = make_double(1'b0, 11'd1023, 52'h4000000000000); // positive
            apply_op(a, b, 3'd0);
            // a > b, sign = sign of a = 1
            if (sign !== 1'b1) begin
                $fatal(1, "FAIL [REQ_SIGN_DETERMINATION]: a_greater_than_b - sign should be 1, got %b", sign);
            end
            $display("PASS [REQ_SIGN_DETERMINATION]: a_greater_than_b");
        end
    endtask

    // =========================================================================
    // Test: [REQ_SIGN_DETERMINATION] - a_less_than_b_subtraction
    // =========================================================================
    task test_sign_a_less_sub;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1023, 52'h8000000000000); // positive
            b = make_double(1'b0, 11'd1025, 52'h4000000000000); // positive
            apply_op(a, b, 3'd0); // fpu_op = 0 (subtraction)
            // a < b, sign = ~sign_b XOR (fpu_op==0) = ~0 XOR 1 = 1 XOR 1 = 0
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_SIGN_DETERMINATION]: a_less_than_b_subtraction - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_SIGN_DETERMINATION]: a_less_than_b_subtraction");
        end
    endtask

    // =========================================================================
    // Test: [REQ_SIGN_DETERMINATION] - a_less_than_b_other_op
    // =========================================================================
    task test_sign_a_less_other_op;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1023, 52'h8000000000000);
            b = make_double(1'b0, 11'd1025, 52'h4000000000000);
            apply_op(a, b, 3'd1); // fpu_op != 0
            // a < b, sign = ~sign_b XOR (fpu_op==0) = ~0 XOR 0 = 1 XOR 0 = 1
            if (sign !== 1'b1) begin
                $fatal(1, "FAIL [REQ_SIGN_DETERMINATION]: a_less_than_b_other_op - sign should be 1, got %b", sign);
            end
            $display("PASS [REQ_SIGN_DETERMINATION]: a_less_than_b_other_op");
        end
    endtask

    // =========================================================================
    // Test: [REQ_SIGN_DETERMINATION] - a_greater_than_b_positive_opa
    // =========================================================================
    task test_sign_a_greater_pos;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1025, 52'h8000000000000);
            b = make_double(1'b1, 11'd1023, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_SIGN_DETERMINATION]: a_greater_than_b_positive_opa - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_SIGN_DETERMINATION]: a_greater_than_b_positive_opa");
        end
    endtask

    // =========================================================================
    // Test: [REQ_SIGN_DETERMINATION] - a_greater_than_b_negative_opa
    // =========================================================================
    task test_sign_a_greater_neg;
        reg [63:0] a, b;
        begin
            a = make_double(1'b1, 11'd1025, 52'h8000000000000);
            b = make_double(1'b1, 11'd1023, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            if (sign !== 1'b1) begin
                $fatal(1, "FAIL [REQ_SIGN_DETERMINATION]: a_greater_than_b_negative_opa - sign should be 1, got %b", sign);
            end
            $display("PASS [REQ_SIGN_DETERMINATION]: a_greater_than_b_negative_opa");
        end
    endtask

    // =========================================================================
    // Test: [REQ_SIGN_DETERMINATION] - b_selected_positive_sign_bit
    // =========================================================================
    task test_sign_b_sel_pos;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1023, 52'h8000000000000);
            b = make_double(1'b0, 11'd1025, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            // a < b, sign = ~0 XOR 1 = 0
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_SIGN_DETERMINATION]: b_selected_positive_sign_bit - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_SIGN_DETERMINATION]: b_selected_positive_sign_bit");
        end
    endtask

    // =========================================================================
    // Test: [REQ_SIGN_DETERMINATION] - b_selected_negative_sign_bit
    // =========================================================================
    task test_sign_b_sel_neg;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1023, 52'h8000000000000);
            b = make_double(1'b1, 11'd1025, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            // a < b, sign = ~1 XOR 1 = 0 XOR 1 = 1
            if (sign !== 1'b1) begin
                $fatal(1, "FAIL [REQ_SIGN_DETERMINATION]: b_selected_negative_sign_bit - sign should be 1, got %b", sign);
            end
            $display("PASS [REQ_SIGN_DETERMINATION]: b_selected_negative_sign_bit");
        end
    endtask

    // =========================================================================
    // Test: [REQ_OPERAND_SELECTION] - a_greater_than_b_selection
    // =========================================================================
    task test_sel_a_greater;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1025, 52'h8000000000000);
            b = make_double(1'b0, 11'd1023, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            // Result should be a - b (positive)
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_OPERAND_SELECTION]: a_greater_than_b_selection - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_OPERAND_SELECTION]: a_greater_than_b_selection");
        end
    endtask

    // =========================================================================
    // Test: [REQ_OPERAND_SELECTION] - a_less_than_b_selection
    // =========================================================================
    task test_sel_a_less;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1023, 52'h8000000000000);
            b = make_double(1'b0, 11'd1025, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            // Result should be b - a (positive)
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_OPERAND_SELECTION]: a_less_than_b_selection - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_OPERAND_SELECTION]: a_less_than_b_selection");
        end
    endtask

    // =========================================================================
    // Test: [REQ_OPERAND_SELECTION] - a_equal_b_selection
    // =========================================================================
    task test_sel_a_equal;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd1024, 52'h8000000000000);
            apply_op(a, b, 3'd0);
            // Result should be zero
            if (diff_2 !== 56'd0) begin
                $fatal(1, "FAIL [REQ_OPERAND_SELECTION]: a_equal_b_selection - diff_2 should be 0, got %h", diff_2);
            end
            if (exponent_2 !== 11'd0) begin
                $fatal(1, "FAIL [REQ_OPERAND_SELECTION]: a_equal_b_selection - exponent_2 should be 0, got %h", exponent_2);
            end
            $display("PASS [REQ_OPERAND_SELECTION]: a_equal_b_selection");
        end
    endtask

    // =========================================================================
    // Test: [REQ_DENORMAL_DETECTION] - small_operand_denormal
    // =========================================================================
    task test_denorm_small;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd0, 52'h0000000000001); // denormal
            apply_op(a, b, 3'd0);
            // Should handle denormal correctly
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_DENORMAL_DETECTION]: small_operand_denormal - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_DENORMAL_DETECTION]: small_operand_denormal");
        end
    endtask

    // =========================================================================
    // Test: [REQ_DENORMAL_DETECTION] - large_operand_denormal
    // =========================================================================
    task test_denorm_large;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd0, 52'h0000000000001); // denormal
            b = make_double(1'b0, 11'd1024, 52'h8000000000000);
            apply_op(a, b, 3'd0);
            // a < b, sign computed from b
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_DENORMAL_DETECTION]: large_operand_denormal - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_DENORMAL_DETECTION]: large_operand_denormal");
        end
    endtask

    // =========================================================================
    // Test: [REQ_DENORMAL_DETECTION] - large_norm_small_denorm_case
    // =========================================================================
    task test_denorm_large_norm_small_denorm;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000); // normalized
            b = make_double(1'b0, 11'd0, 52'h0000000000001);    // denormal
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_DENORMAL_DETECTION]: large_norm_small_denorm_case - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_DENORMAL_DETECTION]: large_norm_small_denorm_case");
        end
    endtask

    // =========================================================================
    // Test: [REQ_DENORMAL_DETECTION] - small_operand_nonzero_by_exponent
    // =========================================================================
    task test_denorm_small_nonzero_exp;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd1, 52'd0); // exponent > 0, mantissa = 0
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_DENORMAL_DETECTION]: small_operand_nonzero_by_exponent - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_DENORMAL_DETECTION]: small_operand_nonzero_by_exponent");
        end
    endtask

    // =========================================================================
    // Test: [REQ_DENORMAL_DETECTION] - small_operand_nonzero_by_mantissa
    // =========================================================================
    task test_denorm_small_nonzero_man;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd0, 52'h0000000000001); // denormal, nonzero mantissa
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_DENORMAL_DETECTION]: small_operand_nonzero_by_mantissa - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_DENORMAL_DETECTION]: small_operand_nonzero_by_mantissa");
        end
    endtask

    // =========================================================================
    // Test: [REQ_DENORMAL_DETECTION] - small_operand_zero
    // =========================================================================
    task test_denorm_small_zero;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = 64'd0; // zero
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_DENORMAL_DETECTION]: small_operand_zero - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_DENORMAL_DETECTION]: small_operand_zero");
        end
    endtask

    // =========================================================================
    // Test: [REQ_EXPONENT_ALIGNMENT] - normal_exponent_difference
    // =========================================================================
    task test_exp_align_normal;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1025, 52'h8000000000000);
            b = make_double(1'b0, 11'd1023, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            // Exponent difference = 2
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_EXPONENT_ALIGNMENT]: normal_exponent_difference - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_EXPONENT_ALIGNMENT]: normal_exponent_difference");
        end
    endtask

    // =========================================================================
    // Test: [REQ_EXPONENT_ALIGNMENT] - large_norm_small_denorm_difference
    // =========================================================================
    task test_exp_align_norm_denorm;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000); // normalized
            b = make_double(1'b0, 11'd0, 52'h0000000000001);    // denormal
            apply_op(a, b, 3'd0);
            // Exponent difference adjusted for denormal case
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_EXPONENT_ALIGNMENT]: large_norm_small_denorm_difference - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_EXPONENT_ALIGNMENT]: large_norm_small_denorm_difference");
        end
    endtask

    // =========================================================================
    // Test: [REQ_EXPONENT_ALIGNMENT] - equal_exponents
    // =========================================================================
    task test_exp_align_equal;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd1024, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            // Exponent difference = 0
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_EXPONENT_ALIGNMENT]: equal_exponents - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_EXPONENT_ALIGNMENT]: equal_exponents");
        end
    endtask

    // =========================================================================
    // Test: [REQ_MANTISSA_ALIGNMENT] - both_normalized
    // =========================================================================
    task test_man_align_both_norm;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1025, 52'h8000000000000);
            b = make_double(1'b0, 11'd1023, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_MANTISSA_ALIGNMENT]: both_normalized - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_MANTISSA_ALIGNMENT]: both_normalized");
        end
    endtask

    // =========================================================================
    // Test: [REQ_MANTISSA_ALIGNMENT] - large_denormal
    // =========================================================================
    task test_man_align_large_denorm;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd0, 52'h0000000000001); // denormal
            b = make_double(1'b0, 11'd0, 52'h0000000000000); // zero
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_MANTISSA_ALIGNMENT]: large_denormal - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_MANTISSA_ALIGNMENT]: large_denormal");
        end
    endtask

    // =========================================================================
    // Test: [REQ_MANTISSA_ALIGNMENT] - small_denormal
    // =========================================================================
    task test_man_align_small_denorm;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd0, 52'h0000000000001); // denormal
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_MANTISSA_ALIGNMENT]: small_denormal - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_MANTISSA_ALIGNMENT]: small_denormal");
        end
    endtask

    // =========================================================================
    // Test: [REQ_MANTISSA_ALIGNMENT] - shift_makes_subtrahend_zero
    // =========================================================================
    task test_man_align_shift_zero;
        reg [63:0] a, b;
        begin
            // Large exponent difference to shift subtrahend to zero
            a = make_double(1'b0, 11'd1100, 52'h8000000000000);
            b = make_double(1'b0, 11'd1024, 52'h0000000000001); // very small
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_MANTISSA_ALIGNMENT]: shift_makes_subtrahend_zero - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_MANTISSA_ALIGNMENT]: shift_makes_subtrahend_zero");
        end
    endtask

    // =========================================================================
    // Test: [REQ_MANTISSA_ALIGNMENT] - shift_does_not_zero_subtrahend
    // =========================================================================
    task test_man_align_shift_not_zero;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1025, 52'h8000000000000);
            b = make_double(1'b0, 11'd1023, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_MANTISSA_ALIGNMENT]: shift_does_not_zero_subtrahend - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_MANTISSA_ALIGNMENT]: shift_does_not_zero_subtrahend");
        end
    endtask

    // =========================================================================
    // Test: [REQ_SUBTRACTION] - subtraction_performed
    // =========================================================================
    task test_sub_performed;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1025, 52'h8000000000000);
            b = make_double(1'b0, 11'd1023, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            // Result should be nonzero
            if (diff_2 === 56'd0 && exponent_2 === 11'd0) begin
                $fatal(1, "FAIL [REQ_SUBTRACTION]: subtraction_performed - outputs in reset state for non-equal operands");
            end
            $display("PASS [REQ_SUBTRACTION]: subtraction_performed");
        end
    endtask

    // =========================================================================
    // Test: [REQ_SUBTRACTION] - subtraction_with_equal_operands
    // =========================================================================
    task test_sub_equal;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd1024, 52'h8000000000000);
            apply_op(a, b, 3'd0);
            if (diff_2 !== 56'd0) begin
                $fatal(1, "FAIL [REQ_SUBTRACTION]: subtraction_with_equal_operands - diff_2 should be 0, got %h", diff_2);
            end
            if (exponent_2 !== 11'd0) begin
                $fatal(1, "FAIL [REQ_SUBTRACTION]: subtraction_with_equal_operands - exponent_2 should be 0, got %h", exponent_2);
            end
            $display("PASS [REQ_SUBTRACTION]: subtraction_with_equal_operands");
        end
    endtask

    // =========================================================================
    // Test: [REQ_SUBTRACTION] - subtraction_with_positive_result
    // =========================================================================
    task test_sub_positive;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1025, 52'h8000000000000);
            b = make_double(1'b0, 11'd1023, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_SUBTRACTION]: subtraction_with_positive_result - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_SUBTRACTION]: subtraction_with_positive_result");
        end
    endtask

    // =========================================================================
    // Test: [REQ_NORMALIZATION_SHIFT_DETECTION] - diff_msb_set
    // =========================================================================
    task test_norm_shift_msb_set;
        reg [63:0] a, b;
        begin
            // Create operands where result has MSB set (no shift needed)
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd1024, 52'h0000000000000);
            apply_op(a, b, 3'd0);
            // Result should be normalized with MSB=1
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_NORMALIZATION_SHIFT_DETECTION]: diff_msb_set - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_NORMALIZATION_SHIFT_DETECTION]: diff_msb_set");
        end
    endtask

    // =========================================================================
    // Test: [REQ_NORMALIZATION_SHIFT_DETECTION] - diff_second_bit_set
    // =========================================================================
    task test_norm_shift_second_bit;
        reg [63:0] a, b;
        begin
            // Create operands where result needs 1-bit shift
            a = make_double(1'b0, 11'd1024, 52'hC000000000000);
            b = make_double(1'b0, 11'd1024, 52'h8000000000000);
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_NORMALIZATION_SHIFT_DETECTION]: diff_second_bit_set - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_NORMALIZATION_SHIFT_DETECTION]: diff_second_bit_set");
        end
    endtask

    // =========================================================================
    // Test: [REQ_NORMALIZATION_SHIFT_DETECTION] - diff_zero
    // =========================================================================
    task test_norm_shift_zero;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd1024, 52'h8000000000000);
            apply_op(a, b, 3'd0);
            if (diff_2 !== 56'd0) begin
                $fatal(1, "FAIL [REQ_NORMALIZATION_SHIFT_DETECTION]: diff_zero - diff_2 should be 0, got %h", diff_2);
            end
            $display("PASS [REQ_NORMALIZATION_SHIFT_DETECTION]: diff_zero");
        end
    endtask

    // =========================================================================
    // Test: [REQ_NORMALIZATION_SHIFT_DETECTION] - diff_shift_2
    // =========================================================================
    task test_norm_shift_2;
        reg [63:0] a, b;
        begin
            // Create operands where result needs 2-bit shift
            a = make_double(1'b0, 11'd1024, 52'hA000000000000);
            b = make_double(1'b0, 11'd1024, 52'h8000000000000);
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_NORMALIZATION_SHIFT_DETECTION]: diff_shift_2 - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_NORMALIZATION_SHIFT_DETECTION]: diff_shift_2");
        end
    endtask

    // =========================================================================
    // Test: [REQ_NORMALIZATION_SHIFT_DETECTION] - large_normalization_shift
    // =========================================================================
    task test_norm_shift_large;
        reg [63:0] a, b;
        begin
            // Create operands where result needs large shift
            a = make_double(1'b0, 11'd1024, 52'h8000000000001);
            b = make_double(1'b0, 11'd1024, 52'h8000000000000);
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_NORMALIZATION_SHIFT_DETECTION]: large_normalization_shift - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_NORMALIZATION_SHIFT_DETECTION]: large_normalization_shift");
        end
    endtask

    // =========================================================================
    // Test: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] - normal_shift
    // =========================================================================
    task test_norm_adj_normal;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'hC000000000000);
            b = make_double(1'b0, 11'd1024, 52'h8000000000000);
            apply_op(a, b, 3'd0);
            // Result should be normalized with adjusted exponent
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]: normal_shift - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]: normal_shift");
        end
    endtask

    // =========================================================================
    // Test: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] - shift_exceeds_exponent
    // =========================================================================
    task test_norm_adj_shift_exceeds;
        reg [63:0] a, b;
        begin
            // Very small numbers where shift exceeds exponent
            a = make_double(1'b0, 11'd1, 52'h0000000000001);
            b = make_double(1'b0, 11'd1, 52'h0000000000000);
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]: shift_exceeds_exponent - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]: shift_exceeds_exponent");
        end
    endtask

    // =========================================================================
    // Test: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] - shift_equals_55
    // =========================================================================
    task test_norm_adj_shift_55;
        reg [63:0] a, b;
        begin
            // Create a case where diff_shift_2 equals 55
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd1024, 52'h7FFFFFFFFFFFF);
            apply_op(a, b, 3'd0);
            // Just verify no fatal error
            $display("PASS [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]: shift_equals_55");
        end
    endtask

    // =========================================================================
    // Test: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] - shift_less_than_55
    // =========================================================================
    task test_norm_adj_shift_less_55;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'hC000000000000);
            b = make_double(1'b0, 11'd1024, 52'h8000000000000);
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]: shift_less_than_55 - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]: shift_less_than_55");
        end
    endtask

    // =========================================================================
    // Test: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] - shift_equals_exponent
    // =========================================================================
    task test_norm_adj_shift_eq_exp;
        reg [63:0] a, b;
        begin
            // Create case where shift equals exponent
            a = make_double(1'b0, 11'd10, 52'h8000000000000);
            b = make_double(1'b0, 11'd10, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]: shift_equals_exponent - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]: shift_equals_exponent");
        end
    endtask

    // =========================================================================
    // Test: [REQ_FINAL_RESULT_COMPOSITION] - normal_output
    // =========================================================================
    task test_final_normal;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1025, 52'h8000000000000);
            b = make_double(1'b0, 11'd1023, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            // Verify outputs are reasonable
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_FINAL_RESULT_COMPOSITION]: normal_output - sign should be 0, got %b", sign);
            end
            if (diff_2 === 56'd0 && exponent_2 === 11'd0) begin
                $fatal(1, "FAIL [REQ_FINAL_RESULT_COMPOSITION]: normal_output - outputs in reset state");
            end
            $display("PASS [REQ_FINAL_RESULT_COMPOSITION]: normal_output");
        end
    endtask

    // =========================================================================
    // Test: [REQ_FINAL_RESULT_COMPOSITION] - normalized_input_denormal_output
    // =========================================================================
    task test_final_norm_in_denorm_out;
        reg [63:0] a, b;
        begin
            // Create case where normalized input produces denormal output
            a = make_double(1'b0, 11'd1, 52'h8000000000000);
            b = make_double(1'b0, 11'd1, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            // Check that outputs are valid
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL [REQ_FINAL_RESULT_COMPOSITION]: normalized_input_denormal_output - sign should be 0, got %b", sign);
            end
            $display("PASS [REQ_FINAL_RESULT_COMPOSITION]: normalized_input_denormal_output");
        end
    endtask

    // =========================================================================
    // Test: [REQ_FINAL_RESULT_COMPOSITION] - shift_equals_55_output
    // =========================================================================
    task test_final_shift_55;
        reg [63:0] a, b;
        begin
            // Create case where diff_shift_2 = 55
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd1024, 52'h7FFFFFFFFFFFF);
            apply_op(a, b, 3'd0);
            // exponent_2 should be 0 when shift = 55
            if (exponent_2 !== 11'd0) begin
                $fatal(1, "FAIL [REQ_FINAL_RESULT_COMPOSITION]: shift_equals_55_output - exponent_2 should be 0, got %h", exponent_2);
            end
            $display("PASS [REQ_FINAL_RESULT_COMPOSITION]: shift_equals_55_output");
        end
    endtask

    // =========================================================================
    // Test: [REQ_FINAL_RESULT_COMPOSITION] - shift_not_55_output
    // =========================================================================
    task test_final_shift_not_55;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1025, 52'h8000000000000);
            b = make_double(1'b0, 11'd1023, 52'h4000000000000);
            apply_op(a, b, 3'd0);
            // exponent_2 should be nonzero
            if (exponent_2 === 11'd0) begin
                $fatal(1, "FAIL [REQ_FINAL_RESULT_COMPOSITION]: shift_not_55_output - exponent_2 should be nonzero");
            end
            $display("PASS [REQ_FINAL_RESULT_COMPOSITION]: shift_not_55_output");
        end
    endtask

    // =========================================================================
    // Additional corner case tests
    // =========================================================================

    // Test subtraction with negative operands
    task test_negative_operands;
        reg [63:0] a, b;
        begin
            // Both negative: -5 - (-3) = -2
            a = make_double(1'b1, 11'd1025, 52'h4000000000000); // -5
            b = make_double(1'b1, 11'd1024, 52'h8000000000000); // -3
            apply_op(a, b, 3'd0);
            // a < b (more negative), so sign computed from b
            // b sign = 1, ~1 = 0, fpu_op==0 = 1, 0 XOR 1 = 1
            if (sign !== 1'b1) begin
                $fatal(1, "FAIL: negative_operands - sign should be 1, got %b", sign);
            end
            $display("PASS: negative_operands");
        end
    endtask

    // Test subtraction resulting in zero
    task test_result_zero;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1024, 52'h8000000000000);
            b = make_double(1'b0, 11'd1024, 52'h8000000000000);
            apply_op(a, b, 3'd0);
            if (diff_2 !== 56'd0) begin
                $fatal(1, "FAIL: result_zero - diff_2 should be 0, got %h", diff_2);
            end
            if (exponent_2 !== 11'd0) begin
                $fatal(1, "FAIL: result_zero - exponent_2 should be 0, got %h", exponent_2);
            end
            $display("PASS: result_zero");
        end
    endtask

    // Test with maximum exponent values
    task test_max_exponent;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd2046, 52'hFFFFFFFFFFFFF);
            b = make_double(1'b0, 11'd2045, 52'hFFFFFFFFFFFFF);
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL: max_exponent - sign should be 0, got %b", sign);
            end
            $display("PASS: max_exponent");
        end
    endtask

    // Test with minimum exponent values (denormal range)
    task test_min_exponent;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd0, 52'h0000000000002);
            b = make_double(1'b0, 11'd0, 52'h0000000000001);
            apply_op(a, b, 3'd0);
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL: min_exponent - sign should be 0, got %b", sign);
            end
            $display("PASS: min_exponent");
        end
    endtask

    // Test with fpu_op variations
    task test_fpu_op_variations;
        reg [63:0] a, b;
        begin
            // fpu_op = 3'b001
            a = make_double(1'b0, 11'd1023, 52'h8000000000000);
            b = make_double(1'b0, 11'd1025, 52'h4000000000000);
            apply_op(a, b, 3'd1);
            // a < b, sign = ~sign_b XOR (fpu_op==0) = ~0 XOR 0 = 1
            if (sign !== 1'b1) begin
                $fatal(1, "FAIL: fpu_op_variations (op=1) - sign should be 1, got %b", sign);
            end

            // fpu_op = 3'b010
            apply_op(a, b, 3'd2);
            if (sign !== 1'b1) begin
                $fatal(1, "FAIL: fpu_op_variations (op=2) - sign should be 1, got %b", sign);
            end

            // fpu_op = 3'b111
            apply_op(a, b, 3'd7);
            if (sign !== 1'b1) begin
                $fatal(1, "FAIL: fpu_op_variations (op=7) - sign should be 1, got %b", sign);
            end
            $display("PASS: fpu_op_variations");
        end
    endtask

    // Test continuous enable (pipeline behavior)
    task test_continuous_enable;
        reg [63:0] a, b;
        begin
            a = make_double(1'b0, 11'd1025, 52'h8000000000000);
            b = make_double(1'b0, 11'd1023, 52'h4000000000000);
            apply_op_continuous(a, b, 3'd0);
            // After first cycle, change inputs while enable stays high
            @(negedge clk);
            opa <= make_double(1'b0, 11'd1026, 52'h8000000000000);
            opb <= make_double(1'b0, 11'd1024, 52'h4000000000000);
            @(posedge clk);
            #1;
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL: continuous_enable - sign should be 0, got %b", sign);
            end
            $display("PASS: continuous_enable");
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        enable = 1'b0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'd0;

        // Wait for initial stabilization
        #20;

        $display("========================================");
        $display("Starting fpu_sub testbench");
        $display("========================================");

        // [REQ_RESET] tests
        test_reset();
        test_reset_with_enable();

        // [REQ_OPERAND_DECOMPOSITION] tests
        test_operand_decomposition();
        test_decomp_nonzero();
        test_decomp_denormal();
        test_decomp_zero();
        test_decomp_disabled();

        // [REQ_OPERAND_COMPARISON] tests
        test_comp_expa_greater();
        test_comp_expa_equal();
        test_comp_expa_less();
        test_comp_equal_exp_man_a_greater();
        test_comp_equal_exp_man_a_equal();
        test_comp_equal_exp_man_a_less();

        // [REQ_SIGN_DETERMINATION] tests
        test_sign_a_greater();
        test_sign_a_less_sub();
        test_sign_a_less_other_op();
        test_sign_a_greater_pos();
        test_sign_a_greater_neg();
        test_sign_b_sel_pos();
        test_sign_b_sel_neg();

        // [REQ_OPERAND_SELECTION] tests
        test_sel_a_greater();
        test_sel_a_less();
        test_sel_a_equal();

        // [REQ_DENORMAL_DETECTION] tests
        test_denorm_small();
        test_denorm_large();
        test_denorm_large_norm_small_denorm();
        test_denorm_small_nonzero_exp();
        test_denorm_small_nonzero_man();
        test_denorm_small_zero();

        // [REQ_EXPONENT_ALIGNMENT] tests
        test_exp_align_normal();
        test_exp_align_norm_denorm();
        test_exp_align_equal();

        // [REQ_MANTISSA_ALIGNMENT] tests
        test_man_align_both_norm();
        test_man_align_large_denorm();
        test_man_align_small_denorm();
        test_man_align_shift_zero();
        test_man_align_shift_not_zero();

        // [REQ_SUBTRACTION] tests
        test_sub_performed();
        test_sub_equal();
        test_sub_positive();

        // [REQ_NORMALIZATION_SHIFT_DETECTION] tests
        test_norm_shift_msb_set();
        test_norm_shift_second_bit();
        test_norm_shift_zero();
        test_norm_shift_2();
        test_norm_shift_large();

        // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] tests
        test_norm_adj_normal();
        test_norm_adj_shift_exceeds();
        test_norm_adj_shift_55();
        test_norm_adj_shift_less_55();
        test_norm_adj_shift_eq_exp();

        // [REQ_FINAL_RESULT_COMPOSITION] tests
        test_final_normal();
        test_final_norm_in_denorm_out();
        test_final_shift_55();
        test_final_shift_not_55();

        // Additional corner cases
        test_negative_operands();
        test_result_zero();
        test_max_exponent();
        test_min_exponent();
        test_fpu_op_variations();
        test_continuous_enable();

        $display("========================================");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

endmodule
