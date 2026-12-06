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
            #1; // Small delay to avoid race
        end
    endtask
    
    // Task to check subtraction result
    task check_subtraction;
        input [63:0] a;
        input [63:0] b;
        input [10:0] expected_exp;
        input [55:0] expected_diff;
        input string scenario;
        begin
            // Check exponent
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %s: Expected exponent %0d, got %0d", 
                       scenario, expected_exp, exponent_2);
            end
            
            // Check mantissa
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %s: Expected diff %0h, got %0h", 
                       scenario, expected_diff, diff_2);
            end
        end
    endtask
    
    // Task to compute expected subtraction result
    task compute_expected;
        input [63:0] a;
        input [63:0] b;
        output [10:0] exp_out;
        output [55:0] diff_out;
        begin
            reg [10:0] exp_a, exp_b;
            reg [52:0] man_a, man_b;
            reg [10:0] exp_diff;
            reg [55:0] aligned_a, aligned_b;
            reg [55:0] result;
            reg [10:0] result_exp;
            reg [10:0] shift_count;
            reg found;
            integer i;
            
            // Extract fields
            exp_a = a[62:52];
            exp_b = b[62:52];
            man_a = {1'b1, a[51:0]}; // Add implicit 1
            man_b = {1'b1, b[51:0]};
            
            // Handle denormals
            if (exp_a == 0) man_a = {1'b0, a[51:0]};
            if (exp_b == 0) man_b = {1'b0, b[51:0]};
            
            // Determine larger operand
            if (exp_a > exp_b) begin
                exp_diff = exp_a - exp_b;
                result_exp = exp_a;
                aligned_a = {3'b000, man_a};
                aligned_b = {3'b000, man_b} >> exp_diff;
            end else if (exp_b > exp_a) begin
                exp_diff = exp_b - exp_a;
                result_exp = exp_b;
                aligned_a = {3'b000, man_a} >> exp_diff;
                aligned_b = {3'b000, man_b};
            end else begin
                exp_diff = 0;
                result_exp = exp_a;
                aligned_a = {3'b000, man_a};
                aligned_b = {3'b000, man_b};
            end
            
            // Perform subtraction
            result = aligned_a - aligned_b;
            
            // Normalize result
            if (result == 0) begin
                result_exp = 0;
            end else begin
                // Find leading 1
                shift_count = 0;
                found = 0;
                for (i = 55; i >= 0; i = i - 1) begin
                    if (!found && result[i]) begin
                        shift_count = 55 - i;
                        found = 1;
                    end
                end
                result = result << shift_count;
                result_exp = result_exp - shift_count;
            end
            
            exp_out = result_exp;
            diff_out = result;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        test_count = 0;
        
        // Reset sequence
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: normal_exponent_difference
        // a = 1.5 * 2^10, b = 1.25 * 2^5
        $display("Test 1: normal_exponent_difference");
        apply_stimulus(64'h40F8000000000000, 64'h4044000000000000, 3'b000);
        // Expected: 1.5*2^10 - 1.25*2^5 ≈ 1.5*2^10 (exponent 10, mantissa ~1.5)
        check_subtraction(64'h40F8000000000000, 64'h4044000000000000, 10, 56'hC0000000000000, "normal_exponent_difference");
        test_count++;
        
        // Test 2: large_norm_small_denorm_difference
        // a = 1.5 * 2^10 (normal), b = 0.5 * 2^-1022 (denormal)
        $display("Test 2: large_norm_small_denorm_difference");
        apply_stimulus(64'h40F8000000000000, 64'h0008000000000000, 3'b000);
        // Expected: 1.5*2^10 - tiny ≈ 1.5*2^10 (exponent 10, mantissa ~1.5)
        check_subtraction(64'h40F8000000000000, 64'h0008000000000000, 10, 56'hC0000000000000, "large_norm_small_denorm_difference");
        test_count++;
        
        // Test 3: equal_exponents
        // a = 1.5 * 2^10, b = 1.25 * 2^10
        $display("Test 3: equal_exponents");
        apply_stimulus(64'h40F8000000000000, 64'h40F4000000000000, 3'b000);
        // Expected: 0.25*2^10 = 1.0*2^8 (exponent 8, mantissa 1.0)
        check_subtraction(64'h40F8000000000000, 64'h40F4000000000000, 8, 56'h80000000000000, "equal_exponents");
        test_count++;
        
        // Test 4: Reverse order - normal_exponent_difference
        // a = 1.25 * 2^5, b = 1.5 * 2^10
        $display("Test 4: normal_exponent_difference (reversed)");
        apply_stimulus(64'h4044000000000000, 64'h40F8000000000000, 3'b000);
        // Expected: 1.25*2^5 - 1.5*2^10 = -(1.5*2^10 - 1.25*2^5) ≈ -1.5*2^10
        check_subtraction(64'h4044000000000000, 64'h40F8000000000000, 10, 56'hC0000000000000, "normal_exponent_difference_reversed");
        test_count++;
        
        // Test 5: Large exponent difference
        // a = 1.5 * 2^100, b = 1.25 * 2^10
        $display("Test 5: large exponent difference");
        apply_stimulus(64'h4598000000000000, 64'h40F4000000000000, 3'b000);
        // Expected: 1.5*2^100 - tiny ≈ 1.5*2^100 (exponent 100, mantissa ~1.5)
        check_subtraction(64'h4598000000000000, 64'h40F4000000000000, 100, 56'hC0000000000000, "large_exponent_difference");
        test_count++;
        
        // Test 6: Both denormalized
        // a = 0.5 * 2^-1022, b = 0.25 * 2^-1022
        $display("Test 6: both denormalized");
        apply_stimulus(64'h0008000000000000, 64'h0004000000000000, 3'b000);
        // Expected: 0.25*2^-1022 (exponent 0, mantissa 0.25)
        check_subtraction(64'h0008000000000000, 64'h0004000000000000, 0, 56'h40000000000000, "both_denormalized");
        test_count++;
        
        // Test 7: Zero operands
        // a = 0, b = 1.5 * 2^10
        $display("Test 7: zero operand");
        apply_stimulus(64'h0000000000000000, 64'h40F8000000000000, 3'b000);
        // Expected: 0 - 1.5*2^10 = -1.5*2^10 (exponent 10, mantissa ~1.5)
        check_subtraction(64'h0000000000000000, 64'h40F8000000000000, 10, 56'hC0000000000000, "zero_operand");
        test_count++;
        
        // Test 8: Disable functionality
        $display("Test 8: disable functionality");
        @(negedge clk);
        enable = 0;
        opa = 64'h40F8000000000000;
        opb = 64'h4044000000000000;
        @(posedge clk);
        #1;
        // Output should not change when disabled
        if (exponent_2 !== 10) begin
            $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] disable: Output changed when disabled");
        end
        test_count++;
        
        // Test 9: Reset functionality
        $display("Test 9: reset functionality");
        @(negedge clk);
        rst = 1;
        @(posedge clk);
        #1;
        if (exponent_2 !== 0) begin
            $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] reset: exponent_2 not cleared");
        end
        rst = 0;
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
        $finish;
    end
    
endmodule
