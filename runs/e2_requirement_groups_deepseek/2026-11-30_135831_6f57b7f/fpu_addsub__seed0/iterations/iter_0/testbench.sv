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

// Testbench helper functions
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

// Test task to apply stimulus and wait for result
task automatic apply_and_wait(
    input logic rst_val,
    input logic enable_val,
    input logic fpu_op_val,
    input logic [1:0] rmode_val,
    input logic [63:0] opa_val,
    input logic [63:0] opb_val,
    input int max_cycles
);
    begin
        rst = rst_val;
        enable = enable_val;
        fpu_op = fpu_op_val;
        rmode = rmode_val;
        opa = opa_val;
        opb = opb_val;
        
        // Wait for ready
        for (int i = 0; i < max_cycles; i++) begin
            @(posedge clk);
            if (ready) break;
        end
    end
endtask

// Test 1: Reset behavior [REQ_RESET]
task automatic test_reset();
    begin
        $display("Testing reset behavior [REQ_RESET]");
        
        // Reset asserted with enable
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
        rst = 1;
        enable = 0;
        @(posedge clk);
        #1;
        if (out !== 64'h0) $fatal(1, "[REQ_RESET] FAIL: reset_without_enable - output not zero");
        if (ready !== 0) $fatal(1, "[REQ_RESET] FAIL: reset_without_enable - ready not zero");
        
        // Reset with enable
        rst = 1;
        enable = 1;
        @(posedge clk);
        #1;
        if (out !== 64'h0) $fatal(1, "[REQ_RESET] FAIL: reset_with_enable - output not zero");
        if (ready !== 0) $fatal(1, "[REQ_RESET] FAIL: reset_with_enable - ready not zero");
        
        rst = 0;
        @(posedge clk);
        #1;
    end
endtask

// Test 2: Operand decomposition [REQ_OPERAND_DECOMPOSITION]
task automatic test_operand_decomposition();
    begin
        logic [63:0] expected;
        $display("Testing operand decomposition [REQ_OPERAND_DECOMPOSITION]");
        
        // Addition mode with normal operands
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        // Wait for pipeline to complete
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4000000000000000; // 2.0
        if (out !== expected) $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: addition_mode - expected %h got %h", expected, out);
        
        // Subtraction mode
        rst = 0;
        enable = 1;
        fpu_op = 1;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h0; // 0.0
        if (out !== expected) $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: subtraction_mode - expected %h got %h", expected, out);
        
        // Equal exponents
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4000000000000000; // 2.0
        if (out !== expected) $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: equal_exponents - expected %h got %h", expected, out);
        
        // Different exponents
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4008000000000000; // 3.0
        if (out !== expected) $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: different_exponents - expected %h got %h", expected, out);
        
        // Zero exponent operands
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0000000000000000; // 0.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h3FF0000000000000; // 1.0
        if (out !== expected) $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: zero_exponent_a - expected %h got %h", expected, out);
        
        // Max exponent operands
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h7FEFFFFFFFFFFFFF; // max normal
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        // Should be infinity
        expected = 64'h7FF0000000000000;
        if (out !== expected) $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: max_exponent_a - expected %h got %h", expected, out);
        
        // Subnormal operands
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0000000000000001; // min subnormal
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h3FF0000000000000; // 1.0
        if (out !== expected) $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: opa_subnormal - expected %h got %h", expected, out);
    end
endtask

// Test 3: Special case infinity [REQ_SPECIAL_CASE_INFINITY]
task automatic test_special_infinity();
    begin
        logic [63:0] expected;
        $display("Testing special case infinity [REQ_SPECIAL_CASE_INFINITY]");
        
        // opa infinity
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h7FF0000000000000; // +inf
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h7FF0000000000000; // +inf
        if (out !== expected) $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: opa_infinity - expected %h got %h", expected, out);
        
        // opb infinity
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h7FF0000000000000; // +inf
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h7FF0000000000000; // +inf
        if (out !== expected) $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: opb_infinity - expected %h got %h", expected, out);
        
        // Both infinity
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h7FF0000000000000; // +inf
        opb = 64'h7FF0000000000000; // +inf
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h7FF0000000000000; // +inf
        if (out !== expected) $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: both_infinity - expected %h got %h", expected, out);
        
        // NaN encoding
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h7FF8000000000000; // NaN
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        // NaN result should have exponent all ones and non-zero mantissa
        if (out[62:52] !== 11'h7FF || out[51:0] === 52'h0) 
            $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: opa_nan_encoding - expected NaN got %h", out);
    end
endtask

// Test 4: Operand alignment [REQ_OPERAND_ALIGNMENT]
task automatic test_operand_alignment();
    begin
        logic [63:0] expected;
        $display("Testing operand alignment [REQ_OPERAND_ALIGNMENT]");
        
        // Alignment shift needed
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4008000000000000; // 3.0
        if (out !== expected) $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: alignment_shift - expected %h got %h", expected, out);
        
        // No alignment shift needed
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4000000000000000; // 2.0
        if (out !== expected) $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: no_alignment_shift - expected %h got %h", expected, out);
        
        // Small operand with zero exponent
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h0000000000000000; // 0.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h3FF0000000000000; // 1.0
        if (out !== expected) $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: small_operand_zero_exponent - expected %h got %h", expected, out);
        
        // Small operand with non-zero exponent
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FE0000000000000; // 0.5
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4008000000000000; // 2.5
        if (out !== expected) $fatal(1, "[REQ_OPERAND_ALIGNMENT] FAIL: small_operand_nonzero_exponent - expected %h got %h", expected, out);
    end
endtask

// Test 5: Addition/Subtraction [REQ_ADDITION_SUBTRACTION]
task automatic test_addition_subtraction();
    begin
        logic [63:0] expected;
        $display("Testing addition/subtraction [REQ_ADDITION_SUBTRACTION]");
        
        // Addition operation
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4000000000000000; // 2.0
        if (out !== expected) $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: addition_operation - expected %h got %h", expected, out);
        
        // Subtraction operation
        rst = 0;
        enable = 1;
        fpu_op = 1;
        rmode = 2'b00;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h3FF0000000000000; // 1.0
        if (out !== expected) $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: subtraction_operation - expected %h got %h", expected, out);
        
        // Sum overflow
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h7FEFFFFFFFFFFFFF; // max normal
        opb = 64'h7FEFFFFFFFFFFFFF; // max normal
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h7FF0000000000000; // inf
        if (out !== expected) $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: sum_overflow - expected %h got %h", expected, out);
        
        // No sum overflow
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4000000000000000; // 2.0
        if (out !== expected) $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: no_sum_overflow - expected %h got %h", expected, out);
        
        // a magnitude >= b
        rst = 0;
        enable = 1;
        fpu_op = 1;
        rmode = 2'b00;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h3FF0000000000000; // 1.0
        if (out !== expected) $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: a_magnitude_ge_b - expected %h got %h", expected, out);
        
        // b magnitude > a
        rst = 0;
        enable = 1;
        fpu_op = 1;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'hBFF0000000000000; // -1.0
        if (out !== expected) $fatal(1, "[REQ_ADDITION_SUBTRACTION] FAIL: b_magnitude_gt_a - expected %h got %h", expected, out);
    end
endtask

// Test 6: Rounding modes [REQ_ROUNDING_MODES]
task automatic test_rounding_modes();
    begin
        logic [63:0] expected;
        $display("Testing rounding modes [REQ_ROUNDING_MODES]");
        
        // Round to nearest even
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4000000000000000; // 2.0
        if (out !== expected) $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_nearest_mode - expected %h got %h", expected, out);
        
        // Round toward zero
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b01;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4000000000000000; // 2.0
        if (out !== expected) $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_toward_zero_mode - expected %h got %h", expected, out);
        
        // Round toward positive infinity
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b10;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4000000000000000; // 2.0
        if (out !== expected) $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_posinf_mode - expected %h got %h", expected, out);
        
        // Round toward negative infinity
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b11;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4000000000000000; // 2.0
        if (out !== expected) $fatal(1, "[REQ_ROUNDING_MODES] FAIL: round_neginf_mode - expected %h got %h", expected, out);
        
        // Rounding enabled (non-zero result)
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4000000000000000; // 2.0
        if (out !== expected) $fatal(1, "[REQ_ROUNDING_MODES] FAIL: rounding_enabled - expected %h got %h", expected, out);
        
        // Rounding disabled (zero result)
        rst = 0;
        enable = 1;
        fpu_op = 1;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h0; // 0.0
        if (out !== expected) $fatal(1, "[REQ_ROUNDING_MODES] FAIL: rounding_disabled - expected %h got %h", expected, out);
    end
endtask

// Test 7: Normalization and exponent adjustment [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]
task automatic test_normalization();
    begin
        logic [63:0] expected;
        $display("Testing normalization [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        
        // Sum round overflow
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h7FEFFFFFFFFFFFFF; // max normal
        opb = 64'h7FEFFFFFFFFFFFFF; // max normal
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h7FF0000000000000; // inf
        if (out !== expected) $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: sum_round_overflow - expected %h got %h", expected, out);
        
        // No sum round overflow
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4000000000000000; // 2.0
        if (out !== expected) $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: no_sum_round_overflow - expected %h got %h", expected, out);
        
        // Addition result
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4000000000000000; // 2.0
        if (out !== expected) $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: addition_result - expected %h got %h", expected, out);
        
        // Subtraction result
        rst = 0;
        enable = 1;
        fpu_op = 1;
        rmode = 2'b00;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h3FF0000000000000; // 1.0
        if (out !== expected) $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: subtraction_result - expected %h got %h", expected, out);
    end
endtask

// Test 8: Output generation [REQ_OUTPUT_GENERATION]
task automatic test_output_generation();
    begin
        logic [63:0] expected;
        $display("Testing output generation [REQ_OUTPUT_GENERATION]");
        
        // Normal output
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h4000000000000000; // 2.0
        if (out !== expected) $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: normal_output - expected %h got %h", expected, out);
        
        // Infinity output
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h7FF0000000000000; // +inf
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        expected = 64'h7FF0000000000000; // +inf
        if (out !== expected) $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: infinity_output - expected %h got %h", expected, out);
        
        // Output not ready initially
        rst = 0;
        enable = 0;
        @(posedge clk);
        #1;
        if (ready !== 0) $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: output_not_ready - ready should be 0");
    end
endtask

// Test 9: Pipeline control [REQ_PIPELINE_CONTROL]
task automatic test_pipeline_control();
    begin
        $display("Testing pipeline control [REQ_PIPELINE_CONTROL]");
        
        // Pipeline disabled
        rst = 0;
        enable = 0;
        @(posedge clk);
        #1;
        if (ready !== 0) $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: pipeline_disabled - ready should be 0");
        
        // Pipeline advance and complete
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        #1;
        // Check ready is not immediately asserted
        if (ready !== 0) $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: ready_deasserted - ready should be 0 initially");
        
        // Wait for pipeline to complete
        for (int i = 0; i < 20; i++) begin
            @(posedge clk);
            if (ready) break;
        end
        #1;
        if (ready !== 1) $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: ready_asserted - ready should be 1 after completion");
        
        // Check output is valid
        if (out !== 64'h4000000000000000) $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: pipeline_complete - incorrect output %h", out);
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
    
    // Apply reset
    @(posedge clk);
    #1;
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
    #100000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
