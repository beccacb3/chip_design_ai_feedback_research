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
    
    // Task to check exponent alignment
    task check_exponent_alignment;
        input [63:0] a;
        input [63:0] b;
        input [10:0] expected_exp_diff;
        input string scenario;
        begin
            reg [10:0] exp_a, exp_b;
            reg [51:0] man_a, man_b;
            reg [10:0] exp_diff;
            reg [10:0] actual_exp_diff;
            
            // Extract exponents and mantissas
            exp_a = a[62:52];
            exp_b = b[62:52];
            man_a = a[51:0];
            man_b = b[51:0];
            
            // Compute expected exponent difference
            if (exp_a > exp_b) begin
                exp_diff = exp_a - exp_b;
                // Adjust for denormal case: larger normalized, smaller denormal
                if (exp_b == 0 && man_b != 0 && exp_a != 0) begin
                    exp_diff = exp_diff - 1;
                end
            end else if (exp_b > exp_a) begin
                exp_diff = exp_b - exp_a;
                // Adjust for denormal case: larger normalized, smaller denormal
                if (exp_a == 0 && man_a != 0 && exp_b != 0) begin
                    exp_diff = exp_diff - 1;
                end
            end else begin
                exp_diff = 0;
            end
            
            // Apply stimulus
            apply_stimulus(a, b, 3'b001);
            
            // Sample output
            actual_exp_diff = exponent_2;
            
            // Check if exponent difference matches expected
            if (actual_exp_diff !== expected_exp_diff) begin
                $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %s: Expected exponent diff %0d, got %0d", 
                       scenario, expected_exp_diff, actual_exp_diff);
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
        // Expected exponent diff = 5
        check_exponent_alignment(
            64'h4098000000000000,  // 1.5 * 2^10
            64'h4044000000000000,  // 1.25 * 2^5
            5,
            "normal_exponent_difference"
        );
        
        // Test 2: normal_exponent_difference (reverse order)
        // A = 1.25 * 2^5, B = 1.5 * 2^10
        // Expected exponent diff = 5
        check_exponent_alignment(
            64'h4044000000000000,  // 1.25 * 2^5
            64'h4098000000000000,  // 1.5 * 2^10
            5,
            "normal_exponent_difference_reverse"
        );
        
        // Test 3: large_norm_small_denorm_difference
        // A = 1.5 * 2^10 (normalized), B = denormal (0.5 * 2^-1022)
        // Expected exponent diff = 10 - (-1022) - 1 = 1031
        check_exponent_alignment(
            64'h4098000000000000,  // 1.5 * 2^10
            64'h0000000000000001,  // denormal: 2^-1074
            1031,
            "large_norm_small_denorm_difference"
        );
        
        // Test 4: large_norm_small_denorm_difference (reverse)
        // A = denormal, B = 1.5 * 2^10 (normalized)
        check_exponent_alignment(
            64'h0000000000000001,  // denormal: 2^-1074
            64'h4098000000000000,  // 1.5 * 2^10
            1031,
            "large_norm_small_denorm_difference_reverse"
        );
        
        // Test 5: equal_exponents
        // A = 1.5 * 2^10, B = 1.25 * 2^10
        // Expected exponent diff = 0
        check_exponent_alignment(
            64'h4098000000000000,  // 1.5 * 2^10
            64'h4094000000000000,  // 1.25 * 2^10
            0,
            "equal_exponents"
        );
        
        // Test 6: equal_exponents (both denormal)
        // A = denormal, B = denormal
        check_exponent_alignment(
            64'h0000000000000001,  // denormal
            64'h0000000000000002,  // denormal
            0,
            "equal_exponents_denormal"
        );
        
        // Test 7: equal_exponents (both zero)
        check_exponent_alignment(
            64'h0000000000000000,  // zero
            64'h0000000000000000,  // zero
            0,
            "equal_exponents_zero"
        );
        
        // Test 8: large exponent difference
        // A = 1.0 * 2^1023, B = 1.0 * 2^0
        check_exponent_alignment(
            64'h7FE0000000000000,  // 1.0 * 2^1023
            64'h3FF0000000000000,  // 1.0 * 2^0
            1023,
            "large_exponent_difference"
        );
        
        // Test 9: small exponent difference
        // A = 1.0 * 2^10, B = 1.0 * 2^9
        check_exponent_alignment(
            64'h4090000000000000,  // 1.0 * 2^10
            64'h4080000000000000,  // 1.0 * 2^9
            1,
            "small_exponent_difference"
        );
        
        // Test 10: exponent difference with denormal adjustment
        // A = 1.0 * 2^1 (normalized), B = denormal
        check_exponent_alignment(
            64'h4000000000000000,  // 1.0 * 2^1
            64'h0000000000000001,  // denormal: 2^-1074
            1074,
            "denormal_adjustment"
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
