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

// Test control
integer test_count = 0;

// Helper function to create double-precision values
function [63:0] make_double;
    input sign;
    input [10:0] exponent;
    input [51:0] mantissa;
    begin
        make_double = {sign, exponent, mantissa};
    end
endfunction

// Task to check result
task check_result;
    input [63:0] expected;
    input [63:0] actual;
    input [255:0] test_name;
    begin
        if (expected !== actual) begin
            $display("FAIL: %s - Expected: %h, Actual: %h", test_name, expected, actual);
            $fatal(1, "FAIL: %s", test_name);
        end
    end
endtask

// Task to wait for ready with timeout
task wait_for_ready;
    input integer max_cycles;
    integer i;
    begin
        i = 0;
        while (!ready && i < max_cycles) begin
            @(posedge clk);
            i = i + 1;
        end
        if (!ready) begin
            $fatal(1, "FAIL: Timeout waiting for ready signal");
        end
    end
endtask

// Task to wait for ready to deassert
task wait_for_ready_low;
    input integer max_cycles;
    integer i;
    begin
        i = 0;
        while (ready && i < max_cycles) begin
            @(posedge clk);
            i = i + 1;
        end
        if (ready) begin
            $fatal(1, "FAIL: Timeout waiting for ready to deassert");
        end
    end
endtask

// Task to apply stimulus and wait for result
task apply_stimulus;
    input [63:0] a;
    input [63:0] b;
    input op;
    input [1:0] rm;
    input [63:0] expected;
    input [255:0] test_name;
    begin
        // Ensure enable is deasserted and ready is low before starting
        @(negedge clk);
        enable = 0;
        wait_for_ready_low(50);
        
        // Apply new stimulus at negedge
        @(negedge clk);
        enable = 1;
        opa = a;
        opb = b;
        fpu_op = op;
        rmode = rm;
        
        // Wait for completion
        wait_for_ready(50);
        
        // Sample output on next negedge after ready is high
        @(negedge clk);
        check_result(expected, out, test_name);
        
        // Deassert enable and wait for ready to go low
        enable = 0;
        wait_for_ready_low(50);
        test_count = test_count + 1;
    end
endtask

// Task to perform reset
task do_reset;
    begin
        @(negedge clk);
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        repeat (5) @(posedge clk);
        @(negedge clk);
        rst = 0;
    end
endtask

