`timescale 1ns/1ps

module tb_fpu_addsub;

// DUT signals
logic clk;
logic rst;
logic enable;
logic fpu_op;
logic [1:0] rmode;
logic [63:0] opa, opb;
logic [63:0] out;
logic ready;

// Clock generation
initial clk = 0;
always #5 clk = ~clk;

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

// Helper functions
function automatic logic [63:0] make_double(
    input logic sign,
    input logic [10:0] exponent,
    input logic [51:0] mantissa
);
    return {sign, exponent, mantissa};
endfunction

function automatic logic [63:0] make_infinity(input logic sign);
    return {sign, 11'h7FF, 52'h0};
endfunction

function automatic logic [63:0] make_nan();
    return {1'b0, 11'h7FF, 52'h1};
endfunction

function automatic logic [63:0] make_zero(input logic sign);
    return {sign, 11'h0, 52'h0};
endfunction

function automatic logic is_nan(input logic [63:0] val);
    return (val[62:52] == 11'h7FF) && (val[51:0] != 52'h0);
endfunction

function automatic logic is_infinity(input logic [63:0] val);
    return (val[62:52] == 11'h7FF) && (val[51:0] == 52'h0);
endfunction

// Task to apply stimulus and wait for result with proper synchronization
task automatic apply_and_wait(
    input logic rst_val,
    input logic enable_val,
    input logic fpu_op_val,
    input logic [1:0] rmode_val,
    input logic [63:0] opa_val,
    input logic [63:0] opb_val,
    input int max_cycles,
    output logic [63:0] result,
    output logic result_ready
);
    begin
        // Apply stimulus on negative edge to avoid race with DUT sampling
        @(negedge clk);
        rst = rst_val;
        enable = enable_val;
        fpu_op = fpu_op_val;
        rmode = rmode_val;
        opa = opa_val;
        opb = opb_val;
        
        result_ready = 0;
        result = 64'h0;
        
        // Wait for ready with proper synchronization
        for (int i = 0; i < max_cycles; i++) begin
            @(posedge clk);
            #1; // Small delay to let outputs settle
            if (ready) begin
                // Wait one more cycle to ensure output is stable
                @(posedge clk);
                #1;
                result = out;
                result_ready = 1;
                break;
            end
        end
        
        // If not ready after max cycles, report failure
        if (!result_ready) begin
            $fatal(1, "FAIL: Timeout waiting for ready signal");
        end
    end
endtask

// Task to reset DUT properly
task automatic reset_dut();
    begin
        @(negedge clk);
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        @(posedge clk);
        #1;
        @(negedge clk);
        rst = 0;
        @(posedge clk);
        #1;
    end
endtask

// Test 1: Reset behavior [REQ_RESET]
task automatic test_reset();
    begin
        logic [63:0] result;
        logic result_ready;
        
        $display("Testing reset behavior [REQ_RESET]");
        
        // Reset asserted with enable
        @(negedge clk);
        rst = 1;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        if (out !== 64'h0) $fatal(1, "[REQ_RESET] FAIL: reset_asserted - output not zero");
        if (ready !== 0) $fatal(1, "[REQ_RESET] FAIL: reset_asserted - ready not zero");
        
        // Reset asserted without enable
        @(negedge clk);
        rst = 1;
        enable = 0;
        @(posedge clk);
        #1;
        if (out !== 64'h0) $fatal(1, "[REQ_RESET] FAIL: reset_without_enable - output not zero");
        if (ready !== 0) $fatal(1, "[REQ_RESET] FAIL: reset_without_enable - ready not zero");
        
        // Reset with enable
        @(negedge clk);
        rst = 1;
        enable = 1;
        @(posedge clk);
        #1;
        if (out !== 64'h0) $fatal(1, "[REQ_RESET] FAIL: reset_with_enable - output not zero");
        if (ready !== 0) $fatal(1, "[REQ_RESET] FAIL: reset_with_enable - ready not zero");
        
        reset_dut();
    end
endtask

// Test 2: Operand decomposition [REQ_OPERAND_DECOMPOSITION]
task automatic test_operand_decomposition();
    begin
        logic [63:0] result;
        logic result_ready;
        
        $display("Testing operand decomposition [REQ_OPERAND_DECOMPOSITION]");
        
        // Addition mode with normal operands
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h4000000000000000) $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: addition_mode - expected %h got %h", 64'h4000000000000000, result);
        
        // Subtraction mode
        reset_dut();
        apply_and_wait(0, 1, 1, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h0) $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: subtraction_mode - expected %h got %h", 64'h0, result);
        
        // Equal exponents
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h4000000000000000) $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: equal_exponents - expected %h got %h", 64'h4000000000000000, result);
        
        // Different exponents
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000, 30, result, result_ready);
        if (result !== 64'h4008000000000000) $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: different_exponents - expected %h got %h", 64'h4008000000000000, result);
        
        // Zero exponent operands
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h0000000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h3FF0000000000000) $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: zero_exponent_a - expected %h got %h", 64'h3FF0000000000000, result);
        
        // Max exponent operands - max normal + 1.0 rounds to max normal (not infinity)
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h7FEFFFFFFFFFFFFF, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h7FEFFFFFFFFFFFFF) $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: max_exponent_a - expected %h got %h", 64'h7FEFFFFFFFFFFFFF, result);
        
        // Subnormal operands
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h0000000000000001, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h3FF0000000000000) $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: opa_subnormal - expected %h got %h", 64'h3FF0000000000000, result);
    end
endtask

// Test 3: Special case infinity [REQ_SPECIAL_CASE_INFINITY]
task automatic test_special_infinity();
    begin
        logic [63:0] result;
        logic result_ready;
        
        $display("Testing special case infinity [REQ_SPECIAL_CASE_INFINITY]");
        
        // opa infinity
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h7FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (!is_infinity(result)) $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: opa_infinity - expected infinity got %h", result);
        
        // opb infinity
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h3FF0000000000000, 64'h7FF0000000000000, 30, result, result_ready);
        if (!is_infinity(result)) $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: opb_infinity - expected infinity got %h", result);
        
        // Both infinity
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h7FF0000000000000, 64'h7FF0000000000000, 30, result, result_ready);
        if (!is_infinity(result)) $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: both_infinity - expected infinity got %h", result);
        
        // NaN encoding - opa is NaN
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h7FF8000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (!is_nan(result) && !is_infinity(result)) 
            $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: opa_nan_encoding - expected NaN or infinity got %h", result);
        
        // NaN encoding - opb is NaN
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h3FF0000000000000, 64'h7FF8000000000000, 30, result, result_ready);
        if (!is_nan(result) && !is_infinity(result)) 
            $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: opb_nan_encoding - expected NaN or infinity got %h", result);
    end
endtask

// Test 4: Operand alignment [REQ_OPERAND_ALIGNMENT]
task automatic test_operand_alignment();
    begin
        logic [63:0] result;
        logic result_ready;
        
        $display("Testing operand alignment [REQ_OPERAND_ALIGNMENT]");
        
        // Alignment shift needed
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h4000000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h4008000000000000) $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: alignment_shift - expected %h got %h", 64'h4008000000000000, result);
        
        // No alignment shift needed
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h4000000000000000) $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: no_alignment_shift - expected %h got %h", 64'h4000000000000000, result);
        
        // Small operand with zero exponent
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h3FF0000000000000, 64'h0000000000000000, 30, result, result_ready);
        if (result !== 64'h3FF0000000000000) $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: small_operand_zero_exponent - expected %h got %h", 64'h3FF0000000000000, result);
        
        // Small operand with non-zero exponent - 2.0 + 0.5 = 2.5
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h4000000000000000, 64'h3FE0000000000000, 30, result, result_ready);
        if (result !== 64'h4004000000000000) $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: small_operand_nonzero_exponent - expected %h got %h", 64'h4004000000000000, result);
    end
endtask

// Test 5: Addition/Subtraction [REQ_ADDITION_SUBTRACTION]
task automatic test_addition_subtraction();
    begin
        logic [63:0] result;
        logic result_ready;
        
        $display("Testing addition/subtraction [REQ_ADDITION_SUBTRACTION]");
        
        // Addition operation
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h4000000000000000) $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: addition_operation - expected %h got %h", 64'h4000000000000000, result);
        
        // Subtraction operation
        reset_dut();
        apply_and_wait(0, 1, 1, 2'b00, 64'h4000000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h3FF0000000000000) $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: subtraction_operation - expected %h got %h", 64'h3FF0000000000000, result);
        
        // Sum overflow - two max normal values added together
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF, 30, result, result_ready);
        if (!is_infinity(result)) $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: sum_overflow - expected infinity got %h", result);
        
        // No sum overflow
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h4000000000000000) $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: no_sum_overflow - expected %h got %h", 64'h4000000000000000, result);
        
        // a magnitude >= b
        reset_dut();
        apply_and_wait(0, 1, 1, 2'b00, 64'h4000000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h3FF0000000000000) $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: a_magnitude_ge_b - expected %h got %h", 64'h3FF0000000000000, result);
        
        // b magnitude > a
        reset_dut();
        apply_and_wait(0, 1, 1, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000, 30, result, result_ready);
        if (result !== 64'hBFF0000000000000) $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: b_magnitude_gt_a - expected %h got %h", 64'hBFF0000000000000, result);
    end
endtask

// Test 6: Rounding modes [REQ_ROUNDING_MODES]
task automatic test_rounding_modes();
    begin
        logic [63:0] result;
        logic result_ready;
        
        $display("Testing rounding modes [REQ_ROUNDING_MODES]");
        
        // Round to nearest even
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h4000000000000000) $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_nearest_mode - expected %h got %h", 64'h4000000000000000, result);
        
        // Round toward zero
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b01, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h4000000000000000) $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_toward_zero_mode - expected %h got %h", 64'h4000000000000000, result);
        
        // Round toward positive infinity
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b10, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h4000000000000000) $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_posinf_mode - expected %h got %h", 64'h4000000000000000, result);
        
        // Round toward negative infinity
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b11, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h4000000000000000) $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_neginf_mode - expected %h got %h", 64'h4000000000000000, result);
        
        // Rounding enabled (non-zero result)
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h4000000000000000) $fatal(1, "[REQ_ROUNDING_MODES] FAIL: rounding_enabled - expected %h got %h", 64'h4000000000000000, result);
        
        // Rounding disabled (zero result)
        reset_dut();
        apply_and_wait(0, 1, 1, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h0) $fatal(1, "[REQ_ROUNDING_MODES] FAIL: rounding_disabled - expected %h got %h", 64'h0, result);
    end
endtask

// Test 7: Normalization and exponent adjustment [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]
task automatic test_normalization();
    begin
        logic [63:0] result;
        logic result_ready;
        
        $display("Testing normalization [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        
        // Sum round overflow - two max normal values
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF, 30, result, result_ready);
        if (!is_infinity(result)) $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: sum_round_overflow - expected infinity got %h", result);
        
        // No sum round overflow
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h4000000000000000) $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: no_sum_round_overflow - expected %h got %h", 64'h4000000000000000, result);
        
        // Addition result
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h4000000000000000) $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: addition_result - expected %h got %h", 64'h4000000000000000, result);
        
        // Subtraction result
        reset_dut();
        apply_and_wait(0, 1, 1, 2'b00, 64'h4000000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h3FF0000000000000) $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: subtraction_result - expected %h got %h", 64'h3FF0000000000000, result);
    end
endtask

// Test 8: Output generation [REQ_OUTPUT_GENERATION]
task automatic test_output_generation();
    begin
        logic [63:0] result;
        logic result_ready;
        
        $display("Testing output generation [REQ_OUTPUT_GENERATION]");
        
        // Normal output
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h4000000000000000) $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: normal_output - expected %h got %h", 64'h4000000000000000, result);
        
        // Infinity output
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h7FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (!is_infinity(result)) $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: infinity_output - expected infinity got %h", result);
        
        // Output not ready initially
        reset_dut();
        @(negedge clk);
        enable = 0;
        @(posedge clk);
        #1;
        if (ready !== 0) $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: output_not_ready - ready should be 0");
    end
endtask

// Test 9: Pipeline control [REQ_PIPELINE_CONTROL]
task automatic test_pipeline_control();
    begin
        logic [63:0] result;
        logic result_ready;
        
        $display("Testing pipeline control [REQ_PIPELINE_CONTROL]");
        
        // Pipeline disabled
        reset_dut();
        @(negedge clk);
        enable = 0;
        @(posedge clk);
        #1;
        if (ready !== 0) $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: pipeline_disabled - ready should be 0");
        
        // Pipeline advance and complete
        reset_dut();
        apply_and_wait(0, 1, 0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000, 30, result, result_ready);
        if (result !== 64'h4000000000000000) $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: pipeline_complete - incorrect output %h", result);
        
        // Check ready is not immediately asserted after enable
        reset_dut();
        @(negedge clk);
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        @(posedge clk);
        #1;
        if (ready !== 0) $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: ready_deasserted - ready should be 0 initially");
        
        // Wait for pipeline to complete
        for (int i = 0; i < 30; i++) begin
            @(posedge clk);
            #1;
            if (ready) break;
        end
        if (ready !== 1) $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: ready_asserted - ready should be 1 after completion");
    end
endtask

// Main test sequence
initial begin
    // Initialize signals
    rst = 1;
    enable = 0;
    fpu_op = 0;
    rmode = 2'b00;
    opa = 64'h0;
    opb = 64'h0;
    
    // Apply initial reset
    @(posedge clk);
    #1;
    @(negedge clk);
    rst = 0;
    @(posedge clk);
    #1;
    
    // Run all tests
    test_reset();
    test_operand_decomposition();
    test_special_infinity();
    test_operand_alignment();
    test_addition_subtraction();
    test_rounding_modes();
    test_normalization();
    test_output_generation();
    test_pipeline_control();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #200000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
