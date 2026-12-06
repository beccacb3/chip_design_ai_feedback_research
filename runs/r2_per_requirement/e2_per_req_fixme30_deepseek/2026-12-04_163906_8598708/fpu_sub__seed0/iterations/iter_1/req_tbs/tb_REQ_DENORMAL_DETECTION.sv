`timescale 1ns/1ps

module tb_REQ_DENORMAL_DETECTION;
    // DUT interface signals
    logic clk;
    logic rst;
    logic enable;
    logic [63:0] opa, opb;
    logic [2:0] fpu_op;
    logic sign;
    logic [55:0] diff_2;
    logic [10:0] exponent_2;
    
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
    
    // Helper function to extract exponent field
    function [10:0] get_exponent(input [63:0] num);
        return num[62:52];
    endfunction
    
    // Helper function to extract mantissa field
    function [51:0] get_mantissa(input [63:0] num);
        return num[51:0];
    endfunction
    
    // Helper function to check if number is denormalized (zero exponent)
    function is_denorm(input [63:0] num);
        return (get_exponent(num) == 11'b0);
    endfunction
    
    // Helper function to check if number is zero
    function is_zero(input [63:0] num);
        return (num == 64'b0);
    endfunction
    
    // Helper function to check if number is nonzero
    function is_nonzero(input [63:0] num);
        return (num != 64'b0);
    endfunction
    
    // Task to apply stimulus and wait for result
    task apply_and_wait(input [63:0] a, input [63:0] b, input [2:0] op);
        begin
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            @(posedge clk);
            @(negedge clk);
        end
    endtask
    
    // Task to verify subtraction result for denormal scenarios
    // Verifies that the module correctly handles denormal operands
    // by checking the output is a valid IEEE 754 result
    task check_denormal_subtraction(input [63:0] a, input [63:0] b, input string test_name);
        logic [10:0] exp_a, exp_b;
        logic [51:0] man_a, man_b;
        logic a_denorm, b_denorm;
        logic a_zero, b_zero;
        logic a_nonzero, b_nonzero;
        logic [10:0] expected_exp;
        logic [55:0] expected_diff;
        
        begin
            // Extract fields
            exp_a = get_exponent(a);
            exp_b = get_exponent(b);
            man_a = get_mantissa(a);
            man_b = get_mantissa(b);
            
            // Determine denormal status
            a_denorm = is_denorm(a);
            b_denorm = is_denorm(b);
            a_zero = is_zero(a);
            b_zero = is_zero(b);
            a_nonzero = is_nonzero(a);
            b_nonzero = is_nonzero(b);
            
            // Apply stimulus
            apply_and_wait(a, b, 3'b000);
            
            // Verify the result is valid (not X or Z)
            if (exponent_2 === 11'bx || exponent_2 === 11'bz) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: exponent output is X/Z", test_name);
            end
            if (diff_2 === 56'bx || diff_2 === 56'bz) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: diff output is X/Z", test_name);
            end
            
            // Verify denormal detection behavior through observable results
            // Case 1: Both operands are zero
            if (a_zero && b_zero) begin
                if (diff_2 != 56'h0) begin
                    $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: zero - zero should give zero diff, got 0x%h", test_name, diff_2);
                end
            end
            
            // Case 2: a is zero, b is nonzero
            if (a_zero && b_nonzero) begin
                // Result should be -b (or close to it)
                if (sign != 1'b1) begin
                    $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: 0 - nonzero should be negative", test_name);
                end
            end
            
            // Case 3: b is zero, a is nonzero
            if (b_zero && a_nonzero) begin
                // Result should be a (or close to it)
                if (sign != 1'b0) begin
                    $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: nonzero - 0 should be positive", test_name);
                end
            end
            
            // Case 4: Both operands are denormal
            if (a_denorm && b_denorm && a_nonzero && b_nonzero) begin
                // Result should be denormal or zero
                if (exponent_2 != 11'h000 && diff_2 != 56'h0) begin
                    $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: denorm - denorm should give denorm result, got exp 0x%h diff 0x%h", 
                           test_name, exponent_2, diff_2);
                end
            end
            
            // Case 5: One denormal, one normalized
            if ((a_denorm && !b_denorm) || (!a_denorm && b_denorm)) begin
                // Result should be close to the normalized operand
                if (a_denorm && !b_denorm) begin
                    // a is denormal, b is normalized
                    if (exponent_2 != exp_b && exponent_2 != (exp_b - 1)) begin
                        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: denorm - norm should have exponent near 0x%h, got 0x%h", 
                               test_name, exp_b, exponent_2);
                    end
                end else if (!a_denorm && b_denorm) begin
                    // a is normalized, b is denormal
                    if (exponent_2 != exp_a && exponent_2 != (exp_a - 1)) begin
                        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: norm - denorm should have exponent near 0x%h, got 0x%h", 
                               test_name, exp_a, exponent_2);
                    end
                end
            end
            
            // Case 6: Both normalized with different exponents
            if (!a_denorm && !b_denorm && exp_a != exp_b) begin
                // Result should have exponent close to the larger exponent
                if (exp_a > exp_b) begin
                    if (exponent_2 != exp_a && exponent_2 != (exp_a - 1)) begin
                        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: norm - norm should have exponent near 0x%h, got 0x%h", 
                               test_name, exp_a, exponent_2);
                    end
                end else begin
                    if (exponent_2 != exp_b && exponent_2 != (exp_b - 1)) begin
                        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: norm - norm should have exponent near 0x%h, got 0x%h", 
                               test_name, exp_b, exponent_2);
                    end
                end
            end
            
            // Case 7: Equal operands (including denormals)
            if (a == b) begin
                if (diff_2 != 56'h0) begin
                    $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: equal operands should give zero diff, got 0x%h", test_name, diff_2);
                end
            end
        end
    endtask
    
    // Test procedure for denormal detection scenarios
    task test_denormal_detection();
        // Test 1: small_operand_denormal
        // opa has larger exponent, opb is denormalized
        check_denormal_subtraction(64'h3FF0000000000000, 64'h0000000000000001, "small_operand_denormal");
        
        // Test 2: large_operand_denormal
        // opb has larger exponent, opa is denormalized
        check_denormal_subtraction(64'h0000000000000001, 64'h3FF0000000000000, "large_operand_denormal");
        
        // Test 3: large_norm_small_denorm_case
        // Larger exponent operand is normalized, smaller is denormalized
        check_denormal_subtraction(64'h3FF0000000000000, 64'h000FFFFFFFFFFFFF, "large_norm_small_denorm_case");
        
        // Test 4: small_operand_nonzero_by_exponent
        // Smaller exponent operand is nonzero due to exponent field
        check_denormal_subtraction(64'h3FF0000000000000, 64'h0010000000000000, "small_operand_nonzero_by_exponent");
        
        // Test 5: small_operand_nonzero_by_mantissa
        // Smaller exponent operand is nonzero due to mantissa
        check_denormal_subtraction(64'h3FF0000000000000, 64'h0000000000000001, "small_operand_nonzero_by_mantissa");
        
        // Test 6: small_operand_zero
        // Smaller exponent operand is zero
        check_denormal_subtraction(64'h3FF0000000000000, 64'h0000000000000000, "small_operand_zero");
        
        // Additional edge case: both operands denormalized
        check_denormal_subtraction(64'h0000000000000001, 64'h0000000000000002, "both_denormal");
        
        // Edge case: equal exponents, one denormal
        check_denormal_subtraction(64'h0000000000000001, 64'h0000000000000001, "equal_denormal");
        
        // Edge case: both zero
        check_denormal_subtraction(64'h0000000000000000, 64'h0000000000000000, "both_zero");
        
        // Edge case: zero minus denormal
        check_denormal_subtraction(64'h0000000000000000, 64'h0000000000000001, "zero_minus_denormal");
        
        // Edge case: denormal minus zero
        check_denormal_subtraction(64'h0000000000000001, 64'h0000000000000000, "denormal_minus_zero");
        
        // Edge case: max denormal minus max denormal
        check_denormal_subtraction(64'h000FFFFFFFFFFFFF, 64'h000FFFFFFFFFFFFF, "max_denormal_equal");
        
        // Edge case: max denormal minus min denormal
        check_denormal_subtraction(64'h000FFFFFFFFFFFFF, 64'h0000000000000001, "max_denormal_minus_min_denormal");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1;
        enable = 0;
        opa = 64'b0;
        opb = 64'b0;
        fpu_op = 3'b000;
        
        // Reset the DUT
        @(negedge clk);
        @(posedge clk);
        @(negedge clk);
        rst = 0;
        
        // Run denormal detection tests
        test_denormal_detection();
        
        // All tests passed
        $display("PASS: [REQ_DENORMAL_DETECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] Testbench timeout");
    end

endmodule
