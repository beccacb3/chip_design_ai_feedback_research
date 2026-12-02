`timescale 1ns/1ps

module tb_fpu_sub;

// DUT interface
reg clk;
reg rst;
reg enable;
reg [63:0] opa;
reg [63:0] opb;
reg [2:0] fpu_op;
wire sign;
wire [55:0] diff_2;
wire [10:0] exponent_2;

// Testbench variables
integer test_count;
integer error_count;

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

// Task to apply reset
task apply_reset;
begin
    rst = 1;
    enable = 0;
    opa = 64'h0;
    opb = 64'h0;
    fpu_op = 3'b000;
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
end
endtask

// Task to drive inputs and wait for result
task drive_and_check;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input exp_sign;
    input [55:0] exp_diff;
    input [10:0] exp_exp;
    input [255:0] test_name;
begin
    @(negedge clk);
    opa = a;
    opb = b;
    fpu_op = op;
    enable = 1;
    @(posedge clk);
    #1;
    // Wait for pipeline to settle (2 cycles for this design)
    @(posedge clk);
    #1;
    @(posedge clk);
    #1;
    
    // Check results
    if (sign !== exp_sign) begin
        $display("FAIL: %0s - sign mismatch. Expected %0b, got %0b", test_name, exp_sign, sign);
        $fatal(1, "FAIL: sign mismatch");
    end
    if (diff_2 !== exp_diff) begin
        $display("FAIL: %0s - diff_2 mismatch. Expected %h, got %h", test_name, exp_diff, diff_2);
        $fatal(1, "FAIL: diff_2 mismatch");
    end
    if (exponent_2 !== exp_exp) begin
        $display("FAIL: %0s - exponent_2 mismatch. Expected %0d, got %0d", test_name, exp_exp, exponent_2);
        $fatal(1, "FAIL: exponent_2 mismatch");
    end
    
    enable = 0;
    test_count = test_count + 1;
end
endtask

// Helper function to create IEEE 754 double
function [63:0] make_double;
    input sign_bit;
    input [10:0] exp;
    input [51:0] mantissa;
begin
    make_double = {sign_bit, exp, mantissa};
end
endfunction

// Task to compute expected result for subtraction
// This task models the DUT's internal behavior based on the specification
task compute_expected;
    input [63:0] a;
    input [63:0] b;
    output exp_sign;
    output [55:0] exp_diff;
    output [10:0] exp_exp;
begin
    reg [10:0] exp_a, exp_b;
    reg [51:0] man_a, man_b;
    reg sign_a, sign_b;
    reg [55:0] man_a_ext, man_b_ext;
    reg [55:0] diff_raw;
    reg [10:0] exp_large;
    reg [55:0] man_large, man_small;
    reg [10:0] exp_small;
    reg [55:0] man_small_shift;
    reg [10:0] shift_amount;
    reg [55:0] diff_abs;
    reg [10:0] exp_result;
    reg sign_result;
    reg [55:0] diff_norm;
    reg [10:0] norm_shift;
    reg [55:0] diff_final;
    reg [10:0] exp_final;
    reg [55:0] minuend, subtrahend;
    reg [55:0] subtra_shift;
    reg [10:0] exponent_diff;
    reg small_is_denorm, large_is_denorm;
    reg small_is_nonzero;
    reg large_norm_small_denorm;
    integer i;
    
    // Decompose operands
    sign_a = a[63];
    sign_b = b[63];
    exp_a = a[62:52];
    exp_b = b[62:52];
    man_a = a[51:0];
    man_b = b[51:0];
    
    // Handle special cases
    if (exp_a == 11'h7FF || exp_b == 11'h7FF) begin
        // Infinity or NaN - skip these tests
        exp_sign = 0;
        exp_diff = 56'h0;
        exp_exp = 11'h0;
        return;
    end
    
    // For subtraction, negate b's sign
    sign_b = ~sign_b;
    
    // Handle zero cases
    if ((exp_a == 0 && man_a == 0) && (exp_b == 0 && man_b == 0)) begin
        // 0 - 0 = 0 (positive in IEEE)
        exp_sign = 0;
        exp_diff = 56'h0;
        exp_exp = 11'h0;
        return;
    end
    
    if (exp_a == 0 && man_a == 0) begin
        // 0 - b = -b
        exp_sign = sign_b;
        exp_diff = {1'b0, man_b, 3'b000};
        exp_exp = exp_b;
        return;
    end
    
    if (exp_b == 0 && man_b == 0) begin
        // a - 0 = a
        exp_sign = sign_a;
        exp_diff = {1'b0, man_a, 3'b000};
        exp_exp = exp_a;
        return;
    end
    
    // Normalize denormals
    if (exp_a == 0) begin
        // Denormal a
        man_a_ext = {1'b0, man_a, 3'b000};
        exp_a = 11'h3FF; // Bias for denormal
        small_is_denorm = 1;
    end else begin
        man_a_ext = {1'b1, man_a, 3'b000};
        small_is_denorm = 0;
    end
    
    if (exp_b == 0) begin
        man_b_ext = {1'b0, man_b, 3'b000};
        exp_b = 11'h3FF;
        large_is_denorm = 1;
    end else begin
        man_b_ext = {1'b1, man_b, 3'b000};
        large_is_denorm = 0;
    end
    
    // Determine which operand is larger
    if (exp_a > exp_b || (exp_a == exp_b && man_a_ext >= man_b_ext)) begin
        // a is larger or equal
        exp_large = exp_a;
        exp_small = exp_b;
        man_large = man_a_ext;
        man_small = man_b_ext;
        sign_result = sign_a;
        // Determine if small is denormal
        small_is_denorm = (exp_b == 11'h3FF && man_b_ext[55] == 0);
        large_is_denorm = (exp_a == 11'h3FF && man_a_ext[55] == 0);
    end else begin
        // b is larger
        exp_large = exp_b;
        exp_small = exp_a;
        man_large = man_b_ext;
        man_small = man_a_ext;
        sign_result = sign_b;
        small_is_denorm = (exp_a == 11'h3FF && man_a_ext[55] == 0);
        large_is_denorm = (exp_b == 11'h3FF && man_b_ext[55] == 0);
    end
    
    // Check if small is nonzero
    small_is_nonzero = (man_small != 0);
    
    // Calculate exponent difference
    exponent_diff = exp_large - exp_small;
    
    // Handle special case: large normalized, small denormal
    large_norm_small_denorm = (!large_is_denorm && small_is_denorm && small_is_nonzero);
    
    // Adjust exponent difference for special cases
    if (large_norm_small_denorm) begin
        exponent_diff = exponent_diff - 1;
    end
    
    // Limit shift amount
    if (exponent_diff > 56) begin
        exponent_diff = 56;
    end
    
    // Align mantissas
    if (large_norm_small_denorm) begin
        // Special case: shift small by one less
        subtra_shift = man_small >> (exponent_diff);
    end else begin
        subtra_shift = man_small >> exponent_diff;
    end
    
    // Set up minuend and subtrahend
    if (exp_a > exp_b || (exp_a == exp_b && man_a_ext >= man_b_ext)) begin
        minuend = man_large;
        subtrahend = subtra_shift;
    end else begin
        minuend = man_large;
        subtrahend = subtra_shift;
    end
    
    // Perform subtraction
    if (sign_a == sign_b) begin
        // Same signs: subtract magnitudes
        if (minuend >= subtrahend) begin
            diff_raw = minuend - subtrahend;
            sign_result = sign_a;
        end else begin
            diff_raw = subtrahend - minuend;
            sign_result = ~sign_a;
        end
    end else begin
        // Different signs: add magnitudes
        diff_raw = minuend + subtrahend;
        sign_result = sign_a;
    end
    
    // Normalize result
    if (diff_raw == 0) begin
        exp_result = 0;
        diff_norm = 0;
        sign_result = 0;
    end else begin
        // Find normalization shift
        norm_shift = 0;
        for (i = 55; i >= 0; i = i - 1) begin
            if (diff_raw[i]) begin
                norm_shift = 55 - i;
                break;
            end
        end
        diff_norm = diff_raw << norm_shift;
        exp_result = exp_large - norm_shift;
    end
    
    // Prepare outputs
    exp_sign = sign_result;
    exp_diff = diff_norm;
    exp_exp = exp_result;
end
endtask

// Main test sequence
initial begin
    reg exp_sign;
    reg [55:0] exp_diff;
    reg [10:0] exp_exp;
    
    // Initialize
    test_count = 0;
    error_count = 0;
    
    // Apply reset
    apply_reset;
    
    // Test 1: Basic subtraction (1.0 - 0.5)
    // 1.0 = 0x3FF0000000000000, 0.5 = 0x3FE0000000000000
    compute_expected(64'h3FF0000000000000, 64'h3FE0000000000000, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, exp_sign, exp_diff, exp_exp, "Basic subtraction 1.0-0.5");
    
    // Test 2: Subtraction with negative result (0.5 - 1.0)
    compute_expected(64'h3FE0000000000000, 64'h3FF0000000000000, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h3FE0000000000000, 64'h3FF0000000000000, 3'b000, exp_sign, exp_diff, exp_exp, "Negative result 0.5-1.0");
    
    // Test 3: Equal numbers (1.0 - 1.0 = 0)
    compute_expected(64'h3FF0000000000000, 64'h3FF0000000000000, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, exp_sign, exp_diff, exp_exp, "Equal numbers 1.0-1.0");
    
    // Test 4: Subtraction with different signs (1.0 - (-1.0) = 2.0)
    compute_expected(64'h3FF0000000000000, 64'hBFF0000000000000, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h3FF0000000000000, 64'hBFF0000000000000, 3'b000, exp_sign, exp_diff, exp_exp, "Different signs 1.0-(-1.0)");
    
    // Test 5: Large exponent difference (1.0 - 1e-10)
    compute_expected(64'h3FF0000000000000, 64'h3DBD7CAC5F4A9C1A, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h3FF0000000000000, 64'h3DBD7CAC5F4A9C1A, 3'b000, exp_sign, exp_diff, exp_exp, "Large exponent diff");
    
    // Test 6: Denormal number subtraction
    // Smallest denormal: 0x0000000000000001
    compute_expected(64'h3FF0000000000000, 64'h0000000000000001, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, exp_sign, exp_diff, exp_exp, "Denormal subtraction");
    
    // Test 7: Both denormal
    compute_expected(64'h0000000000000002, 64'h0000000000000001, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h0000000000000002, 64'h0000000000000001, 3'b000, exp_sign, exp_diff, exp_exp, "Both denormal");
    
    // Test 8: Zero minus number
    compute_expected(64'h0000000000000000, 64'h3FF0000000000000, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h0000000000000000, 64'h3FF0000000000000, 3'b000, exp_sign, exp_diff, exp_exp, "Zero minus number");
    
    // Test 9: Number minus zero
    compute_expected(64'h3FF0000000000000, 64'h0000000000000000, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h3FF0000000000000, 64'h0000000000000000, 3'b000, exp_sign, exp_diff, exp_exp, "Number minus zero");
    
    // Test 10: Negative numbers ( -1.0 - (-0.5) = -0.5)
    compute_expected(64'hBFF0000000000000, 64'hBFE0000000000000, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'hBFF0000000000000, 64'hBFE0000000000000, 3'b000, exp_sign, exp_diff, exp_exp, "Negative numbers");
    
    // Test 11: Max exponent difference
    compute_expected(64'h7FEFFFFFFFFFFFFF, 64'h000FFFFFFFFFFFFF, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h7FEFFFFFFFFFFFFF, 64'h000FFFFFFFFFFFFF, 3'b000, exp_sign, exp_diff, exp_exp, "Max exponent diff");
    
    // Test 12: Different fpu_op values
    compute_expected(64'h3FF0000000000000, 64'h3FE0000000000000, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b001, exp_sign, exp_diff, exp_exp, "fpu_op=001");
    drive_and_check(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b010, exp_sign, exp_diff, exp_exp, "fpu_op=010");
    drive_and_check(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b011, exp_sign, exp_diff, exp_exp, "fpu_op=011");
    drive_and_check(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b100, exp_sign, exp_diff, exp_exp, "fpu_op=100");
    drive_and_check(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b101, exp_sign, exp_diff, exp_exp, "fpu_op=101");
    drive_and_check(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b110, exp_sign, exp_diff, exp_exp, "fpu_op=110");
    drive_and_check(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b111, exp_sign, exp_diff, exp_exp, "fpu_op=111");
    
    // Test 13: Reset behavior
    rst = 1;
    @(posedge clk);
    #1;
    if (sign !== 0 || diff_2 !== 0 || exponent_2 !== 0) begin
        $display("FAIL: Reset behavior");
        $fatal(1, "FAIL: Reset behavior");
    end
    rst = 0;
    
    // Test 14: Disabled operation
    enable = 0;
    opa = 64'h3FF0000000000000;
    opb = 64'h3FE0000000000000;
    @(posedge clk);
    #1;
    @(posedge clk);
    #1;
    // Outputs should remain unchanged from reset
    if (sign !== 0 || diff_2 !== 0 || exponent_2 !== 0) begin
        $display("FAIL: Disabled operation");
        $fatal(1, "FAIL: Disabled operation");
    end
    
    // Test 15: Random values
    begin
        integer i;
        reg [63:0] rand_a, rand_b;
        for (i = 0; i < 20; i = i + 1) begin
            rand_a = $random;
            rand_b = $random;
            // Ensure not infinity/NaN
            if (rand_a[62:52] != 11'h7FF && rand_b[62:52] != 11'h7FF) begin
                compute_expected(rand_a, rand_b, exp_sign, exp_diff, exp_exp);
                drive_and_check(rand_a, rand_b, 3'b000, exp_sign, exp_diff, exp_exp, "Random test");
            end
        end
    end
    
    // Test 16: Edge cases with mantissa overflow
    // 1.0 + 1.0 (with sign inversion for subtraction)
    compute_expected(64'h3FF0000000000000, 64'hBFF0000000000000, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h3FF0000000000000, 64'hBFF0000000000000, 3'b000, exp_sign, exp_diff, exp_exp, "Mantissa overflow");
    
    // Test 17: Very small numbers
    compute_expected(64'h0000000000000001, 64'h0000000000000001, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h0000000000000001, 64'h0000000000000001, 3'b000, exp_sign, exp_diff, exp_exp, "Smallest denormals");
    
    // Test 18: Large numbers
    compute_expected(64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFE, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFE, 3'b000, exp_sign, exp_diff, exp_exp, "Large numbers");
    
    // Test 19: Negative zero handling
    compute_expected(64'h8000000000000000, 64'h0000000000000000, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h8000000000000000, 64'h0000000000000000, 3'b000, exp_sign, exp_diff, exp_exp, "Negative zero");
    
    // Test 20: Mixed signs with denormals
    compute_expected(64'h0000000000000001, 64'hBFF0000000000000, exp_sign, exp_diff, exp_exp);
    drive_and_check(64'h0000000000000001, 64'hBFF0000000000000, 3'b000, exp_sign, exp_diff, exp_exp, "Denormal and negative");
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
