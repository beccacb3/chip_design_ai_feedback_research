`timescale 1ns/1ps

module tb_REQ_EXPONENT_ALIGNMENT;
    // DUT interface signals
    reg clk;
    reg rst;
    reg enable;
    reg [63:0] opa;
    reg [63:0] opb;
    reg [2:0] fpu_op;
    wire sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;
    
    // Testbench control
    integer test_count;
    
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
    
    // Task to apply stimulus and wait for result
    task apply_stimulus;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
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
    
    // Function to compute expected subtraction result
    function automatic void compute_expected;
        input [63:0] a;
        input [63:0] b;
        output reg [55:0] exp_diff;
        output reg [10:0] exp_exp;
        output reg exp_sign;
        begin
            reg [10:0] exp_a, exp_b;
            reg [51:0] man_a, man_b;
            reg [10:0] exp_diff_raw;
            reg [55:0] man_a_ext, man_b_ext;
            reg [55:0] man_diff;
            reg [10:0] exp_result;
            reg sign_result;
            reg [10:0] shift_count;
            reg found;
            integer i;
            
            // Extract components
            exp_a = a[62:52];
            exp_b = b[62:52];
            man_a = a[51:0];
            man_b = b[51:0];
            
            // Handle special cases
            if (a == 0 && b == 0) begin
                exp_diff = 0;
                exp_exp = 0;
                exp_sign = 0;
                return;
            end
            
            // Determine larger operand
            if (exp_a > exp_b || (exp_a == exp_b && man_a >= man_b)) begin
                // a is larger
                exp_diff_raw = exp_a - exp_b;
                man_a_ext = {1'b1, man_a, 3'b000};  // Add implicit bit and padding
                man_b_ext = {1'b1, man_b, 3'b000};
                
                // Adjust for denormal
                if (exp_b == 0 && man_b != 0 && exp_a != 0) begin
                    exp_diff_raw = exp_diff_raw - 1;
                    man_b_ext = {1'b0, man_b, 3'b000};  // No implicit bit for denormal
                end
                
                // Align mantissas
                if (exp_diff_raw > 0) begin
                    man_b_ext = man_b_ext >> exp_diff_raw;
                end
                
                man_diff = man_a_ext - man_b_ext;
                sign_result = 0;
            end else begin
                // b is larger
                exp_diff_raw = exp_b - exp_a;
                man_a_ext = {1'b1, man_a, 3'b000};
                man_b_ext = {1'b1, man_b, 3'b000};
                
                // Adjust for denormal
                if (exp_a == 0 && man_a != 0 && exp_b != 0) begin
                    exp_diff_raw = exp_diff_raw - 1;
                    man_a_ext = {1'b0, man_a, 3'b000};  // No implicit bit for denormal
                end
                
                // Align mantissas
                if (exp_diff_raw > 0) begin
                    man_a_ext = man_a_ext >> exp_diff_raw;
                end
                
                man_diff = man_b_ext - man_a_ext;
                sign_result = 1;
            end
            
            // Normalize result
            exp_result = (exp_a > exp_b) ? exp_a : exp_b;
            shift_count = 0;
            found = 0;
            
            // Find leading 1 without break
            for (i = 55; i >= 0; i = i - 1) begin
                if (!found && man_diff[i]) begin
                    shift_count = 55 - i;
                    found = 1;
                end
            end
            
            // Shift and adjust exponent
            if (shift_count > 0) begin
                man_diff = man_diff << shift_count;
                if (exp_result >= shift_count) begin
                    exp_result = exp_result - shift_count;
                end else begin
                    exp_result = 0;
                end
            end
            
            // Handle zero result
            if (man_diff == 0) begin
                exp_result = 0;
                sign_result = 0;
            end
            
            exp_diff = man_diff;
            exp_exp = exp_result;
            exp_sign = sign_result;
        end
    endfunction
    
    // Task to check subtraction result
    task check_subtraction;
        input [63:0] a;
        input [63:0] b;
        input string scenario;
        begin
            reg [55:0] exp_diff;
            reg [10:0] exp_exp;
            reg exp_sign;
            reg [55:0] actual_diff;
            reg [10:0] actual_exp;
            reg actual_sign;
            
            // Compute expected result
            compute_expected(a, b, exp_diff, exp_exp, exp_sign);
            
            // Apply stimulus
            apply_stimulus(a, b, 3'b001);
            
            // Sample outputs
            actual_diff = diff_2;
            actual_exp = exponent_2;
            actual_sign = sign;
            
            // Check results
            if (actual_diff !== exp_diff) begin
                $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %s: Expected diff %h, got %h", 
                       scenario, exp_diff, actual_diff);
            end
            if (actual_exp !== exp_exp) begin
                $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %s: Expected exponent %0d, got %0d", 
                       scenario, exp_exp, actual_exp);
            end
            if (actual_sign !== exp_sign) begin
                $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %s: Expected sign %0d, got %0d", 
                       scenario, exp_sign, actual_sign);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        test_count = 0;
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        
        // Reset sequence
        @(negedge clk);
        rst = 0;
        @(posedge clk);
        @(negedge clk);
        
        // Test 1: normal_exponent_difference
        // A = 1.5 * 2^10, B = 1.25 * 2^5
        check_subtraction(
            64'h4098000000000000,  // 1.5 * 2^10
            64'h4044000000000000,  // 1.25 * 2^5
            "normal_exponent_difference"
        );
        
        // Test 2: normal_exponent_difference (reverse order)
        check_subtraction(
            64'h4044000000000000,  // 1.25 * 2^5
            64'h4098000000000000,  // 1.5 * 2^10
            "normal_exponent_difference_reverse"
        );
        
        // Test 3: large_norm_small_denorm_difference
        // A = 1.5 * 2^10 (normalized), B = denormal (2^-1074)
        check_subtraction(
            64'h4098000000000000,  // 1.5 * 2^10
            64'h0000000000000001,  // denormal: 2^-1074
            "large_norm_small_denorm_difference"
        );
        
        // Test 4: large_norm_small_denorm_difference (reverse)
        check_subtraction(
            64'h0000000000000001,  // denormal: 2^-1074
            64'h4098000000000000,  // 1.5 * 2^10
            "large_norm_small_denorm_difference_reverse"
        );
        
        // Test 5: equal_exponents
        // A = 1.5 * 2^10, B = 1.25 * 2^10
        check_subtraction(
            64'h4098000000000000,  // 1.5 * 2^10
            64'h4094000000000000,  // 1.25 * 2^10
            "equal_exponents"
        );
        
        // Test 6: equal_exponents (both denormal)
        check_subtraction(
            64'h0000000000000001,  // denormal
            64'h0000000000000002,  // denormal
            "equal_exponents_denormal"
        );
        
        // Test 7: equal_exponents (both zero)
        check_subtraction(
            64'h0000000000000000,  // zero
            64'h0000000000000000,  // zero
            "equal_exponents_zero"
        );
        
        // Test 8: large exponent difference
        // A = 1.0 * 2^1023, B = 1.0 * 2^0
        check_subtraction(
            64'h7FE0000000000000,  // 1.0 * 2^1023
            64'h3FF0000000000000,  // 1.0 * 2^0
            "large_exponent_difference"
        );
        
        // Test 9: small exponent difference
        // A = 1.0 * 2^10, B = 1.0 * 2^9
        check_subtraction(
            64'h4090000000000000,  // 1.0 * 2^10
            64'h4080000000000000,  // 1.0 * 2^9
            "small_exponent_difference"
        );
        
        // Test 10: exponent difference with denormal adjustment
        // A = 1.0 * 2^1 (normalized), B = denormal
        check_subtraction(
            64'h4000000000000000,  // 1.0 * 2^1
            64'h0000000000000001,  // denormal: 2^-1074
            "denormal_adjustment"
        );
        
        // Test 11: equal values (result should be zero)
        check_subtraction(
            64'h4098000000000000,  // 1.5 * 2^10
            64'h4098000000000000,  // 1.5 * 2^10
            "equal_values_zero_result"
        );
        
        // Test 12: different signs (addition case)
        // A = 1.5 * 2^10, B = -1.25 * 2^5
        check_subtraction(
            64'h4098000000000000,  // 1.5 * 2^10
            64'hC044000000000000,  // -1.25 * 2^5
            "different_signs"
        );
        
        // Disable module
        @(negedge clk);
        enable = 0;
        
        // All tests passed
        $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Testbench timeout");
    end

endmodule
