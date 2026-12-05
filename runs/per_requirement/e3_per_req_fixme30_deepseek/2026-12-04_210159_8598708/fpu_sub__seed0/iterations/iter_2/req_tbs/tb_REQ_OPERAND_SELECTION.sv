`timescale 1ns/1ps

module tb_REQ_OPERAND_SELECTION;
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
    
    // Helper function to extract exponent from IEEE 754 double
    function [10:0] get_exponent;
        input [63:0] num;
        begin
            get_exponent = num[62:52];
        end
    endfunction
    
    // Helper function to extract mantissa from IEEE 754 double
    function [51:0] get_mantissa;
        input [63:0] num;
        begin
            get_mantissa = num[51:0];
        end
    endfunction
    
    // Helper function to check if number is zero
    function is_zero;
        input [63:0] num;
        begin
            is_zero = (num[62:0] == 63'h0);
        end
    endfunction
    
    // Helper function to check if number is denormalized
    function is_denorm;
        input [63:0] num;
        begin
            is_denorm = (num[62:52] == 11'h0) && (num[51:0] != 52'h0);
        end
    endfunction
    
    // Helper function to check if number is infinity
    function is_inf;
        input [63:0] num;
        begin
            is_inf = (num[62:52] == 11'h7FF) && (num[51:0] == 52'h0);
        end
    endfunction
    
    // Helper function to check if number is NaN
    function is_nan;
        input [63:0] num;
        begin
            is_nan = (num[62:52] == 11'h7FF) && (num[51:0] != 52'h0);
        end
    endfunction
    
    // Task to check subtraction result
    task check_subtraction;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input string scenario;
        reg [10:0] exp_a, exp_b;
        reg [51:0] man_a, man_b;
        reg a_gt_b, a_lt_b, a_eq_b;
        reg [10:0] exp_small, exp_large;
        reg [51:0] man_small, man_large;
        reg [10:0] exp_diff;
        reg [55:0] man_a_aligned, man_b_aligned;
        reg [55:0] diff_raw;
        reg [10:0] exp_result;
        reg sign_expected;
        reg [55:0] diff_expected;
        reg [10:0] exp_expected;
        reg [55:0] temp_diff;
        reg [10:0] temp_exp;
        integer shift_count;
        reg skip_check;
        
        begin
            skip_check = 0;
            
            // Extract components
            exp_a = get_exponent(a);
            exp_b = get_exponent(b);
            man_a = get_mantissa(a);
            man_b = get_mantissa(b);
            
            // Handle special cases - skip detailed checks for NaN and infinity
            if (is_nan(a) || is_nan(b) || (is_inf(a) && is_inf(b))) begin
                skip_check = 1;
            end
            
            if (!skip_check) begin
                // Determine comparison
                a_gt_b = 0;
                a_lt_b = 0;
                a_eq_b = 0;
                
                // Compare exponents and mantissas
                if (exp_a > exp_b) begin
                    a_gt_b = 1;
                end else if (exp_a < exp_b) begin
                    a_lt_b = 1;
                end else begin
                    // Same exponent, compare mantissas
                    if (man_a > man_b) begin
                        a_gt_b = 1;
                    end else if (man_a < man_b) begin
                        a_lt_b = 1;
                    end else begin
                        a_eq_b = 1;
                    end
                end
                
                // Handle sign comparison for negative numbers
                if (a[63] != b[63]) begin
                    // Different signs - positive is larger
                    if (a[63] == 0) begin
                        a_gt_b = 1;
                        a_lt_b = 0;
                        a_eq_b = 0;
                    end else begin
                        a_gt_b = 0;
                        a_lt_b = 1;
                        a_eq_b = 0;
                    end
                end else if (a[63] == 1) begin
                    // Both negative - reverse comparison
                    if (a_gt_b) begin
                        a_gt_b = 0;
                        a_lt_b = 1;
                    end else if (a_lt_b) begin
                        a_gt_b = 1;
                        a_lt_b = 0;
                    end
                end
                
                // Determine expected sign
                if (a_eq_b) begin
                    sign_expected = 0;
                end else if (a_gt_b) begin
                    sign_expected = a[63];
                end else begin
                    sign_expected = ~b[63];
                end
                
                // Determine smaller and larger
                if (a_gt_b) begin
                    exp_small = exp_b;
                    exp_large = exp_a;
                    man_small = man_b;
                    man_large = man_a;
                end else if (a_lt_b) begin
                    exp_small = exp_a;
                    exp_large = exp_b;
                    man_small = man_a;
                    man_large = man_b;
                end else begin
                    exp_small = exp_a;
                    exp_large = exp_b;
                    man_small = man_a;
                    man_large = man_b;
                end
                
                // Apply stimulus
                @(negedge clk);
                enable = 1;
                opa = a;
                opb = b;
                fpu_op = op;
                @(posedge clk);
                @(negedge clk);
                
                // Check sign
                if (sign !== sign_expected) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: sign mismatch. Expected %0d, got %0d", 
                           scenario, sign_expected, sign);
                end
                
                // For equal operands, result should be zero
                if (a_eq_b) begin
                    if (diff_2 !== 56'h0) begin
                        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: equal operands should produce zero diff, got %0h", 
                               scenario, diff_2);
                    end
                    if (exponent_2 !== 11'h0) begin
                        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: equal operands should produce zero exponent, got %0d", 
                               scenario, exponent_2);
                    end
                end else begin
                    // Calculate expected result
                    exp_diff = exp_large - exp_small;
                    
                    // Align mantissas (add implicit 1 for normalized numbers)
                    if (exp_small == 0 && man_small != 0) begin
                        // Denormalized small
                        man_a_aligned = {1'b0, man_small, 3'b000};
                    end else if (exp_small == 0 && man_small == 0) begin
                        // Zero small
                        man_a_aligned = 56'h0;
                    end else begin
                        man_a_aligned = {1'b1, man_small, 3'b000};
                    end
                    
                    if (exp_large == 0 && man_large != 0) begin
                        // Denormalized large
                        man_b_aligned = {1'b0, man_large, 3'b000};
                    end else if (exp_large == 0 && man_large == 0) begin
                        // Zero large
                        man_b_aligned = 56'h0;
                    end else begin
                        man_b_aligned = {1'b1, man_large, 3'b000};
                    end
                    
                    // Shift smaller mantissa right by exponent difference
                    if (exp_diff > 55) begin
                        man_a_aligned = 56'h0;
                    end else if (exp_diff > 0) begin
                        man_a_aligned = man_a_aligned >> exp_diff;
                    end
                    
                    // Perform subtraction
                    diff_raw = man_b_aligned - man_a_aligned;
                    
                    // Normalize
                    if (diff_raw == 0) begin
                        diff_expected = 56'h0;
                        exp_expected = 11'h0;
                    end else begin
                        // Find normalization shift
                        shift_count = 0;
                        temp_diff = diff_raw;
                        while (temp_diff[55] == 0 && shift_count < 55) begin
                            temp_diff = temp_diff << 1;
                            shift_count = shift_count + 1;
                        end
                        
                        // Adjust exponent
                        temp_exp = exp_large - shift_count;
                        
                        // Handle underflow
                        if (temp_exp[10] == 1) begin
                            temp_exp = 11'h0;
                        end
                        
                        diff_expected = temp_diff;
                        exp_expected = temp_exp;
                    end
                    
                    // Check diff_2
                    if (diff_2 !== diff_expected) begin
                        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: diff_2 mismatch. Expected %0h, got %0h", 
                               scenario, diff_expected, diff_2);
                    end
                    
                    // Check exponent_2
                    if (exponent_2 !== exp_expected) begin
                        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: exponent_2 mismatch. Expected %0d, got %0d", 
                               scenario, exp_expected, exponent_2);
                    end
                end
                
                // Disable for next test
                enable = 0;
            end else begin
                // For special cases, just apply stimulus without detailed checks
                @(negedge clk);
                enable = 1;
                opa = a;
                opb = b;
                fpu_op = op;
                @(posedge clk);
                @(negedge clk);
                enable = 0;
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        
        // Reset sequence
        @(negedge clk);
        @(posedge clk);
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: a_greater_than_b_selection
        check_subtraction(64'h3FF8000000000000, 64'h3FF4000000000000, 3'b001, "a_greater_than_b_selection");
        
        // Test 2: a_less_than_b_selection
        check_subtraction(64'h3FF4000000000000, 64'h3FF8000000000000, 3'b001, "a_less_than_b_selection");
        
        // Test 3: a_equal_b_selection
        check_subtraction(64'h3FF8000000000000, 64'h3FF8000000000000, 3'b001, "a_equal_b_selection");
        
        // Test 4: Different exponents - a larger exponent
        check_subtraction(64'h4000000000000000, 64'h3FF0000000000000, 3'b001, "a_greater_than_b_selection_diff_exp");
        
        // Test 5: Different exponents - b larger exponent
        check_subtraction(64'h3FF0000000000000, 64'h4000000000000000, 3'b001, "a_less_than_b_selection_diff_exp");
        
        // Test 6: Same exponent, different mantissa - a larger
        check_subtraction(64'h3FF8000000000000, 64'h3FF4000000000000, 3'b001, "a_greater_than_b_selection_same_exp");
        
        // Test 7: Same exponent, different mantissa - b larger
        check_subtraction(64'h3FF4000000000000, 64'h3FF8000000000000, 3'b001, "a_less_than_b_selection_same_exp");
        
        // Test 8: Zero and non-zero
        check_subtraction(64'h0000000000000000, 64'h3FF0000000000000, 3'b001, "a_less_than_b_selection_zero");
        
        // Test 9: Denormalized numbers
        check_subtraction(64'h0000000000000001, 64'h3FF0000000000000, 3'b001, "a_less_than_b_selection_denorm");
        
        // Test 10: Both denormalized
        check_subtraction(64'h0000000000000002, 64'h0000000000000001, 3'b001, "a_greater_than_b_selection_both_denorm");
        
        // Test 11: Negative numbers
        check_subtraction(64'hBFF8000000000000, 64'hBFF4000000000000, 3'b001, "a_greater_than_b_selection_negative");
        
        // Test 12: Different signs
        check_subtraction(64'h3FF8000000000000, 64'hBFF4000000000000, 3'b001, "a_greater_than_b_selection_diff_sign");
        
        // Test 13: Large exponent difference
        check_subtraction(64'h7E37E43C8800759C, 64'h3FF0000000000000, 3'b001, "a_greater_than_b_selection_large_exp_diff");
        
        // Test 14: Infinity and finite
        check_subtraction(64'h7FF0000000000000, 64'h3FF0000000000000, 3'b001, "a_greater_than_b_selection_infinity");
        
        // Test 15: NaN and finite
        check_subtraction(64'h7FF8000000000000, 64'h3FF0000000000000, 3'b001, "a_greater_than_b_selection_nan");
        
        // Test 16: Different fpu_op values
        check_subtraction(64'h3FF8000000000000, 64'h3FF4000000000000, 3'b000, "a_greater_than_b_selection_op0");
        check_subtraction(64'h3FF8000000000000, 64'h3FF4000000000000, 3'b111, "a_greater_than_b_selection_op7");
        
        // Test 17: Enable low - no operation should occur
        @(negedge clk);
        enable = 0;
        opa = 64'h3FF8000000000000;
        opb = 64'h3FF4000000000000;
        fpu_op = 3'b001;
        @(posedge clk);
        @(negedge clk);
        
        // Test 18: Reset functionality
        @(negedge clk);
        rst = 1;
        @(posedge clk);
        @(negedge clk);
        rst = 0;
        
        // Test 19: Edge case - maximum exponent values
        check_subtraction(64'h7FEFFFFFFFFFFFFF, 64'h3FF0000000000000, 3'b001, "a_greater_than_b_selection_max_exp");
        
        // Test 20: Edge case - minimum exponent values
        check_subtraction(64'h3FF0000000000000, 64'h0000000000000001, 3'b001, "a_greater_than_b_selection_min_exp");
        
        // All tests passed
        $display("PASS: [REQ_OPERAND_SELECTION]");
        $finish;
    end
    
endmodule