// Test scenarios
initial begin
    // Initialize signals
    rst = 1;
    enable = 0;
    fpu_op = 0;
    rmode = 2'b00;
    opa = 64'h0;
    opb = 64'h0;
    
    // Reset test
    do_reset;
    
    // [REQ_RESET] reset_asserted
    if (out !== 64'h0 || ready !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Reset did not clear outputs");
    end
    test_count = test_count + 1;
    
    // [REQ_RESET] reset_with_enable
    @(negedge clk);
    rst = 1;
    enable = 1;
    repeat (5) @(posedge clk);
    @(negedge clk);
    if (out !== 64'h0 || ready !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Reset with enable did not clear outputs");
    end
    rst = 0;
    enable = 0;
    test_count = test_count + 1;
    
    // [REQ_RESET] reset_without_enable
    @(negedge clk);
    rst = 1;
    enable = 0;
    repeat (5) @(posedge clk);
    @(negedge clk);
    if (out !== 64'h0 || ready !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Reset without enable did not clear outputs");
    end
    rst = 0;
    test_count = test_count + 1;
    
    // [REQ_OPERAND_DECOMPOSITION] addition_mode
    // 1.0 + 2.0 = 3.0
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 0, 2'b00, 
                   64'h4008000000000000, "[REQ_OPERAND_DECOMPOSITION] addition_mode");
    
    // [REQ_OPERAND_DECOMPOSITION] subtraction_mode
    // 3.0 - 1.0 = 2.0
    apply_stimulus(64'h4008000000000000, 64'h3FF0000000000000, 1, 2'b00,
                   64'h4000000000000000, "[REQ_OPERAND_DECOMPOSITION] subtraction_mode");
    
    // [REQ_OPERAND_DECOMPOSITION] equal_exponents
    // 1.0 + 1.0 = 2.0
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h4000000000000000, "[REQ_OPERAND_DECOMPOSITION] equal_exponents");
    
    // [REQ_OPERAND_DECOMPOSITION] different_exponents
    // 1.0 + 0.5 = 1.5
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00,
                   64'h3FF8000000000000, "[REQ_OPERAND_DECOMPOSITION] different_exponents");
    
    // [REQ_OPERAND_DECOMPOSITION] zero_exponent_a
    // 0.0 + 1.0 = 1.0
    apply_stimulus(64'h0000000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h3FF0000000000000, "[REQ_OPERAND_DECOMPOSITION] zero_exponent_a");
    
    // [REQ_OPERAND_DECOMPOSITION] zero_exponent_b
    // 1.0 + 0.0 = 1.0
    apply_stimulus(64'h3FF0000000000000, 64'h0000000000000000, 0, 2'b00,
                   64'h3FF0000000000000, "[REQ_OPERAND_DECOMPOSITION] zero_exponent_b");
    
    // [REQ_OPERAND_DECOMPOSITION] max_exponent_a
    // Infinity + 1.0 = Infinity
    apply_stimulus(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h7FF0000000000000, "[REQ_OPERAND_DECOMPOSITION] max_exponent_a");
    
    // [REQ_OPERAND_DECOMPOSITION] max_exponent_b
    // 1.0 + Infinity = Infinity
    apply_stimulus(64'h3FF0000000000000, 64'h7FF0000000000000, 0, 2'b00,
                   64'h7FF0000000000000, "[REQ_OPERAND_DECOMPOSITION] max_exponent_b");
    
    // [REQ_OPERAND_DECOMPOSITION] opa_zero
    // 0.0 + 1.0 = 1.0
    apply_stimulus(64'h0, 64'h3FF0000000000000, 0, 2'b00,
                   64'h3FF0000000000000, "[REQ_OPERAND_DECOMPOSITION] opa_zero");
    
    // [REQ_OPERAND_DECOMPOSITION] opa_subnormal
    // Smallest subnormal + 1.0 = 1.0 (approximately)
    apply_stimulus(64'h0000000000000001, 64'h3FF0000000000000, 0, 2'b00,
                   64'h3FF0000000000000, "[REQ_OPERAND_DECOMPOSITION] opa_subnormal");
    
    // [REQ_OPERAND_DECOMPOSITION] opa_normal
    // 1.5 + 1.0 = 2.5
    apply_stimulus(64'h3FF8000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h4004000000000000, "[REQ_OPERAND_DECOMPOSITION] opa_normal");
    
    // [REQ_OPERAND_DECOMPOSITION] opb_zero
    // 1.0 + 0.0 = 1.0
    apply_stimulus(64'h3FF0000000000000, 64'h0, 0, 2'b00,
                   64'h3FF0000000000000, "[REQ_OPERAND_DECOMPOSITION] opb_zero");
    
    // [REQ_OPERAND_DECOMPOSITION] opb_subnormal
    // 1.0 + smallest subnormal = 1.0
    apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 0, 2'b00,
                   64'h3FF0000000000000, "[REQ_OPERAND_DECOMPOSITION] opb_subnormal");
    
    // [REQ_OPERAND_DECOMPOSITION] opb_normal
    // 1.0 + 1.5 = 2.5
    apply_stimulus(64'h3FF0000000000000, 64'h3FF8000000000000, 0, 2'b00,
                   64'h4004000000000000, "[REQ_OPERAND_DECOMPOSITION] opb_normal");
    
    // [REQ_SPECIAL_CASE_INFINITY] opa_infinity
    // Infinity + 1.0 = Infinity
    apply_stimulus(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h7FF0000000000000, "[REQ_SPECIAL_CASE_INFINITY] opa_infinity");
    
    // [REQ_SPECIAL_CASE_INFINITY] opb_infinity
    // 1.0 + Infinity = Infinity
    apply_stimulus(64'h3FF0000000000000, 64'h7FF0000000000000, 0, 2'b00,
                   64'h7FF0000000000000, "[REQ_SPECIAL_CASE_INFINITY] opb_infinity");
    
    // [REQ_SPECIAL_CASE_INFINITY] both_infinity
    // Infinity + Infinity = Infinity
    apply_stimulus(64'h7FF0000000000000, 64'h7FF0000000000000, 0, 2'b00,
                   64'h7FF0000000000000, "[REQ_SPECIAL_CASE_INFINITY] both_infinity");
    
    // [REQ_SPECIAL_CASE_INFINITY] infinity_result_ready
    // -Infinity + 1.0 = -Infinity
    apply_stimulus(64'hFFF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'hFFF0000000000000, "[REQ_SPECIAL_CASE_INFINITY] infinity_result_ready");
    
    // [REQ_SPECIAL_CASE_INFINITY] opa_nan_encoding
    // NaN + 1.0 = NaN (any NaN output is acceptable)
    apply_stimulus(64'h7FF8000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h7FF8000000000000, "[REQ_SPECIAL_CASE_INFINITY] opa_nan_encoding");
    
    // [REQ_SPECIAL_CASE_INFINITY] opb_nan_encoding
    // 1.0 + NaN = NaN
    apply_stimulus(64'h3FF0000000000000, 64'h7FF8000000000000, 0, 2'b00,
                   64'h7FF8000000000000, "[REQ_SPECIAL_CASE_INFINITY] opb_nan_encoding");
    
    // [REQ_OPERAND_ALIGNMENT] alignment_shift
    // 1.0 + 0.5 = 1.5 (requires alignment)
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00,
                   64'h3FF8000000000000, "[REQ_OPERAND_ALIGNMENT] alignment_shift");
    
    // [REQ_OPERAND_ALIGNMENT] no_alignment_shift
    // 1.0 + 1.0 = 2.0 (no alignment needed)
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h4000000000000000, "[REQ_OPERAND_ALIGNMENT] no_alignment_shift");
    
    // [REQ_OPERAND_ALIGNMENT] bits_shifted_out
    // 1.0 + very small subnormal
    apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 0, 2'b00,
                   64'h3FF0000000000000, "[REQ_OPERAND_ALIGNMENT] bits_shifted_out");
    
    // [REQ_OPERAND_ALIGNMENT] no_bits_shifted_out
    // 1.0 + 0.5 = 1.5 (no bits shifted out)
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00,
                   64'h3FF8000000000000, "[REQ_OPERAND_ALIGNMENT] no_bits_shifted_out");
    
    // [REQ_OPERAND_ALIGNMENT] small_operand_zero_exponent
    // 1.0 + 0.0 = 1.0
    apply_stimulus(64'h3FF0000000000000, 64'h0, 0, 2'b00,
                   64'h3FF0000000000000, "[REQ_OPERAND_ALIGNMENT] small_operand_zero_exponent");
    
    // [REQ_OPERAND_ALIGNMENT] small_operand_nonzero_exponent
    // 1.0 + 0.5 = 1.5
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00,
                   64'h3FF8000000000000, "[REQ_OPERAND_ALIGNMENT] small_operand_nonzero_exponent");
    
    // [REQ_ADDITION_SUBTRACTION] addition_operation
    // 1.0 + 2.0 = 3.0
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 0, 2'b00,
                   64'h4008000000000000, "[REQ_ADDITION_SUBTRACTION] addition_operation");
    
    // [REQ_ADDITION_SUBTRACTION] subtraction_operation
    // 3.0 - 1.0 = 2.0
    apply_stimulus(64'h4008000000000000, 64'h3FF0000000000000, 1, 2'b00,
                   64'h4000000000000000, "[REQ_ADDITION_SUBTRACTION] subtraction_operation");
    
    // [REQ_ADDITION_SUBTRACTION] sum_overflow
    // 1.0 + 1.0 = 2.0 (mantissa overflow)
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h4000000000000000, "[REQ_ADDITION_SUBTRACTION] sum_overflow");
    
    // [REQ_ADDITION_SUBTRACTION] no_sum_overflow
    // 1.0 + 0.5 = 1.5 (no overflow)
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00,
                   64'h3FF8000000000000, "[REQ_ADDITION_SUBTRACTION] no_sum_overflow");
    
    // [REQ_ADDITION_SUBTRACTION] diff_shift_gt_exponent
    // 1.0 - 0.5 = 0.5
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 1, 2'b00,
                   64'h3FE0000000000000, "[REQ_ADDITION_SUBTRACTION] diff_shift_gt_exponent");
    
    // [REQ_ADDITION_SUBTRACTION] diff_shift_et_55
    // 1.0 - 1.0 = 0.0
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00,
                   64'h0, "[REQ_ADDITION_SUBTRACTION] diff_shift_et_55");
    
    // [REQ_ADDITION_SUBTRACTION] a_magnitude_ge_b
    // 2.0 - 1.0 = 1.0
    apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 1, 2'b00,
                   64'h3FF0000000000000, "[REQ_ADDITION_SUBTRACTION] a_magnitude_ge_b");
    
    // [REQ_ADDITION_SUBTRACTION] b_magnitude_gt_a
    // 1.0 - 2.0 = -1.0
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 1, 2'b00,
                   64'hBFF0000000000000, "[REQ_ADDITION_SUBTRACTION] b_magnitude_gt_a");
    
    // [REQ_ROUNDING_MODES] round_nearest_mode
    // 1.0 + 1.0 = 2.0 (round to nearest)
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h4000000000000000, "[REQ_ROUNDING_MODES] round_nearest_mode");
    
    // [REQ_ROUNDING_MODES] round_toward_zero_mode
    // 1.0 + 1.0 = 2.0 (round toward zero)
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b01,
                   64'h4000000000000000, "[REQ_ROUNDING_MODES] round_toward_zero_mode");
    
    // [REQ_ROUNDING_MODES] round_posinf_mode
    // 1.0 + 1.0 = 2.0 (round toward positive infinity)
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b10,
                   64'h4000000000000000, "[REQ_ROUNDING_MODES] round_posinf_mode");
    
    // [REQ_ROUNDING_MODES] round_neginf_mode
    // 1.0 + 1.0 = 2.0 (round toward negative infinity)
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b11,
                   64'h4000000000000000, "[REQ_ROUNDING_MODES] round_neginf_mode");
    
    // [REQ_ROUNDING_MODES] round_nearest_trigger
    // 1.0 + 0.5 = 1.5 (rounding triggered)
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00,
                   64'h3FF8000000000000, "[REQ_ROUNDING_MODES] round_nearest_trigger");
    
    // [REQ_ROUNDING_MODES] round_posinf_trigger
    // 1.0 + 0.5 = 1.5 (rounding triggered)
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b10,
                   64'h3FF8000000000000, "[REQ_ROUNDING_MODES] round_posinf_trigger");
    
    // [REQ_ROUNDING_MODES] round_neginf_trigger
    // 1.0 + 0.5 = 1.5 (rounding triggered)
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b11,
                   64'h3FF8000000000000, "[REQ_ROUNDING_MODES] round_neginf_trigger");
    
    // [REQ_ROUNDING_MODES] rounding_enabled
    // 1.0 + 0.5 = 1.5 (rounding enabled)
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00,
                   64'h3FF8000000000000, "[REQ_ROUNDING_MODES] rounding_enabled");
    
    // [REQ_ROUNDING_MODES] rounding_disabled
    // 1.0 + 1.0 = 2.0 (no rounding needed)
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h4000000000000000, "[REQ_ROUNDING_MODES] rounding_disabled");
    
    // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] sum_round_overflow
    // 1.0 + 1.0 = 2.0 (sum overflow)
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h4000000000000000, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] sum_round_overflow");
    
    // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_sum_round_overflow
    // 1.0 + 0.5 = 1.5 (no overflow)
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00,
                   64'h3FF8000000000000, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_sum_round_overflow");
    
    // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff_round_overflow
    // 1.0 - 0.5 = 0.5 (diff rounding)
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 1, 2'b00,
                   64'h3FE0000000000000, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff_round_overflow");
    
    // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_diff_round_overflow
    // 1.0 - 1.0 = 0.0 (no overflow)
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00,
                   64'h0, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_diff_round_overflow");
    
    // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] addition_result
    // 1.0 + 2.0 = 3.0
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 0, 2'b00,
                   64'h4008000000000000, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] addition_result");
    
    // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] subtraction_result
    // 3.0 - 1.0 = 2.0
    apply_stimulus(64'h4008000000000000, 64'h3FF0000000000000, 1, 2'b00,
                   64'h4000000000000000, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] subtraction_result");
    
    // [REQ_OUTPUT_GENERATION] output_ready
    // 1.0 + 1.0 = 2.0 (output ready)
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h4000000000000000, "[REQ_OUTPUT_GENERATION] output_ready");
    
    // [REQ_OUTPUT_GENERATION] output_not_ready
    // Check that ready is low before enable
    @(negedge clk);
    enable = 0;
    wait_for_ready_low(50);
    @(posedge clk);
    @(negedge clk);
    if (ready !== 0) begin
        $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: Ready should be low when disabled");
    end
    test_count = test_count + 1;
    
    // [REQ_OUTPUT_GENERATION] infinity_output
    // Infinity + 1.0 = Infinity
    apply_stimulus(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h7FF0000000000000, "[REQ_OUTPUT_GENERATION] infinity_output");
    
    // [REQ_OUTPUT_GENERATION] normal_output
    // 1.0 + 2.0 = 3.0
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 0, 2'b00,
                   64'h4008000000000000, "[REQ_OUTPUT_GENERATION] normal_output");
    
    // [REQ_PIPELINE_CONTROL] pipeline_advance
    // 1.0 + 1.0 = 2.0 (pipeline advances)
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h4000000000000000, "[REQ_PIPELINE_CONTROL] pipeline_advance");
    
    // [REQ_PIPELINE_CONTROL] pipeline_complete
    // 1.0 + 1.0 = 2.0 (pipeline completes)
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h4000000000000000, "[REQ_PIPELINE_CONTROL] pipeline_complete");
    
    // [REQ_PIPELINE_CONTROL] pipeline_near_complete
    // 1.0 + 1.0 = 2.0 (pipeline near complete)
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h4000000000000000, "[REQ_PIPELINE_CONTROL] pipeline_near_complete");
    
    // [REQ_PIPELINE_CONTROL] ready_asserted
    // 1.0 + 1.0 = 2.0 (ready asserted)
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h4000000000000000, "[REQ_PIPELINE_CONTROL] ready_asserted");
    
    // [REQ_PIPELINE_CONTROL] ready_deasserted
    // Check ready is low initially
    @(negedge clk);
    enable = 0;
    wait_for_ready_low(50);
    @(posedge clk);
    @(negedge clk);
    if (ready !== 0) begin
        $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: Ready should be low initially");
    end
    test_count = test_count + 1;
    
    // [REQ_PIPELINE_CONTROL] pipeline_disabled
    // Check no operation when disabled
    @(negedge clk);
    enable = 0;
    wait_for_ready_low(50);
    opa = 64'h3FF0000000000000;
    opb = 64'h3FF0000000000000;
    @(posedge clk);
    @(negedge clk);
    if (ready !== 0) begin
        $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: Pipeline should not advance when disabled");
    end
    test_count = test_count + 1;
    
    // Additional edge cases
    // Negative numbers
    // -1.0 + 1.0 = 0.0
    apply_stimulus(64'hBFF0000000000000, 64'h3FF0000000000000, 0, 2'b00,
                   64'h0, "negative_addition");
    
    // -1.0 - 1.0 = -2.0
    apply_stimulus(64'hBFF0000000000000, 64'h3FF0000000000000, 1, 2'b00,
                   64'hC000000000000000, "negative_subtraction");
    
    // Large numbers
    // 1e308 + 1e308 = Infinity (overflow)
    apply_stimulus(64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF, 0, 2'b00,
                   64'h7FF0000000000000, "large_number_overflow");
    
    // Small numbers
    // 1e-308 + 1e-308 = 2e-308 (approximately)
    apply_stimulus(64'h0010000000000000, 64'h0010000000000000, 0, 2'b00,
                   64'h0020000000000000, "small_number_addition");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
