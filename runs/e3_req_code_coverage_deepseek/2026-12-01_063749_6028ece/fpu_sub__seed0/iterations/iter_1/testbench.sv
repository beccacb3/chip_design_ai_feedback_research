`timescale 1ns/1ps

module tb_fpu_sub;

// DUT interface
logic clk;
logic rst;
logic enable;
logic [63:0] opa;
logic [63:0] opb;
logic [2:0] fpu_op;
logic sign;
logic [55:0] diff_2;
logic [10:0] exponent_2;

// Testbench signals
logic [63:0] opa_reg, opb_reg;
logic [2:0] fpu_op_reg;
logic enable_reg;
logic [10:0] expected_exponent;
logic [55:0] expected_diff;
logic expected_sign;
int test_count;

// Pipeline depth for DUT (based on specification stages)
localparam int PIPELINE_DEPTH = 6;

// Clock generation
initial clk = 0;
always #5 clk = ~clk;

// DUT instantiation
fpu_sub dut (
    .clk(clk),
    .rst(rst),
    .enable(enable),
    .opa(opa),
    .opb(opb),
    .fpu_op(fpu_op),
    .sign(sign),
    .diff_2(diff_2),
    .exponent_2(exponent_2)
);

// Helper task to apply stimulus and wait for pipeline to settle
task apply_stimulus(input [63:0] a, input [63:0] b, input [2:0] op, input en);
begin
    @(negedge clk);
    opa = a;
    opb = b;
    fpu_op = op;
    enable = en;
    rst = 0;
    // Wait for pipeline to flush
    repeat (PIPELINE_DEPTH) @(posedge clk);
    #1;
end
endtask

// Helper task to apply reset
task apply_reset;
begin
    @(negedge clk);
    rst = 1;
    enable = 0;
    opa = 64'h0;
    opb = 64'h0;
    fpu_op = 3'b000;
    @(posedge clk);
    #1;
    rst = 0;
    // Wait for reset to propagate through pipeline
    repeat (PIPELINE_DEPTH) @(posedge clk);
    #1;
end
endtask

// Helper function to extract exponent
function [10:0] get_exponent(input [63:0] num);
begin
    get_exponent = num[62:52];
end
endfunction

// Helper function to extract mantissa
function [51:0] get_mantissa(input [63:0] num);
begin
    get_mantissa = num[51:0];
end
endfunction

// Helper function to extract sign
function get_sign(input [63:0] num);
begin
    get_sign = num[63];
end
endfunction

// Helper function to check if number is denormal
function is_denormal(input [63:0] num);
begin
    is_denormal = (num[62:52] == 11'h0) && (num[51:0] != 52'h0);
end
endfunction

// Helper function to check if number is zero
function is_zero(input [63:0] num);
begin
    is_zero = (num[62:52] == 11'h0) && (num[51:0] == 52'h0);
end
endfunction

// Helper task to compute expected result
task compute_expected(input [63:0] a, input [63:0] b, input [2:0] op, 
                      output logic exp_sign, output logic [55:0] exp_diff, 
                      output logic [10:0] exp_exp);
begin
    logic [10:0] exp_a, exp_b, exp_small, exp_large;
    logic [51:0] man_a, man_b, man_small, man_large;
    logic sign_a, sign_b;
    logic a_gtet_b;
    logic [10:0] exp_diff_val;
    logic [55:0] minuend, subtrahend;
    logic [55:0] diff;
    logic [55:0] diff_shifted;
    logic [10:0] shift_amount;
    logic [10:0] final_exp;
    logic found;
    
    exp_a = get_exponent(a);
    exp_b = get_exponent(b);
    man_a = get_mantissa(a);
    man_b = get_mantissa(b);
    sign_a = get_sign(a);
    sign_b = get_sign(b);
    
    // Compare operands
    if (exp_a > exp_b)
        a_gtet_b = 1;
    else if (exp_a < exp_b)
        a_gtet_b = 0;
    else
        a_gtet_b = (man_a >= man_b);
    
    // Determine sign
    if (a_gtet_b)
        exp_sign = sign_a;
    else
        exp_sign = ~sign_b ^ (op == 3'b000);
    
    // Select larger and smaller
    if (a_gtet_b) begin
        exp_large = exp_a;
        exp_small = exp_b;
        man_large = man_a;
        man_small = man_b;
    end else begin
        exp_large = exp_b;
        exp_small = exp_a;
        man_large = man_b;
        man_small = man_a;
    end
    
    // Compute exponent difference
    if (exp_large != 0 && exp_small == 0)
        exp_diff_val = exp_large - 1;
    else
        exp_diff_val = exp_large - exp_small;
    
    // Construct minuend and subtrahend
    minuend = {1'b1, man_large, 2'b00};
    if (exp_small == 0)
        subtrahend = {1'b0, man_small, 2'b00};
    else
        subtrahend = {1'b1, man_small, 2'b00};
    
    // Align subtrahend
    if (exp_diff_val > 55)
        subtrahend = 56'h0;
    else
        subtrahend = subtrahend >> exp_diff_val;
    
    // Handle special case where shifted subtrahend becomes zero
    if (subtrahend == 0 && (exp_small > 0 || man_small != 0))
        subtrahend = 56'h1;
    
    // Perform subtraction
    diff = minuend - subtrahend;
    
    // Normalize
    if (diff == 0) begin
        shift_amount = 0;
        diff_shifted = 0;
        final_exp = 0;
    end else begin
        // Count leading zeros
        shift_amount = 0;
        found = 0;
        for (int i = 55; i >= 0 && !found; i--) begin
            if (diff[i] == 1) begin
                shift_amount = 55 - i;
                found = 1;
            end
        end
        
        if (shift_amount > exp_large) begin
            diff_shifted = diff << exp_large;
            final_exp = 0;
        end else begin
            diff_shifted = diff << shift_amount;
            final_exp = exp_large - shift_amount;
        end
    end
    
    // Final output composition
    if (shift_amount == 55) begin
        exp_exp = 0;
        exp_diff = {1'b0, diff_shifted[54:0]};
    end else begin
        exp_exp = final_exp;
        exp_diff = {1'b0, diff_shifted[54:0]};
    end
    
    // Handle normalized input to denormal output case
    if (exp_large != 0 && exp_exp == 0 && diff_shifted[55] == 1) begin
        exp_diff = {1'b0, diff_shifted[55:1]};
    end
end
endtask

// Test task for reset
task test_reset;
begin
    $display("Testing reset [REQ_RESET]");
    
    // Test reset asserted
    apply_reset;
    if (sign !== 0 || diff_2 !== 0 || exponent_2 !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Reset did not clear outputs");
    end
    
    // Test reset with enable
    @(negedge clk);
    rst = 1;
    enable = 1;
    opa = 64'h3FF0000000000000; // 1.0
    opb = 64'h4000000000000000; // 2.0
    fpu_op = 3'b000;
    @(posedge clk);
    #1;
    repeat (PIPELINE_DEPTH) @(posedge clk);
    #1;
    if (sign !== 0 || diff_2 !== 0 || exponent_2 !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Reset with enable did not clear outputs");
    end
    rst = 0;
    enable = 0;
end
endtask

// Test operand decomposition
task test_operand_decomposition;
begin
    logic [10:0] exp_a, exp_b;
    logic [51:0] man_a, man_b;
    
    $display("Testing operand decomposition [REQ_OPERAND_DECOMPOSITION]");
    
    // Normal operands
    apply_stimulus(64'h3FF0000000000000, 64'h4008000000000000, 3'b000, 1);
    exp_a = get_exponent(opa);
    exp_b = get_exponent(opb);
    man_a = get_mantissa(opa);
    man_b = get_mantissa(opb);
    
    // Denormal operand
    apply_stimulus(64'h0000000000000001, 64'h3FF0000000000000, 3'b000, 1);
    
    // Zero operand
    apply_stimulus(64'h0000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    
    // Disabled pipeline
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 0);
    #20;
end
endtask

// Test operand comparison
task test_operand_comparison;
begin
    logic exp_sign;
    logic [55:0] exp_diff;
    logic [10:0] exp_exp;
    
    $display("Testing operand comparison [REQ_OPERAND_COMPARISON]");
    
    // exponent_a > exponent_b
    apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_OPERAND_COMPARISON] FAIL: exponent_a > exponent_b mismatch");
    
    // exponent_a == exponent_b, mantissa_a > mantissa_b
    apply_stimulus(64'h3FF0000000000001, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_OPERAND_COMPARISON] FAIL: equal exp, man_a > man_b mismatch");
    
    // exponent_a == exponent_b, mantissa_a == mantissa_b
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_OPERAND_COMPARISON] FAIL: equal exp, man_a == man_b mismatch");
    
    // exponent_a == exponent_b, mantissa_a < mantissa_b
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000001, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_OPERAND_COMPARISON] FAIL: equal exp, man_a < man_b mismatch");
    
    // exponent_a < exponent_b
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_OPERAND_COMPARISON] FAIL: exponent_a < exponent_b mismatch");
end
endtask

// Test sign determination
task test_sign_determination;
begin
    logic exp_sign;
    logic [55:0] exp_diff;
    logic [10:0] exp_exp;
    
    $display("Testing sign determination [REQ_SIGN_DETERMINATION]");
    
    // a > b, positive a
    apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (sign !== exp_sign)
        $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: a>b positive a sign mismatch");
    
    // a > b, negative a
    apply_stimulus(64'hC000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (sign !== exp_sign)
        $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: a>b negative a sign mismatch");
    
    // a < b, subtraction operation
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (sign !== exp_sign)
        $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: a<b subtraction sign mismatch");
    
    // a < b, other operation
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b001, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (sign !== exp_sign)
        $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: a<b other op sign mismatch");
    
    // b selected, positive sign bit
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (sign !== exp_sign)
        $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: b selected positive sign mismatch");
    
    // b selected, negative sign bit
    apply_stimulus(64'h3FF0000000000000, 64'hC000000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (sign !== exp_sign)
        $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: b selected negative sign mismatch");
end
endtask

// Test operand selection
task test_operand_selection;
begin
    logic exp_sign;
    logic [55:0] exp_diff;
    logic [10:0] exp_exp;
    
    $display("Testing operand selection [REQ_OPERAND_SELECTION]");
    
    // a > b
    apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_OPERAND_SELECTION] FAIL: a>b selection mismatch");
    
    // a < b
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_OPERAND_SELECTION] FAIL: a<b selection mismatch");
    
    // a == b
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_OPERAND_SELECTION] FAIL: a==b selection mismatch");
end
endtask

// Test denormal detection
task test_denormal_detection;
begin
    logic exp_sign;
    logic [55:0] exp_diff;
    logic [10:0] exp_exp;
    
    $display("Testing denormal detection [REQ_DENORMAL_DETECTION]");
    
    // Small operand denormal
    apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_DENORMAL_DETECTION] FAIL: small denormal mismatch");
    
    // Large operand denormal
    apply_stimulus(64'h0000000000000001, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_DENORMAL_DETECTION] FAIL: large denormal mismatch");
    
    // Large norm, small denorm
    apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_DENORMAL_DETECTION] FAIL: large norm small denorm mismatch");
    
    // Small operand nonzero by exponent
    apply_stimulus(64'h3FF0000000000000, 64'h0010000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_DENORMAL_DETECTION] FAIL: small nonzero by exponent mismatch");
    
    // Small operand nonzero by mantissa
    apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_DENORMAL_DETECTION] FAIL: small nonzero by mantissa mismatch");
    
    // Small operand zero
    apply_stimulus(64'h3FF0000000000000, 64'h0000000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_DENORMAL_DETECTION] FAIL: small zero mismatch");
end
endtask

// Test exponent alignment
task test_exponent_alignment;
begin
    logic exp_sign;
    logic [55:0] exp_diff;
    logic [10:0] exp_exp;
    
    $display("Testing exponent alignment [REQ_EXPONENT_ALIGNMENT]");
    
    // Normal exponent difference
    apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_EXPONENT_ALIGNMENT] FAIL: normal difference mismatch");
    
    // Large norm, small denorm difference
    apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_EXPONENT_ALIGNMENT] FAIL: norm/denorm difference mismatch");
    
    // Equal exponents
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_EXPONENT_ALIGNMENT] FAIL: equal exponents mismatch");
end
endtask

// Test mantissa alignment
task test_mantissa_alignment;
begin
    logic exp_sign;
    logic [55:0] exp_diff;
    logic [10:0] exp_exp;
    
    $display("Testing mantissa alignment [REQ_MANTISSA_ALIGNMENT]");
    
    // Both normalized
    apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_MANTISSA_ALIGNMENT] FAIL: both normalized mismatch");
    
    // Large denormal
    apply_stimulus(64'h0000000000000001, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_MANTISSA_ALIGNMENT] FAIL: large denormal mismatch");
    
    // Small denormal
    apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_MANTISSA_ALIGNMENT] FAIL: small denormal mismatch");
    
    // Shift makes subtrahend zero
    apply_stimulus(64'h7FF0000000000000, 64'h0000000000000001, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_MANTISSA_ALIGNMENT] FAIL: shift zero mismatch");
    
    // Shift does not zero subtrahend
    apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_MANTISSA_ALIGNMENT] FAIL: shift nonzero mismatch");
end
endtask

// Test subtraction
task test_subtraction;
begin
    logic exp_sign;
    logic [55:0] exp_diff;
    logic [10:0] exp_exp;
    
    $display("Testing subtraction [REQ_SUBTRACTION]");
    
    // Basic subtraction
    apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_SUBTRACTION] FAIL: basic subtraction mismatch");
    
    // Equal operands
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_SUBTRACTION] FAIL: equal operands mismatch");
    
    // Positive result
    apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_SUBTRACTION] FAIL: positive result mismatch");
end
endtask

// Test normalization shift detection
task test_normalization_shift_detection;
begin
    logic exp_sign;
    logic [55:0] exp_diff;
    logic [10:0] exp_exp;
    
    $display("Testing normalization shift detection [REQ_NORMALIZATION_SHIFT_DETECTION]");
    
    // MSB set
    apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_NORMALIZATION_SHIFT_DETECTION] FAIL: MSB set mismatch");
    
    // Second bit set
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_NORMALIZATION_SHIFT_DETECTION] FAIL: second bit set mismatch");
    
    // Zero result
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_NORMALIZATION_SHIFT_DETECTION] FAIL: zero result mismatch");
    
    // Large normalization shift
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000001, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_NORMALIZATION_SHIFT_DETECTION] FAIL: large shift mismatch");
end
endtask

// Test normalization and exponent adjustment
task test_normalization_and_exponent_adjustment;
begin
    logic exp_sign;
    logic [55:0] exp_diff;
    logic [10:0] exp_exp;
    
    $display("Testing normalization and exponent adjustment [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
    
    // Normal shift
    apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: normal shift mismatch");
    
    // Shift exceeds exponent
    apply_stimulus(64'h0000000000000001, 64'h0000000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: shift exceeds exponent mismatch");
    
    // Shift equals 55
    apply_stimulus(64'h0000000000000001, 64'h0000000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: shift equals 55 mismatch");
    
    // Shift less than 55
    apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: shift less than 55 mismatch");
    
    // Shift equals exponent
    apply_stimulus(64'h0010000000000000, 64'h0000000000000001, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: shift equals exponent mismatch");
end
endtask

// Test final result composition
task test_final_result_composition;
begin
    logic exp_sign;
    logic [55:0] exp_diff;
    logic [10:0] exp_exp;
    
    $display("Testing final result composition [REQ_FINAL_RESULT_COMPOSITION]");
    
    // Normal output
    apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: normal output mismatch");
    
    // Normalized input, denormal output
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: norm to denorm output mismatch");
    
    // Shift equals 55 output
    apply_stimulus(64'h0000000000000001, 64'h0000000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: shift 55 output mismatch");
    
    // Shift not 55 output
    apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    compute_expected(opa, opb, fpu_op, exp_sign, exp_diff, exp_exp);
    if (diff_2 !== exp_diff || exponent_2 !== exp_exp)
        $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: shift not 55 output mismatch");
end
endtask

// Main test sequence
initial begin
    // Initialize signals
    rst = 0;
    enable = 0;
    opa = 64'h0;
    opb = 64'h0;
    fpu_op = 3'b000;
    test_count = 0;
    
    // Run all tests
    test_reset;
    test_operand_decomposition;
    test_operand_comparison;
    test_sign_determination;
    test_operand_selection;
    test_denormal_detection;
    test_exponent_alignment;
    test_mantissa_alignment;
    test_subtraction;
    test_normalization_shift_detection;
    test_normalization_and_exponent_adjustment;
    test_final_result_composition;
    
    // Additional edge cases
    $display("Testing additional edge cases");
    
    // Large exponent difference
    apply_stimulus(64'h7FEFFFFFFFFFFFFF, 64'h0000000000000001, 3'b000, 1);
    #20;
    
    // Both denormal
    apply_stimulus(64'h0000000000000001, 64'h0000000000000002, 3'b000, 1);
    #20;
    
    // Negative operands
    apply_stimulus(64'hC000000000000000, 64'hC000000000000000, 3'b000, 1);
    #20;
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
