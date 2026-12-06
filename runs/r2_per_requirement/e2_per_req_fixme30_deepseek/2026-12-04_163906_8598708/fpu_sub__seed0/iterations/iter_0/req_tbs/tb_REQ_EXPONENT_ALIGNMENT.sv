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
            reg a_gt_b;
            
            // Extract fields
            exp_a = a[62:52];
            exp_b = b[62:52];
            man_a = a[51:0];
            man_b = b[51:0];
            
            // Determine which operand is larger
            if (exp_a > exp_b) begin
                a_gt_b = 1;
                exp_diff = exp_a - exp_b;
            end else if (exp_b > exp_a) begin
                a_gt_b = 0;
                exp_diff = exp_b - exp_a;
            end else begin
                // Equal exponents - compare mantissas
                if (man_a >= man_b) begin
                    a_gt_b = 1;
                    exp_diff = 0;
                end else begin
                    a_gt_b = 0;
                    exp_diff = 0;
                end
            end
            
            // Check if larger is normalized and smaller is denormalized
            if ((exp_a == 11'h7FF) || (exp_b == 11'h7FF)) begin
                // Handle infinity/NaN cases - skip detailed check
                $display("INFO: Skipping special case check for %s", scenario);
            end else begin
                // Check for denormal handling
                if ((exp_a == 0) && (exp_b != 0)) begin
                    // a is denormal, b is normal
                    if (exp_b > 1) begin
                        exp_diff = exp_b - 1;
                    end
                end else if ((exp_b == 0) && (exp_a != 0)) begin
                    // b is denormal, a is normal
                    if (exp_a > 1) begin
                        exp_diff = exp_a - 1;
                    end
                end
            end
            
            // Compare with expected
            if (exp_diff !== expected_exp_diff) begin
                $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %s: Expected exponent difference %0d, got %0d", 
                       scenario, expected_exp_diff, exp_diff);
            end
            
            // Verify DUT output matches expected
            if (exponent_2 !== expected_exp_diff) begin
                $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %s: DUT exponent_2 = %0d, expected %0d", 
                       scenario, exponent_2, expected_exp_diff);
            end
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
        // Expected exponent difference = 5
        $display("Test 1: normal_exponent_difference");
        apply_stimulus(64'h40F8000000000000, 64'h4044000000000000, 3'b000);
        check_exponent_alignment(64'h40F8000000000000, 64'h4044000000000000, 5, "normal_exponent_difference");
        test_count++;
        
        // Test 2: large_norm_small_denorm_difference
        // a = 1.5 * 2^10 (normal), b = 0.5 * 2^-1022 (denormal)
        // Expected exponent difference = 10 - 1 = 9 (adjusted for denormal)
        $display("Test 2: large_norm_small_denorm_difference");
        apply_stimulus(64'h40F8000000000000, 64'h0008000000000000, 3'b000);
        check_exponent_alignment(64'h40F8000000000000, 64'h0008000000000000, 9, "large_norm_small_denorm_difference");
        test_count++;
        
        // Test 3: equal_exponents
        // a = 1.5 * 2^10, b = 1.25 * 2^10
        // Expected exponent difference = 0
        $display("Test 3: equal_exponents");
        apply_stimulus(64'h40F8000000000000, 64'h40F4000000000000, 3'b000);
        check_exponent_alignment(64'h40F8000000000000, 64'h40F4000000000000, 0, "equal_exponents");
        test_count++;
        
        // Test 4: Reverse order - normal_exponent_difference
        // a = 1.25 * 2^5, b = 1.5 * 2^10
        // Expected exponent difference = 5
        $display("Test 4: normal_exponent_difference (reversed)");
        apply_stimulus(64'h4044000000000000, 64'h40F8000000000000, 3'b000);
        check_exponent_alignment(64'h4044000000000000, 64'h40F8000000000000, 5, "normal_exponent_difference_reversed");
        test_count++;
        
        // Test 5: Large exponent difference
        // a = 1.5 * 2^100, b = 1.25 * 2^10
        // Expected exponent difference = 90
        $display("Test 5: large exponent difference");
        apply_stimulus(64'h4598000000000000, 64'h40F4000000000000, 3'b000);
        check_exponent_alignment(64'h4598000000000000, 64'h40F4000000000000, 90, "large_exponent_difference");
        test_count++;
        
        // Test 6: Both denormalized
        // a = 0.5 * 2^-1022, b = 0.25 * 2^-1022
        // Expected exponent difference = 0 (both denormal)
        $display("Test 6: both denormalized");
        apply_stimulus(64'h0008000000000000, 64'h0004000000000000, 3'b000);
        check_exponent_alignment(64'h0008000000000000, 64'h0004000000000000, 0, "both_denormalized");
        test_count++;
        
        // Test 7: Zero operands
        // a = 0, b = 1.5 * 2^10
        // Expected exponent difference = 10 (treat zero as denormal)
        $display("Test 7: zero operand");
        apply_stimulus(64'h0000000000000000, 64'h40F8000000000000, 3'b000);
        check_exponent_alignment(64'h0000000000000000, 64'h40F8000000000000, 10, "zero_operand");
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
        if (exponent_2 !== 5) begin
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
    
    // Monitor for unexpected behavior
    always @(posedge clk) begin
        if (enable && !rst) begin
            // Additional checks can be added here if needed
        end
    end
    
endmodule
