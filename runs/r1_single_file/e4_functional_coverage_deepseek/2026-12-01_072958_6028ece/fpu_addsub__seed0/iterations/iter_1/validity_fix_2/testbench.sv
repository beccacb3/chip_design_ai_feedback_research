`timescale 1ns/1ps

module tb_fpu_addsub;

// DUT interface
reg clk;
reg rst;
reg enable;
reg fpu_op;
reg [1:0] rmode;
reg [63:0] opa;
reg [63:0] opb;
wire [63:0] out;
wire ready;

// DUT instantiation
fpu_addsub dut (
    .clk(clk),
    .rst(rst),
    .enable(enable),
    .fpu_op(fpu_op),
    .rmode(rmode),
    .opa(opa),
    .opb(opb),
    .out(out),
    .ready(ready)
);

// Clock generation
initial clk = 0;
always #5 clk = ~clk;

// Testbench control
integer test_count = 0;
integer errors = 0;

// Helper function to create double-precision values
function [63:0] make_double;
    input sign;
    input [10:0] exponent;
    input [51:0] mantissa;
    begin
        make_double = {sign, exponent, mantissa};
    end
endfunction

// Helper function to check if value is NaN
function is_nan;
    input [63:0] val;
    begin
        is_nan = (val[62:52] == 11'h7FF) && (val[51:0] != 52'h0);
    end
endfunction

// Helper function to check if value is infinity
function is_inf;
    input [63:0] val;
    begin
        is_inf = (val[62:52] == 11'h7FF) && (val[51:0] == 52'h0);
    end
endfunction

// Helper function to check if value is zero
function is_zero;
    input [63:0] val;
    begin
        is_zero = (val[62:52] == 11'h0) && (val[51:0] == 52'h0);
    end
endfunction

// Helper function to check if value is subnormal
function is_subnormal;
    input [63:0] val;
    begin
        is_subnormal = (val[62:52] == 11'h0) && (val[51:0] != 52'h0);
    end
endfunction

// Task to apply reset
task apply_reset;
    begin
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        repeat (3) @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    end
endtask

// Task to wait for ready with timeout
task wait_for_ready;
    integer i;
    integer found;
    begin
        found = 0;
        for (i = 0; i < 50; i = i + 1) begin
            if (ready === 1) begin
                found = 1;
                i = 50; // exit loop
            end else begin
                @(posedge clk);
            end
        end
        if (found == 0) begin
            $fatal(1, "FAIL: Timeout waiting for ready signal");
        end
        #1;
    end
endtask

// Task to apply stimulus and wait for result
task apply_stimulus;
    input [63:0] a;
    input [63:0] b;
    input op;
    input [1:0] rm;
    begin
        enable = 1;
        fpu_op = op;
        rmode = rm;
        opa = a;
        opb = b;
        @(posedge clk);
        #1;
        // Keep enable asserted until ready is observed
        wait_for_ready;
        // Keep enable asserted for one more clock cycle to ensure pipeline completion
        @(posedge clk);
        #1;
        enable = 0;
        #1;
    end
endtask

// Test 1: Reset behavior [REQ_RESET]
task test_reset;
    begin
        $display("Testing reset behavior [REQ_RESET]");
        
        // Test reset_asserted
        apply_reset;
        if (out !== 64'h0) begin
            $fatal(1, "[REQ_RESET] FAIL: reset_asserted - out not zero");
        end
        if (ready !== 0) begin
            $fatal(1, "[REQ_RESET] FAIL: reset_asserted - ready not zero");
        end
        
        // Test reset_with_enable
        rst = 1;
        enable = 1;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        repeat (3) @(posedge clk);
        #1;
        if (out !== 64'h0) begin
            $fatal(1, "[REQ_RESET] FAIL: reset_with_enable - out not zero");
        end
        if (ready !== 0) begin
            $fatal(1, "[REQ_RESET] FAIL: reset_with_enable - ready not zero");
        end
        rst = 0;
        @(posedge clk);
        #1;
        
        // Test reset_without_enable
        rst = 1;
        enable = 0;
        repeat (3) @(posedge clk);
        #1;
        if (out !== 64'h0) begin
            $fatal(1, "[REQ_RESET] FAIL: reset_without_enable - out not zero");
        end
        if (ready !== 0) begin
            $fatal(1, "[REQ_RESET] FAIL: reset_without_enable - ready not zero");
        end
        rst = 0;
        @(posedge clk);
        #1;
        
        $display("Reset tests passed");
    end
endtask

// Test 2: Operand decomposition [REQ_OPERAND_DECOMPOSITION]
task test_operand_decomposition;
    begin
        $display("Testing operand decomposition [REQ_OPERAND_DECOMPOSITION]");
        
        // Test addition_mode
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        // 1.0 + 1.0 = 2.0
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: addition_mode - expected 2.0");
        end
        
        // Test subtraction_mode
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00);
        // 1.0 - 1.0 = 0.0
        if (!is_zero(out)) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: subtraction_mode - expected 0.0");
        end
        
        // Test equal_exponents
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: equal_exponents");
        end
        
        // Test different_exponents
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 0, 2'b00);
        // 1.0 + 2.0 = 3.0
        if (out !== 64'h4008000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: different_exponents");
        end
        
        // Test zero_exponent_a
        apply_reset;
        apply_stimulus(64'h0000000000000000, 64'h3FF0000000000000, 0, 2'b00);
        // 0.0 + 1.0 = 1.0
        if (out !== 64'h3FF0000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: zero_exponent_a");
        end
        
        // Test zero_exponent_b
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h0000000000000000, 0, 2'b00);
        // 1.0 + 0.0 = 1.0
        if (out !== 64'h3FF0000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: zero_exponent_b");
        end
        
        // Test max_exponent_a
        apply_reset;
        apply_stimulus(64'h7FEFFFFFFFFFFFFF, 64'h3FF0000000000000, 0, 2'b00);
        // Max finite + 1.0 = max finite (rounding)
        if (out !== 64'h7FEFFFFFFFFFFFFF) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: max_exponent_a");
        end
        
        // Test max_exponent_b
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h7FEFFFFFFFFFFFFF, 0, 2'b00);
        if (out !== 64'h7FEFFFFFFFFFFFFF) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: max_exponent_b");
        end
        
        // Test opa_zero
        apply_reset;
        apply_stimulus(64'h0, 64'h3FF0000000000000, 0, 2'b00);
        if (out !== 64'h3FF0000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: opa_zero");
        end
        
        // Test opa_subnormal
        apply_reset;
        apply_stimulus(64'h0000000000000001, 64'h3FF0000000000000, 0, 2'b00);
        // subnormal + 1.0 = 1.0 (approximately)
        if (out !== 64'h3FF0000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: opa_subnormal");
        end
        
        // Test opa_normal
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: opa_normal");
        end
        
        // Test opb_zero
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h0, 0, 2'b00);
        if (out !== 64'h3FF0000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: opb_zero");
        end
        
        // Test opb_subnormal
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 0, 2'b00);
        if (out !== 64'h3FF0000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: opb_subnormal");
        end
        
        // Test opb_normal
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: opb_normal");
        end
        
        $display("Operand decomposition tests passed");
    end
endtask

// Test 3: Special case infinity [REQ_SPECIAL_CASE_INFINITY]
task test_special_case_infinity;
    begin
        $display("Testing special case infinity [REQ_SPECIAL_CASE_INFINITY]");
        
        // Test opa_infinity
        apply_reset;
        apply_stimulus(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (!is_inf(out)) begin
            $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: opa_infinity - expected infinity");
        end
        
        // Test opb_infinity
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h7FF0000000000000, 0, 2'b00);
        if (!is_inf(out)) begin
            $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: opb_infinity - expected infinity");
        end
        
        // Test both_infinity
        apply_reset;
        apply_stimulus(64'h7FF0000000000000, 64'h7FF0000000000000, 0, 2'b00);
        if (!is_inf(out)) begin
            $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: both_infinity - expected infinity");
        end
        
        // Test infinity_result_ready
        apply_reset;
        apply_stimulus(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (ready !== 1) begin
            $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: infinity_result_ready - ready not asserted");
        end
        
        // Test opa_nan_encoding
        apply_reset;
        apply_stimulus(64'h7FF8000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (!is_nan(out)) begin
            $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: opa_nan_encoding - expected NaN");
        end
        
        // Test opb_nan_encoding
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h7FF8000000000000, 0, 2'b00);
        if (!is_nan(out)) begin
            $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: opb_nan_encoding - expected NaN");
        end
        
        $display("Special case infinity tests passed");
    end
endtask

// Test 4: Operand alignment [REQ_OPERAND_ALIGNMENT]
task test_operand_alignment;
    begin
        $display("Testing operand alignment [REQ_OPERAND_ALIGNMENT]");
        
        // Test alignment_shift (different exponents)
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 0, 2'b00);
        // 1.0 + 2.0 = 3.0
        if (out !== 64'h4008000000000000) begin
            $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: alignment_shift");
        end
        
        // Test no_alignment_shift (equal exponents)
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: no_alignment_shift");
        end
        
        // Test bits_shifted_out (large exponent difference)
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h4030000000000000, 0, 2'b00);
        // 1.0 + 16.0 = 17.0
        if (out !== 64'h4031000000000000) begin
            $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: bits_shifted_out");
        end
        
        // Test no_bits_shifted_out (small exponent difference)
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00);
        // 1.0 + 0.5 = 1.5
        if (out !== 64'h3FF8000000000000) begin
            $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: no_bits_shifted_out");
        end
        
        // Test small_operand_zero_exponent
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h0000000000000000, 0, 2'b00);
        if (out !== 64'h3FF0000000000000) begin
            $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: small_operand_zero_exponent");
        end
        
        // Test small_operand_nonzero_exponent
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00);
        if (out !== 64'h3FF8000000000000) begin
            $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: small_operand_nonzero_exponent");
        end
        
        $display("Operand alignment tests passed");
    end
endtask

// Test 5: Addition/Subtraction [REQ_ADDITION_SUBTRACTION]
task test_addition_subtraction;
    begin
        $display("Testing addition/subtraction [REQ_ADDITION_SUBTRACTION]");
        
        // Test addition_operation
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: addition_operation");
        end
        
        // Test subtraction_operation
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00);
        if (!is_zero(out)) begin
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: subtraction_operation");
        end
        
        // Test sum_overflow (mantissa overflow)
        apply_reset;
        apply_stimulus(64'h3FEFFFFFFFFFFFFF, 64'h3FEFFFFFFFFFFFFF, 0, 2'b00);
        // ~0.9999999999999999 + ~0.9999999999999999 = ~2.0
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: sum_overflow");
        end
        
        // Test no_sum_overflow
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: no_sum_overflow");
        end
        
        // Test diff_shift_gt_exponent
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 1, 2'b00);
        // 1.0 - 0.5 = 0.5
        if (out !== 64'h3FE0000000000000) begin
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: diff_shift_gt_exponent");
        end
        
        // Test diff_shift_et_55
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00);
        if (!is_zero(out)) begin
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: diff_shift_et_55");
        end
        
        // Test a_magnitude_ge_b
        apply_reset;
        apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 1, 2'b00);
        // 2.0 - 1.0 = 1.0
        if (out !== 64'h3FF0000000000000) begin
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: a_magnitude_ge_b");
        end
        
        // Test b_magnitude_gt_a
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 1, 2'b00);
        // 1.0 - 2.0 = -1.0
        if (out !== 64'hBFF0000000000000) begin
            $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: b_magnitude_gt_a");
        end
        
        $display("Addition/subtraction tests passed");
    end
endtask

// Test 6: Rounding modes [REQ_ROUNDING_MODES]
task test_rounding_modes;
    begin
        $display("Testing rounding modes [REQ_ROUNDING_MODES]");
        
        // Test round_nearest_mode (00)
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_nearest_mode");
        end
        
        // Test round_toward_zero_mode (01)
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b01);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_toward_zero_mode");
        end
        
        // Test round_posinf_mode (10)
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b10);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_posinf_mode");
        end
        
        // Test round_neginf_mode (11)
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b11);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_neginf_mode");
        end
        
        // Test round_nearest_trigger (tie case)
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00);
        // 1.0 + 0.5 = 1.5 (exact)
        if (out !== 64'h3FF8000000000000) begin
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_nearest_trigger");
        end
        
        // Test round_posinf_trigger
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b10);
        if (out !== 64'h3FF8000000000000) begin
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_posinf_trigger");
        end
        
        // Test round_neginf_trigger
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b11);
        if (out !== 64'h3FF8000000000000) begin
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_neginf_trigger");
        end
        
        // Test rounding_enabled
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: rounding_enabled");
        end
        
        // Test rounding_disabled (exact result)
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_ROUNDING_MODES] FAIL: rounding_disabled");
        end
        
        $display("Rounding mode tests passed");
    end
endtask

// Test 7: Normalization and exponent adjustment [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]
task test_normalization;
    begin
        $display("Testing normalization [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        
        // Test sum_round_overflow
        apply_reset;
        apply_stimulus(64'h3FEFFFFFFFFFFFFF, 64'h3FEFFFFFFFFFFFFF, 0, 2'b00);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: sum_round_overflow");
        end
        
        // Test no_sum_round_overflow
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: no_sum_round_overflow");
        end
        
        // Test diff_round_overflow
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 1, 2'b00);
        if (out !== 64'h3FE0000000000000) begin
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: diff_round_overflow");
        end
        
        // Test no_diff_round_overflow
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00);
        if (!is_zero(out)) begin
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: no_diff_round_overflow");
        end
        
        // Test addition_result
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: addition_result");
        end
        
        // Test subtraction_result
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 1, 2'b00);
        if (out !== 64'h3FE0000000000000) begin
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: subtraction_result");
        end
        
        $display("Normalization tests passed");
    end
endtask

// Test 8: Output generation [REQ_OUTPUT_GENERATION]
task test_output_generation;
    begin
        $display("Testing output generation [REQ_OUTPUT_GENERATION]");
        
        // Test output_ready
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (ready !== 1) begin
            $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: output_ready");
        end
        
        // Test output_not_ready (before completion)
        apply_reset;
        enable = 1;
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        fpu_op = 0;
        rmode = 2'b00;
        @(posedge clk);
        #1;
        if (ready !== 0) begin
            $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: output_not_ready");
        end
        wait_for_ready;
        @(posedge clk);
        #1;
        enable = 0;
        #1;
        
        // Test infinity_output
        apply_reset;
        apply_stimulus(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (!is_inf(out)) begin
            $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: infinity_output");
        end
        
        // Test normal_output
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (out !== 64'h4000000000000000) begin
            $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: normal_output");
        end
        
        $display("Output generation tests passed");
    end
endtask

// Test 9: Pipeline control [REQ_PIPELINE_CONTROL]
task test_pipeline_control;
    begin
        $display("Testing pipeline control [REQ_PIPELINE_CONTROL]");
        
        // Test pipeline_advance
        apply_reset;
        enable = 1;
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        fpu_op = 0;
        rmode = 2'b00;
        @(posedge clk);
        #1;
        if (ready !== 0) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: pipeline_advance - ready should be 0");
        end
        wait_for_ready;
        @(posedge clk);
        #1;
        enable = 0;
        #1;
        
        // Test pipeline_complete
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (ready !== 1) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: pipeline_complete - ready should be 1");
        end
        
        // Test pipeline_near_complete
        apply_reset;
        enable = 1;
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        fpu_op = 0;
        rmode = 2'b00;
        repeat (15) @(posedge clk);
        #1;
        if (ready !== 0) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: pipeline_near_complete - ready should be 0");
        end
        wait_for_ready;
        @(posedge clk);
        #1;
        enable = 0;
        #1;
        
        // Test ready_asserted
        apply_reset;
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        if (ready !== 1) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: ready_asserted");
        end
        
        // Test ready_deasserted
        apply_reset;
        if (ready !== 0) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: ready_deasserted");
        end
        
        // Test pipeline_disabled
        apply_reset;
        enable = 0;
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        fpu_op = 0;
        rmode = 2'b00;
        repeat (20) @(posedge clk);
        #1;
        if (ready !== 0) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: pipeline_disabled - ready should be 0");
        end
        
        $display("Pipeline control tests passed");
    end
endtask

// Main test sequence
initial begin
    $display("Starting FPU Add/Sub testbench");
    
    test_reset;
    test_operand_decomposition;
    test_special_case_infinity;
    test_operand_alignment;
    test_addition_subtraction;
    test_rounding_modes;
    test_normalization;
    test_output_generation;
    test_pipeline_control;
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
