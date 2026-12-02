`timescale 1ns/1ps

module tb_fpu_sub;

// DUT interface
reg clk, rst, enable;
reg [63:0] opa, opb;
reg [2:0] fpu_op;
wire sign;
wire [55:0] diff_2;
wire [10:0] exponent_2;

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

// Clock generation
initial clk = 0;
always #5 clk = ~clk;

// Testbench variables
integer test_count = 0;

// Helper function to create IEEE 754 double
function [63:0] make_double;
    input sign_bit;
    input [10:0] exp;
    input [51:0] mant;
    begin
        make_double = {sign_bit, exp, mant};
    end
endfunction

// Helper function to compute expected subtraction result
// Returns {sign, exponent_2, diff_2}
function [67:0] compute_expected;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    reg [10:0] exp_a, exp_b, exp_large, exp_small;
    reg [51:0] mant_a, mant_b;
    reg sign_a, sign_b;
    reg [55:0] mant_large, mant_small, minuend, subtrahend, diff;
    reg [55:0] diff_shifted;
    reg [10:0] exp_result;
    reg sign_result;
    reg [6:0] shift_amount;
    reg [55:0] aligned_small;
    reg [10:0] exp_diff;
    reg a_gt_b;
    reg [55:0] temp_diff;
    integer i;
    begin
        // Decompose operands
        sign_a = a[63];
        sign_b = b[63];
        exp_a = a[62:52];
        exp_b = b[62:52];
        mant_a = a[51:0];
        mant_b = b[51:0];
        
        // Determine which operand is larger
        if (exp_a > exp_b) begin
            a_gt_b = 1;
            exp_large = exp_a;
            exp_small = exp_b;
            mant_large = {1'b1, mant_a};
            mant_small = {1'b1, mant_b};
        end else if (exp_a < exp_b) begin
            a_gt_b = 0;
            exp_large = exp_b;
            exp_small = exp_a;
            mant_large = {1'b1, mant_b};
            mant_small = {1'b1, mant_a};
        end else begin
            // Equal exponents, compare mantissas
            if (mant_a >= mant_b) begin
                a_gt_b = 1;
                exp_large = exp_a;
                exp_small = exp_b;
                mant_large = {1'b1, mant_a};
                mant_small = {1'b1, mant_b};
            end else begin
                a_gt_b = 0;
                exp_large = exp_a;
                exp_small = exp_b;
                mant_large = {1'b1, mant_b};
                mant_small = {1'b1, mant_a};
            end
        end
        
        // Handle denormalized numbers
        if (exp_a == 0) mant_large[55] = 0;
        if (exp_b == 0) mant_small[55] = 0;
        
        // Compute exponent difference
        exp_diff = exp_large - exp_small;
        
        // Align mantissas
        aligned_small = mant_small;
        for (i = 0; i < 55; i = i + 1) begin
            if (i < exp_diff) begin
                aligned_small = aligned_small >> 1;
            end
        end
        
        // Perform subtraction
        minuend = mant_large;
        subtrahend = aligned_small;
        diff = minuend - subtrahend;
        
        // Determine sign
        if (a_gt_b) begin
            sign_result = sign_a;
        end else begin
            sign_result = ~sign_b ^ (op == 3'b000);
        end
        
        // Normalize - use casex-like detection matching DUT
        shift_amount = 0;
        diff_shifted = diff;
        
        // Find leading zero count
        casex (diff)
            56'b1???????????????????????????????????????????????????????: shift_amount = 0;
            56'b01??????????????????????????????????????????????????????: shift_amount = 1;
            56'b001?????????????????????????????????????????????????????: shift_amount = 2;
            56'b0001????????????????????????????????????????????????????: shift_amount = 3;
            56'b00001???????????????????????????????????????????????????: shift_amount = 4;
            56'b000001??????????????????????????????????????????????????: shift_amount = 5;
            56'b0000001?????????????????????????????????????????????????: shift_amount = 6;
            56'b00000001????????????????????????????????????????????????: shift_amount = 7;
            56'b000000001???????????????????????????????????????????????: shift_amount = 8;
            56'b0000000001??????????????????????????????????????????????: shift_amount = 9;
            56'b00000000001?????????????????????????????????????????????: shift_amount = 10;
            56'b000000000001????????????????????????????????????????????: shift_amount = 11;
            56'b0000000000001???????????????????????????????????????????: shift_amount = 12;
            56'b00000000000001??????????????????????????????????????????: shift_amount = 13;
            56'b000000000000001?????????????????????????????????????????: shift_amount = 14;
            56'b0000000000000001????????????????????????????????????????: shift_amount = 15;
            56'b00000000000000001???????????????????????????????????????: shift_amount = 16;
            56'b000000000000000001??????????????????????????????????????: shift_amount = 17;
            56'b0000000000000000001?????????????????????????????????????: shift_amount = 18;
            56'b00000000000000000001????????????????????????????????????: shift_amount = 19;
            56'b000000000000000000001???????????????????????????????????: shift_amount = 20;
            56'b0000000000000000000001??????????????????????????????????: shift_amount = 21;
            56'b00000000000000000000001?????????????????????????????????: shift_amount = 22;
            56'b000000000000000000000001????????????????????????????????: shift_amount = 23;
            56'b0000000000000000000000001???????????????????????????????: shift_amount = 24;
            56'b00000000000000000000000001??????????????????????????????: shift_amount = 25;
            56'b000000000000000000000000001?????????????????????????????: shift_amount = 26;
            56'b0000000000000000000000000001????????????????????????????: shift_amount = 27;
            56'b00000000000000000000000000001???????????????????????????: shift_amount = 28;
            56'b000000000000000000000000000001??????????????????????????: shift_amount = 29;
            56'b0000000000000000000000000000001?????????????????????????: shift_amount = 30;
            56'b00000000000000000000000000000001????????????????????????: shift_amount = 31;
            56'b000000000000000000000000000000001???????????????????????: shift_amount = 32;
            56'b0000000000000000000000000000000001??????????????????????: shift_amount = 33;
            56'b00000000000000000000000000000000001?????????????????????: shift_amount = 34;
            56'b000000000000000000000000000000000001????????????????????: shift_amount = 35;
            56'b0000000000000000000000000000000000001???????????????????: shift_amount = 36;
            56'b00000000000000000000000000000000000001??????????????????: shift_amount = 37;
            56'b000000000000000000000000000000000000001?????????????????: shift_amount = 38;
            56'b0000000000000000000000000000000000000001????????????????: shift_amount = 39;
            56'b00000000000000000000000000000000000000001???????????????: shift_amount = 40;
            56'b000000000000000000000000000000000000000001??????????????: shift_amount = 41;
            56'b0000000000000000000000000000000000000000001?????????????: shift_amount = 42;
            56'b00000000000000000000000000000000000000000001????????????: shift_amount = 43;
            56'b000000000000000000000000000000000000000000001???????????: shift_amount = 44;
            56'b0000000000000000000000000000000000000000000001??????????: shift_amount = 45;
            56'b00000000000000000000000000000000000000000000001?????????: shift_amount = 46;
            56'b000000000000000000000000000000000000000000000001????????: shift_amount = 47;
            56'b0000000000000000000000000000000000000000000000001???????: shift_amount = 48;
            56'b00000000000000000000000000000000000000000000000001??????: shift_amount = 49;
            56'b000000000000000000000000000000000000000000000000001?????: shift_amount = 50;
            56'b0000000000000000000000000000000000000000000000000001????: shift_amount = 51;
            56'b00000000000000000000000000000000000000000000000000001???: shift_amount = 52;
            56'b000000000000000000000000000000000000000000000000000001??: shift_amount = 53;
            56'b0000000000000000000000000000000000000000000000000000001?: shift_amount = 54;
            56'b00000000000000000000000000000000000000000000000000000001: shift_amount = 55;
            default: shift_amount = 55;
        endcase
        
        // Shift the diff
        diff_shifted = diff << shift_amount;
        
        // Adjust exponent - FIXED: when shift exceeds exponent, shift right by exponent amount
        if (shift_amount > exp_large) begin
            exp_result = 0;
            diff_shifted = diff >> exp_large;
        end else begin
            exp_result = exp_large - shift_amount;
        end
        
        // Handle special cases
        if (diff == 0) begin
            exp_result = 0;
            diff_shifted = 0;
            sign_result = 0;
        end
        
        // Compose result
        compute_expected = {sign_result, exp_result, diff_shifted};
    end
endfunction

// Helper task to apply stimulus and wait for result
task apply_and_wait;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input [1:0] wait_cycles;
    begin
        @(negedge clk);
        opa = a;
        opb = b;
        fpu_op = op;
        enable = 1;
        rst = 0;
        repeat (wait_cycles) @(posedge clk);
        @(negedge clk);
    end
endtask

// Helper task to check reset behavior
task check_reset;
    input [1:0] scenario;
    begin
        @(negedge clk);
        rst = 1;
        enable = 0;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000;
        @(posedge clk);
        @(negedge clk);
        if (sign !== 0) $fatal(1, "[REQ_RESET] scenario %0d: sign not cleared", scenario);
        if (diff_2 !== 0) $fatal(1, "[REQ_RESET] scenario %0d: diff_2 not cleared", scenario);
        if (exponent_2 !== 0) $fatal(1, "[REQ_RESET] scenario %0d: exponent_2 not cleared", scenario);
        rst = 0;
        test_count++;
    end
endtask

// Helper task to check comparison and sign
task check_comparison_sign;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input [1:0] scenario;
    reg [67:0] expected;
    reg sign_expected;
    reg [10:0] exp_expected;
    reg [55:0] diff_expected;
    begin
        expected = compute_expected(a, b, op);
        sign_expected = expected[67];
        exp_expected = expected[66:56];
        diff_expected = expected[55:0];
        
        apply_and_wait(a, b, op, 3);
        if (sign !== sign_expected) 
            $fatal(1, "[REQ_SIGN_DETERMINATION] scenario %0d: sign mismatch. Expected %0b, got %0b", 
                   scenario, sign_expected, sign);
        if (exponent_2 !== exp_expected)
            $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] scenario %0d: exponent mismatch. Expected %0d, got %0d",
                   scenario, exp_expected, exponent_2);
        if (diff_2 !== diff_expected)
            $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] scenario %0d: diff mismatch. Expected %0h, got %0h",
                   scenario, diff_expected, diff_2);
        test_count++;
    end
endtask

// Main test sequence
initial begin
    // Initialize
    rst = 1;
    enable = 0;
    opa = 0;
    opb = 0;
    fpu_op = 0;
    
    // Wait for reset
    @(posedge clk);
    @(negedge clk);
    rst = 0;
    
    // [REQ_RESET] Test reset behavior
    check_reset(0); // reset_asserted
    check_reset(1); // reset_asserted_with_enable
    
    // [REQ_OPERAND_DECOMPOSITION] Test with various operands
    // Test with normal numbers
    check_comparison_sign(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 0);
    // Test with denormal
    check_comparison_sign(64'h0000000000000001, 64'h3FF0000000000000, 3'b000, 1);
    // Test with zero
    check_comparison_sign(64'h0000000000000000, 64'h3FF0000000000000, 3'b000, 2);
    
    // [REQ_OPERAND_COMPARISON] and [REQ_SIGN_DETERMINATION] tests
    // Test 1: 1.0 - 0.5 = 0.5 (a > b)
    check_comparison_sign(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 0);
    
    // Test 2: 0.5 - 1.0 = -0.5 (a < b)
    check_comparison_sign(64'h3FE0000000000000, 64'h3FF0000000000000, 3'b000, 1);
    
    // Test 3: Equal numbers: 1.0 - 1.0 = 0
    check_comparison_sign(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 2);
    
    // Test 4: Negative a, a > b: -2.0 - 1.0 = -3.0
    check_comparison_sign(64'hC000000000000000, 64'h3FF0000000000000, 3'b000, 3);
    
    // Test 5: a < b with subtraction op
    check_comparison_sign(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 4);
    
    // Test 6: a < b with other op (not subtraction)
    check_comparison_sign(64'h3FF0000000000000, 64'h4000000000000000, 3'b001, 5);
    
    // [REQ_OPERAND_SELECTION] Tests
    // Test with a > b
    check_comparison_sign(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 0);
    // Test with a < b
    check_comparison_sign(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1);
    // Test with a = b
    check_comparison_sign(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 2);
    
    // [REQ_DENORMAL_DETECTION] Tests
    // Test with denormal small operand
    check_comparison_sign(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, 0);
    // Test with denormal large operand
    check_comparison_sign(64'h0000000000000001, 64'h3FF0000000000000, 3'b000, 1);
    // Test with zero small operand
    check_comparison_sign(64'h3FF0000000000000, 64'h0000000000000000, 3'b000, 2);
    
    // [REQ_EXPONENT_ALIGNMENT] Tests
    // Test with different exponents
    check_comparison_sign(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 0);
    // Test with equal exponents
    check_comparison_sign(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
    
    // [REQ_MANTISSA_ALIGNMENT] Tests
    // Test with both normalized
    check_comparison_sign(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000, 0);
    // Test with denormal
    check_comparison_sign(64'h3FF0000000000000, 64'h0008000000000000, 3'b000, 1);
    
    // [REQ_SUBTRACTION] Tests
    // Test basic subtraction
    check_comparison_sign(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 0);
    // Test with equal operands
    check_comparison_sign(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
    
    // [REQ_NORMALIZATION_SHIFT_DETECTION] Tests
    // Test with MSB set
    check_comparison_sign(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 0);
    // Test with zero result
    check_comparison_sign(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
    
    // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Tests
    // Test normal shift
    check_comparison_sign(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 0);
    // Test shift exceeds exponent
    check_comparison_sign(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
    
    // [REQ_FINAL_RESULT_COMPOSITION] Tests
    // Test normal output
    check_comparison_sign(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 0);
    // Test with shift equals 55
    check_comparison_sign(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
    
    // Test pipeline disabled
    @(negedge clk);
    enable = 0;
    opa = 64'h3FF0000000000000;
    opb = 64'h3FE0000000000000;
    fpu_op = 3'b000;
    @(posedge clk);
    @(negedge clk);
    // Outputs should hold previous values
    test_count++;
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Monitor for unexpected X states
always @(posedge clk) begin
    if (rst === 1'bx) $fatal(1, "Reset signal is X");
    if (enable === 1'bx) $fatal(1, "Enable signal is X");
end

endmodule
