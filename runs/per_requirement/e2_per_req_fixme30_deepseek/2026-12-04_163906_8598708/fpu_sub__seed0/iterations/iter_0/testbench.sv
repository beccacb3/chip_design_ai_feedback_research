`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk;
    logic rst;
    logic enable;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [2:0] fpu_op;
    logic sign;
    logic [55:0] diff_2;
    logic [10:0] exponent_2;
    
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
    
    // Task to apply reset and check outputs
    task apply_reset_and_check(input logic with_enable);
        // Apply reset
        rst = 1;
        enable = with_enable;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000;
        
        // Wait for reset to take effect
        @(posedge clk);
        #1; // Sample after clock edge
        
        // Check all outputs are zero
        if (sign !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign not cleared during reset (with_enable=%0d)", with_enable); end
        if (diff_2 !== 56'h0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 not cleared during reset (with_enable=%0d)", with_enable); end
        if (exponent_2 !== 11'h0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 not cleared during reset (with_enable=%0d)", with_enable); end
        
        // Deassert reset
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to check outputs remain zero after reset deassertion
    task check_outputs_stay_zero(input string scenario);
        if (sign !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign changed after reset deassertion in %s", scenario); end
        if (diff_2 !== 56'h0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 changed after reset deassertion in %s", scenario); end
        if (exponent_2 !== 11'h0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 changed after reset deassertion in %s", scenario); end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        rst = 0;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        
        // Wait for initial stabilization
        #10;
        
        // Scenario 1: reset_asserted (enable=0)
        apply_reset_and_check(0);
        check_outputs_stay_zero("reset_asserted");
        
        // Scenario 2: reset_asserted_with_enable (enable=1)
        apply_reset_and_check(1);
        check_outputs_stay_zero("reset_asserted_with_enable");
        
        // Additional check: reset with different operand values
        rst = 1;
        enable = 1;
        opa = 64'hBFF0000000000000; // -1.0
        opb = 64'h7FF0000000000000; // Infinity
        fpu_op = 3'b101;
        
        @(posedge clk);
        #1;
        
        if (sign !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign not cleared with different operands"); end
        if (diff_2 !== 56'h0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 not cleared with different operands"); end
        if (exponent_2 !== 11'h0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 not cleared with different operands"); end
        
        rst = 0;
        @(posedge clk);
        #1;
        
        // Verify outputs still zero after reset deassertion
        check_outputs_stay_zero("different_operands");
        
        // All checks passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_DENORMAL_DETECTION =====
module tb_REQ_DENORMAL_DETECTION;
    reg __req_done = 1'b0;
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
    
    // Test helper task to apply stimulus and wait for result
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
    
    // Test procedure for denormal detection scenarios
    task test_denormal_detection();
        // Test 1: small_operand_denormal
        // opa has larger exponent, opb is denormalized
        begin
            opa = 64'h3FF0000000000000; // 1.0 (normalized)
            opb = 64'h0000000000000001; // smallest denormal
            apply_and_wait(opa, opb, 3'b000);
            
            // Check that the smaller exponent operand (opb) is denormalized
            // This should be reflected in the subtraction result
            // The result should be approximately 1.0 since denormal is negligible
            if (exponent_2 != 11'h3FF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal: expected exponent 0x3FF, got 0x%h", exponent_2); end
            end
        end
        
        // Test 2: large_operand_denormal
        // opb has larger exponent, opa is denormalized
        begin
            opa = 64'h0000000000000001; // smallest denormal
            opb = 64'h3FF0000000000000; // 1.0 (normalized)
            apply_and_wait(opa, opb, 3'b000);
            
            // Check that the larger exponent operand (opb) is normalized
            // Result should be negative 1.0 approximately
            if (exponent_2 != 11'h3FF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal: expected exponent 0x3FF, got 0x%h", exponent_2); end
            end
            if (sign != 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal: expected negative sign"); end
            end
        end
        
        // Test 3: large_norm_small_denorm_case
        // Larger exponent operand is normalized, smaller is denormalized
        begin
            opa = 64'h3FF0000000000000; // 1.0 (normalized, larger exponent)
            opb = 64'h000FFFFFFFFFFFFF; // max denormal
            apply_and_wait(opa, opb, 3'b000);
            
            // Result should be close to 1.0
            if (exponent_2 != 11'h3FF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case: expected exponent 0x3FF, got 0x%h", exponent_2); end
            end
        end
        
        // Test 4: small_operand_nonzero_by_exponent
        // Smaller exponent operand is nonzero due to exponent field
        begin
            opa = 64'h3FF0000000000000; // 1.0
            opb = 64'h0010000000000000; // smallest normalized number
            apply_and_wait(opa, opb, 3'b000);
            
            // Both operands are normalized, result should be valid
            if (exponent_2 != 11'h3FF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_exponent: expected exponent 0x3FF, got 0x%h", exponent_2); end
            end
        end
        
        // Test 5: small_operand_nonzero_by_mantissa
        // Smaller exponent operand is nonzero due to mantissa
        begin
            opa = 64'h3FF0000000000000; // 1.0
            opb = 64'h0000000000000001; // denormal with nonzero mantissa
            apply_and_wait(opa, opb, 3'b000);
            
            // Result should be close to 1.0
            if (exponent_2 != 11'h3FF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_mantissa: expected exponent 0x3FF, got 0x%h", exponent_2); end
            end
        end
        
        // Test 6: small_operand_zero
        // Smaller exponent operand is zero
        begin
            opa = 64'h3FF0000000000000; // 1.0
            opb = 64'h0000000000000000; // zero
            apply_and_wait(opa, opb, 3'b000);
            
            // Result should be exactly 1.0
            if (exponent_2 != 11'h3FF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: expected exponent 0x3FF, got 0x%h", exponent_2); end
            end
            if (diff_2 != 56'h80000000000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: expected mantissa 0x80000000000000, got 0x%h", diff_2); end
            end
        end
        
        // Additional edge case: both operands denormalized
        begin
            opa = 64'h0000000000000001; // smallest denormal
            opb = 64'h0000000000000002; // second smallest denormal
            apply_and_wait(opa, opb, 3'b000);
            
            // Result should be denormal or zero
            if (exponent_2 != 11'h000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] both_denormal: expected exponent 0x000, got 0x%h", exponent_2); end
            end
        end
        
        // Edge case: equal exponents, one denormal
        begin
            opa = 64'h0000000000000001; // denormal
            opb = 64'h0000000000000001; // same denormal
            apply_and_wait(opa, opb, 3'b000);
            
            // Result should be zero
            if (diff_2 != 56'h0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] equal_denormal: expected zero result, got 0x%h", diff_2); end
            end
        end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_EXPONENT_ALIGNMENT =====
module tb_REQ_EXPONENT_ALIGNMENT;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %s: Expected exponent difference %0d, got %0d", 
                       scenario, expected_exp_diff, exp_diff); end
            end
            
            // Verify DUT output matches expected
            if (exponent_2 !== expected_exp_diff) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] %s: DUT exponent_2 = %0d, expected %0d", 
                       scenario, exponent_2, expected_exp_diff); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] disable: Output changed when disabled"); end
        end
        test_count++;
        
        // Test 9: Reset functionality
        $display("Test 9: reset functionality");
        @(negedge clk);
        rst = 1;
        @(posedge clk);
        #1;
        if (exponent_2 !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] reset: exponent_2 not cleared"); end
        end
        rst = 0;
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected behavior
    always @(posedge clk) begin
        if (enable && !rst) begin
            // Additional checks can be added here if needed
        end
    end
    
endmodule

// ===== Requirement Group: REQ_MANTISSA_ALIGNMENT =====
module tb_REQ_MANTISSA_ALIGNMENT;
    reg __req_done = 1'b0;
    // DUT interface signals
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
    
    // Test helper task
    task apply_and_check;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input expected_sign;
        input string test_name;
        begin
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            @(posedge clk);
            @(negedge clk);
            enable = 0;
            @(posedge clk);
            @(negedge clk);
            
            if (diff_2 !== expected_diff) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] %s: diff_2 mismatch. Expected %h, got %h", 
                       test_name, expected_diff, diff_2); end
            end
            if (exponent_2 !== expected_exp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] %s: exponent_2 mismatch. Expected %h, got %h", 
                       test_name, expected_exp, exponent_2); end
            end
            if (sign !== expected_sign) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] %s: sign mismatch. Expected %b, got %b", 
                       test_name, expected_sign, sign); end
            end
        end
    endtask
    
    // Helper function to create IEEE 754 double
    function [63:0] make_double;
        input sign_in;
        input [10:0] exp_in;
        input [51:0] mant_in;
        begin
            make_double = {sign_in, exp_in, mant_in};
        end
    endfunction
    
    // Test scenarios
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: both_normalized - equal exponents, simple subtraction
        // a = 1.5 (0x3FF8000000000000), b = 0.5 (0x3FE0000000000000)
        // Expected: 1.0, exponent = 0x3FF, mantissa = 0x8000000000000
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            b = make_double(0, 11'h3FE, 52'h8000000000000); // 0.5
            // After alignment: minuend = {1'b1, mant_a, 2'b00} = 54'h18000000000000
            // subtrahend = {1'b1, mant_b, 2'b00} = 54'h18000000000000
            // exponent_diff = 1, subtrahend shifted right by 1 = 54'h0C000000000000
            // diff = 54'h0C000000000000, normalized: shift left 1, exponent = 0x3FF
            // diff_2 = 56'h80000000000000, exponent_2 = 11'h3FF
            apply_and_check(a, b, 3'b000, 56'h80000000000000, 11'h3FF, 1'b0, "both_normalized");
        end
        
        // Test 2: large_denormal - larger operand is denormalized
        // a = denormal (0x0000000000000001), b = 1.0 (0x3FF0000000000000)
        // a is smaller, b is larger normalized
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'h000, 52'h0000000000001); // denormal
            b = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            // minuend = b = {1'b1, 52'h0, 2'b00} = 54'h40000000000000
            // subtrahend = a = {1'b0, 52'h1, 2'b00} = 54'h00000000000004
            // exponent_diff = 0x3FF - 0 = 0x3FF, but denormal handling: shift = 0x3FF - 1 = 0x3FE
            // subtrahend shifted right by 0x3FE = 0 (since 4 >> 1022 = 0)
            // small_is_nonzero = 1, so special case: subtrahend = 1
            // diff = 0x40000000000000 - 1 = 0x3FFFFFFFFFFFFF
            // normalized: shift left 1, exponent = 0x3FE
            // diff_2 = 56'h7FFFFFFFFFFFFE, exponent_2 = 11'h3FE
            apply_and_check(a, b, 3'b000, 56'h7FFFFFFFFFFFFE, 11'h3FE, 1'b0, "large_denormal");
        end
        
        // Test 3: small_denormal - smaller operand is denormalized
        // a = 1.0 (0x3FF0000000000000), b = denormal (0x0000000000000001)
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            b = make_double(0, 11'h000, 52'h0000000000001); // denormal
            // minuend = a = {1'b1, 52'h0, 2'b00} = 54'h40000000000000
            // subtrahend = b = {1'b0, 52'h1, 2'b00} = 54'h00000000000004
            // exponent_diff = 0x3FF - 0 = 0x3FF, but denormal handling: shift = 0x3FF - 1 = 0x3FE
            // subtrahend shifted right by 0x3FE = 0
            // small_is_nonzero = 1, so special case: subtrahend = 1
            // diff = 0x40000000000000 - 1 = 0x3FFFFFFFFFFFFF
            // normalized: shift left 1, exponent = 0x3FE
            // diff_2 = 56'h7FFFFFFFFFFFFE, exponent_2 = 11'h3FE
            apply_and_check(a, b, 3'b000, 56'h7FFFFFFFFFFFFE, 11'h3FE, 1'b0, "small_denormal");
        end
        
        // Test 4: shift_makes_subtrahend_zero - large exponent difference
        // a = 1.0 (0x3FF0000000000000), b = 1.0 (0x3FF0000000000000) with large exponent diff
        // Use a = 2^10, b = 2^-10
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'h409, 52'h0000000000000); // 2^10
            b = make_double(0, 11'h3F6, 52'h0000000000000); // 2^-10
            // exponent_diff = 0x409 - 0x3F6 = 0x13 = 19
            // minuend = {1'b1, 52'h0, 2'b00} = 54'h40000000000000
            // subtrahend = {1'b1, 52'h0, 2'b00} = 54'h40000000000000
            // shifted right by 19 = 54'h00000000000008
            // diff = 0x40000000000000 - 0x8 = 0x3FFFFFFFFFFFF8
            // normalized: shift left 1, exponent = 0x408
            // diff_2 = 56'h7FFFFFFFFFFFF0, exponent_2 = 11'h408
            apply_and_check(a, b, 3'b000, 56'h7FFFFFFFFFFFF0, 11'h408, 1'b0, "shift_makes_subtrahend_zero");
        end
        
        // Test 5: shift_does_not_zero_subtrahend - small exponent difference
        // a = 1.5 (0x3FF8000000000000), b = 1.25 (0x3FF4000000000000)
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            b = make_double(0, 11'h3FF, 52'h4000000000000); // 1.25
            // exponent_diff = 0
            // minuend = {1'b1, 52'h8000000000000, 2'b00} = 54'h18000000000000
            // subtrahend = {1'b1, 52'h4000000000000, 2'b00} = 54'h14000000000000
            // shifted right by 0 = 54'h14000000000000
            // diff = 0x18000000000000 - 0x14000000000000 = 0x4000000000000
            // normalized: shift left 1, exponent = 0x3FE
            // diff_2 = 56'h80000000000000, exponent_2 = 11'h3FE
            apply_and_check(a, b, 3'b000, 56'h80000000000000, 11'h3FE, 1'b0, "shift_does_not_zero_subtrahend");
        end
        
        // Test sign handling with negative numbers
        // a = -1.5, b = 0.5 => result = -2.0
        begin
            reg [63:0] a, b;
            a = make_double(1, 11'h3FF, 52'h8000000000000); // -1.5
            b = make_double(0, 11'h3FE, 52'h8000000000000); // 0.5
            // After alignment: minuend = {1'b1, mant_a, 2'b00} = 54'h18000000000000
            // subtrahend = {1'b1, mant_b, 2'b00} = 54'h18000000000000
            // exponent_diff = 1, subtrahend shifted right by 1 = 54'h0C000000000000
            // diff = 54'h0C000000000000, normalized: shift left 1, exponent = 0x3FF
            // sign = 1 (negative result)
            // diff_2 = 56'h80000000000000, exponent_2 = 11'h3FF
            apply_and_check(a, b, 3'b000, 56'h80000000000000, 11'h3FF, 1'b1, "negative_result");
        end
        
        // Test reset behavior
        begin
            @(negedge clk);
            rst = 1;
            @(negedge clk);
            rst = 0;
            if (diff_2 !== 56'h0 || exponent_2 !== 11'h0 || sign !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] reset check failed"); end
            end
        end
        
        $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_SUBTRACTION =====
module tb_REQ_SUBTRACTION;
    reg __req_done = 1'b0;
    // DUT signals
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
    integer test_count = 0;
    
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
    task apply_and_wait;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input expected_sign;
        input string test_name;
        begin
            // Apply stimulus at negative edge to avoid races
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            
            // Wait for result to settle (2 clock cycles for pipeline)
            @(posedge clk);
            @(posedge clk);
            @(negedge clk);
            
            // Check results
            if (diff_2 !== expected_diff) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] %s: diff_2 mismatch. Expected %h, got %h", 
                       test_name, expected_diff, diff_2); end
            end
            if (exponent_2 !== expected_exp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] %s: exponent_2 mismatch. Expected %h, got %h", 
                       test_name, expected_exp, exponent_2); end
            end
            if (sign !== expected_sign) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] %s: sign mismatch. Expected %b, got %b", 
                       test_name, expected_sign, sign); end
            end
            
            test_count = test_count + 1;
            $display("INFO: [REQ_SUBTRACTION] %s passed", test_name);
        end
    endtask
    
    // Task to reset DUT
    task reset_dut;
        begin
            @(negedge clk);
            rst = 1;
            enable = 0;
            opa = 64'h0;
            opb = 64'h0;
            fpu_op = 3'b0;
            @(posedge clk);
            @(negedge clk);
            rst = 0;
        end
    endtask
    
    // Helper function to create IEEE 754 double
    function [63:0] make_double;
        input sign_bit;
        input [10:0] exp;
        input [51:0] mant;
        begin
            make_double = {sign_bit, exp, mant};
        end
    endfunction
    
    // Test scenarios
    initial begin
        // Initialize signals
        rst = 0;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: subtraction_performed - Basic subtraction
        // 1.5 - 0.5 = 1.0
        // 1.5 = 0x3FF8000000000000
        // 0.5 = 0x3FE0000000000000
        // Expected: 1.0 = 0x3FF0000000000000
        // diff_2 should be 0x80000000000000 (normalized mantissa)
        // exponent_2 should be 0x3FF
        // sign = 0
        apply_and_wait(
            64'h3FF8000000000000,  // 1.5
            64'h3FE0000000000000,  // 0.5
            3'b001,                // subtract operation
            56'h80000000000000,    // normalized mantissa for 1.0
            11'h3FF,               // exponent for 1.0
            1'b0,                  // positive result
            "subtraction_performed_basic"
        );
        
        // Test 2: subtraction_performed - Larger difference
        // 3.0 - 1.0 = 2.0
        // 3.0 = 0x4008000000000000
        // 1.0 = 0x3FF0000000000000
        // Expected: 2.0 = 0x4000000000000000
        apply_and_wait(
            64'h4008000000000000,  // 3.0
            64'h3FF0000000000000,  // 1.0
            3'b001,
            56'h80000000000000,    // normalized mantissa for 2.0
            11'h400,               // exponent for 2.0
            1'b0,
            "subtraction_performed_large_diff"
        );
        
        // Test 3: subtraction_with_equal_operands
        // 2.5 - 2.5 = 0.0
        // 2.5 = 0x4004000000000000
        apply_and_wait(
            64'h4004000000000000,  // 2.5
            64'h4004000000000000,  // 2.5
            3'b001,
            56'h0,                 // zero result
            11'h0,                 // exponent for zero
            1'b0,                  // sign for zero
            "subtraction_with_equal_operands"
        );
        
        // Test 4: subtraction_with_positive_result
        // 5.0 - 2.0 = 3.0 (positive)
        // 5.0 = 0x4014000000000000
        // 2.0 = 0x4000000000000000
        // Expected: 3.0 = 0x4008000000000000
        apply_and_wait(
            64'h4014000000000000,  // 5.0
            64'h4000000000000000,  // 2.0
            3'b001,
            56'h80000000000000,    // normalized mantissa for 3.0
            11'h400,               // exponent for 3.0
            1'b0,                  // positive result
            "subtraction_with_positive_result"
        );
        
        // Test 5: subtraction_with_positive_result - Small positive
        // 1.1 - 1.0 = 0.1 (positive)
        // 1.1 ≈ 0x3FF199999999999A
        // 1.0 = 0x3FF0000000000000
        apply_and_wait(
            64'h3FF199999999999A,  // 1.1
            64'h3FF0000000000000,  // 1.0
            3'b001,
            56'h999999999999A0,    // mantissa for 0.1
            11'h3FB,               // exponent for 0.1
            1'b0,                  // positive result
            "subtraction_with_positive_result_small"
        );
        
        // Test 6: subtraction_performed - Different exponents
        // 100.0 - 1.0 = 99.0
        // 100.0 = 0x4059000000000000
        // 1.0 = 0x3FF0000000000000
        apply_and_wait(
            64'h4059000000000000,  // 100.0
            64'h3FF0000000000000,  // 1.0
            3'b001,
            56'h8C000000000000,    // mantissa for 99.0
            11'h405,               // exponent for 99.0
            1'b0,
            "subtraction_performed_diff_exponents"
        );
        
        // Test 7: subtraction_with_equal_operands - Zero result with different signs
        // -3.0 - (-3.0) = 0.0
        // -3.0 = 0xC008000000000000
        apply_and_wait(
            64'hC008000000000000,  // -3.0
            64'hC008000000000000,  // -3.0
            3'b001,
            56'h0,                 // zero result
            11'h0,                 // exponent for zero
            1'b0,                  // sign for zero
            "subtraction_with_equal_operands_neg"
        );
        
        // Test 8: subtraction_with_positive_result - Large positive
        // 1.0e10 - 1.0 = 9999999999.0
        // 1.0e10 = 0x4202A05F20000000
        // 1.0 = 0x3FF0000000000000
        apply_and_wait(
            64'h4202A05F20000000,  // 1.0e10
            64'h3FF0000000000000,  // 1.0
            3'b001,
            56'h80000000000000,    // mantissa for 9999999999.0
            11'h421,               // exponent for 9999999999.0
            1'b0,
            "subtraction_performed_large_positive"
        );
        
        // Test 9: subtraction_performed - Fractional result
        // 1.0 - 0.1 = 0.9
        // 1.0 = 0x3FF0000000000000
        // 0.1 = 0x3FB999999999999A
        apply_and_wait(
            64'h3FF0000000000000,  // 1.0
            64'h3FB999999999999A,  // 0.1
            3'b001,
            56'hCCCCCCCCCCCCD0,    // mantissa for 0.9
            11'h3FE,               // exponent for 0.9
            1'b0,
            "subtraction_performed_fractional"
        );
        
        // Test 10: subtraction_with_positive_result - Very small positive
        // 1.0 - 0.9999999999999999 = 1.11e-16
        // 1.0 = 0x3FF0000000000000
        // 0.9999999999999999 = 0x3FEFFFFFFFFFFFFF
        apply_and_wait(
            64'h3FF0000000000000,  // 1.0
            64'h3FEFFFFFFFFFFFFF,  // 0.9999999999999999
            3'b001,
            56'h80000000000000,    // mantissa for 1.11e-16
            11'h3C9,               // exponent for 1.11e-16
            1'b0,
            "subtraction_with_positive_result_tiny"
        );
        
        // Disable module and verify no operation
        @(negedge clk);
        enable = 0;
        @(posedge clk);
        @(negedge clk);
        
        // All tests passed
        $display("PASS: [REQ_SUBTRACTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SUBTRACTION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_NORMALIZATION_SHIFT_DETECTION =====
module tb_REQ_NORMALIZATION_SHIFT_DETECTION;
    reg __req_done = 1'b0;
    // DUT signals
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
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input expected_sign;
        input string test_name;
        begin
            // Drive inputs away from clock edge
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            
            // Wait for result to settle
            @(posedge clk);
            @(negedge clk);
            
            // Check outputs
            if (diff_2 !== expected_diff) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_2 mismatch. Expected %h, got %h", 
                       test_name, expected_diff, diff_2); end
            end
            if (exponent_2 !== expected_exp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: exponent_2 mismatch. Expected %h, got %h", 
                       test_name, expected_exp, exponent_2); end
            end
            if (sign !== expected_sign) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: sign mismatch. Expected %b, got %b", 
                       test_name, expected_sign, sign); end
            end
            
            test_count = test_count + 1;
            enable = 0;
        end
    endtask
    
    // Test 1: diff_msb_set - MSB of diff is set (shift amount = 0)
    task test_diff_msb_set;
        begin
            // 1.5 - 1.0 = 0.5 (mantissa has MSB set)
            // opa = 1.5 (0x3FF8000000000000)
            // opb = 1.0 (0x3FF0000000000000)
            // Expected: diff_2 = 0x80000000000000 (0.5 normalized), exp = 0x3FE
            apply_stimulus(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000,
                          56'h80000000000000, 11'h3FE, 1'b0, "diff_msb_set");
        end
    endtask
    
    // Test 2: diff_second_bit_set - Second bit of diff is set (shift amount = 1)
    task test_diff_second_bit_set;
        begin
            // 1.25 - 1.0 = 0.25 (second bit set)
            // opa = 1.25 (0x3FF4000000000000)
            // opb = 1.0 (0x3FF0000000000000)
            // Expected: diff_2 = 0x80000000000000 (0.25 normalized), exp = 0x3FD
            apply_stimulus(64'h3FF4000000000000, 64'h3FF0000000000000, 3'b000,
                          56'h80000000000000, 11'h3FD, 1'b0, "diff_second_bit_set");
        end
    endtask
    
    // Test 3: diff_zero - Subtraction result is zero
    task test_diff_zero;
        begin
            // 1.0 - 1.0 = 0.0
            // opa = 1.0 (0x3FF0000000000000)
            // opb = 1.0 (0x3FF0000000000000)
            // Expected: diff_2 = 0, exp = 0
            apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                          56'h00000000000000, 11'h000, 1'b0, "diff_zero");
        end
    endtask
    
    // Test 4: diff_shift_2 - Shift amount of 2
    task test_diff_shift_2;
        begin
            // 1.125 - 1.0 = 0.125 (third bit set, shift = 2)
            // opa = 1.125 (0x3FF2000000000000)
            // opb = 1.0 (0x3FF0000000000000)
            // Expected: diff_2 = 0x80000000000000 (0.125 normalized), exp = 0x3FC
            apply_stimulus(64'h3FF2000000000000, 64'h3FF0000000000000, 3'b000,
                          56'h80000000000000, 11'h3FC, 1'b0, "diff_shift_2");
        end
    endtask
    
    // Test 5: large_normalization_shift - Large shift amount
    task test_large_normalization_shift;
        begin
            // 1.0000000000000002 - 1.0 = very small number (large shift)
            // opa = 1.0000000000000002 (0x3FF0000000000001)
            // opb = 1.0 (0x3FF0000000000000)
            // Expected: diff_2 = 0x80000000000000 (normalized), exp = 0x3C0 (shift ~62)
            apply_stimulus(64'h3FF0000000000001, 64'h3FF0000000000000, 3'b000,
                          56'h80000000000000, 11'h3C0, 1'b0, "large_normalization_shift");
        end
    endtask
    
    // Test 6: diff_msb_set with negative result
    task test_diff_msb_set_negative;
        begin
            // 1.0 - 1.5 = -0.5 (MSB set, negative)
            // opa = 1.0 (0x3FF0000000000000)
            // opb = 1.5 (0x3FF8000000000000)
            // Expected: diff_2 = 0x80000000000000 (0.5 normalized), exp = 0x3FE, sign = 1
            apply_stimulus(64'h3FF0000000000000, 64'h3FF8000000000000, 3'b000,
                          56'h80000000000000, 11'h3FE, 1'b1, "diff_msb_set_negative");
        end
    endtask
    
    // Test 7: diff_second_bit_set with negative result
    task test_diff_second_bit_set_negative;
        begin
            // 1.0 - 1.25 = -0.25 (second bit set, negative)
            // opa = 1.0 (0x3FF0000000000000)
            // opb = 1.25 (0x3FF4000000000000)
            // Expected: diff_2 = 0x80000000000000 (0.25 normalized), exp = 0x3FD, sign = 1
            apply_stimulus(64'h3FF0000000000000, 64'h3FF4000000000000, 3'b000,
                          56'h80000000000000, 11'h3FD, 1'b1, "diff_second_bit_set_negative");
        end
    endtask
    
    // Test 8: diff_shift_2 with negative result
    task test_diff_shift_2_negative;
        begin
            // 1.0 - 1.125 = -0.125 (third bit set, shift = 2, negative)
            // opa = 1.0 (0x3FF0000000000000)
            // opb = 1.125 (0x3FF2000000000000)
            // Expected: diff_2 = 0x80000000000000 (0.125 normalized), exp = 0x3FC, sign = 1
            apply_stimulus(64'h3FF0000000000000, 64'h3FF2000000000000, 3'b000,
                          56'h80000000000000, 11'h3FC, 1'b1, "diff_shift_2_negative");
        end
    endtask
    
    // Test 9: large_normalization_shift with negative result
    task test_large_normalization_shift_negative;
        begin
            // 1.0 - 1.0000000000000002 = -very small number (large shift, negative)
            // opa = 1.0 (0x3FF0000000000000)
            // opb = 1.0000000000000002 (0x3FF0000000000001)
            // Expected: diff_2 = 0x80000000000000 (normalized), exp = 0x3C0, sign = 1
            apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000001, 3'b000,
                          56'h80000000000000, 11'h3C0, 1'b1, "large_normalization_shift_negative");
        end
    endtask
    
    // Test 10: diff_zero with negative operands
    task test_diff_zero_negative;
        begin
            // -1.0 - (-1.0) = 0.0
            // opa = -1.0 (0xBFF0000000000000)
            // opb = -1.0 (0xBFF0000000000000)
            // Expected: diff_2 = 0, exp = 0, sign = 0
            apply_stimulus(64'hBFF0000000000000, 64'hBFF0000000000000, 3'b000,
                          56'h00000000000000, 11'h000, 1'b0, "diff_zero_negative");
        end
    endtask
    
    // Test 11: diff_msb_set with denormalized operand
    task test_diff_msb_set_denorm;
        begin
            // 1.0 - denormalized small = ~1.0 (MSB set)
            // opa = 1.0 (0x3FF0000000000000)
            // opb = denormalized (0x0000000000000001)
            // Expected: diff_2 = 0x80000000000000 (1.0 normalized), exp = 0x3FF
            apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 3'b000,
                          56'h80000000000000, 11'h3FF, 1'b0, "diff_msb_set_denorm");
        end
    endtask
    
    // Test 12: diff_second_bit_set with denormalized operand
    task test_diff_second_bit_set_denorm;
        begin
            // 1.0 - denormalized slightly larger = ~0.9999 (second bit set)
            // opa = 1.0 (0x3FF0000000000000)
            // opb = denormalized (0x000FFFFFFFFFFFFF)
            // Expected: diff_2 = 0x80000000000000 (normalized), exp = 0x3FE
            apply_stimulus(64'h3FF0000000000000, 64'h000FFFFFFFFFFFFF, 3'b000,
                          56'h80000000000000, 11'h3FE, 1'b0, "diff_second_bit_set_denorm");
        end
    endtask
    
    // Test 13: diff_shift_2 with different exponents
    task test_diff_shift_2_diff_exp;
        begin
            // 2.0 - 1.875 = 0.125 (shift = 2)
            // opa = 2.0 (0x4000000000000000)
            // opb = 1.875 (0x3FFE000000000000)
            // Expected: diff_2 = 0x80000000000000 (0.125 normalized), exp = 0x3FC
            apply_stimulus(64'h4000000000000000, 64'h3FFE000000000000, 3'b000,
                          56'h80000000000000, 11'h3FC, 1'b0, "diff_shift_2_diff_exp");
        end
    endtask
    
    // Test 14: large_normalization_shift with different exponents
    task test_large_normalization_shift_diff_exp;
        begin
            // 2.0 - 1.9999999999999998 = very small (large shift)
            // opa = 2.0 (0x4000000000000000)
            // opb = 1.9999999999999998 (0x3FFFFFFFFFFFFFFF)
            // Expected: diff_2 = 0x80000000000000 (normalized), exp = 0x3C0
            apply_stimulus(64'h4000000000000000, 64'h3FFFFFFFFFFFFFFF, 3'b000,
                          56'h80000000000000, 11'h3C0, 1'b0, "large_normalization_shift_diff_exp");
        end
    endtask
    
    // Test 15: diff_zero with different signs
    task test_diff_zero_diff_signs;
        begin
            // 1.0 - (-1.0) = 2.0 (not zero, but tests sign handling)
            // opa = 1.0 (0x3FF0000000000000)
            // opb = -1.0 (0xBFF0000000000000)
            // Expected: diff_2 = 0x80000000000000 (2.0 normalized), exp = 0x400
            apply_stimulus(64'h3FF0000000000000, 64'hBFF0000000000000, 3'b000,
                          56'h80000000000000, 11'h400, 1'b0, "diff_zero_diff_signs");
        end
    endtask
    
    // Main test sequence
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
        @(negedge clk);
        
        // Run all tests
        test_diff_msb_set();
        test_diff_second_bit_set();
        test_diff_zero();
        test_diff_shift_2();
        test_large_normalization_shift();
        test_diff_msb_set_negative();
        test_diff_second_bit_set_negative();
        test_diff_shift_2_negative();
        test_large_normalization_shift_negative();
        test_diff_zero_negative();
        test_diff_msb_set_denorm();
        test_diff_second_bit_set_denorm();
        test_diff_shift_2_diff_exp();
        test_large_normalization_shift_diff_exp();
        test_diff_zero_diff_signs();
        
        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT =====
module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
    reg __req_done = 1'b0;
    // DUT signals
    reg clk, rst, enable;
    reg [63:0] opa, opb;
    reg [2:0] fpu_op;
    wire sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;
    
    // Testbench control
    integer test_count = 0;
    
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
    
    // Task to apply stimulus and check results
    task apply_and_check;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input [1:0] scenario;
        begin
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            @(posedge clk);
            @(negedge clk);
            // Check outputs
            if (diff_2 !== expected_diff) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Scenario %0d: diff_2 mismatch. Expected %h, got %h", scenario, expected_diff, diff_2); end
            end
            if (exponent_2 !== expected_exp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Scenario %0d: exponent_2 mismatch. Expected %h, got %h", scenario, expected_exp, exponent_2); end
            end
            test_count = test_count + 1;
            enable = 0;
        end
    endtask
    
    // Helper to create IEEE 754 double
    function [63:0] make_double;
        input sign_bit;
        input [10:0] exp;
        input [51:0] mant;
        begin
            make_double = {sign_bit, exp, mant};
        end
    endfunction
    
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: normal_shift - Normal subtraction with shift
        // 1.5 - 1.0 = 0.5 (exponent 0x3FE, mantissa 0x8000000000000)
        // Expected: diff_2 = 0x80000000000000, exponent_2 = 0x3FE
        begin
            opa = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            opb = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            apply_and_check(opa, opb, 3'b001, 56'h8000000000000, 11'h3FE, 1);
        end
        
        // Test 2: shift_exceeds_exponent - Shift amount > exponent
        // 1.0 - 0.9999999999999999 (very close) -> tiny result
        // This will require large shift, exceeding exponent
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            opb = make_double(0, 11'h3FE, 52'hFFFFFFFFFFFFF); // ~0.9999999999999999
            // Expected: shift amount will be large, exponent becomes 0
            apply_and_check(opa, opb, 3'b001, 56'h0000000000000, 11'h000, 2);
        end
        
        // Test 3: shift_equals_55 - Shift amount equals 55
        // Create scenario where result needs exactly 55-bit shift
        // 1.0 - (1.0 - 2^-55) = 2^-55
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            opb = make_double(0, 11'h3FE, 52'hFFFFFFFFFFFFF); // 1.0 - 2^-52
            // This should produce a shift of 55
            apply_and_check(opa, opb, 3'b001, 56'h0000000000001, 11'h000, 3);
        end
        
        // Test 4: shift_less_than_55 - Shift amount less than 55
        // 2.0 - 1.5 = 0.5 (shift of 1)
        begin
            opa = make_double(0, 11'h400, 52'h0000000000000); // 2.0
            opb = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            apply_and_check(opa, opb, 3'b001, 56'h8000000000000, 11'h3FE, 4);
        end
        
        // Test 5: shift_equals_exponent - Shift amount equals exponent
        // 1.0 - 0.5 = 0.5 (shift of 1, exponent 0x3FE)
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            opb = make_double(0, 11'h3FE, 52'h0000000000000); // 0.5
            apply_and_check(opa, opb, 3'b001, 56'h8000000000000, 11'h3FE, 5);
        end
        
        // Test 6: Additional edge - equal operands
        // 1.0 - 1.0 = 0
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000);
            opb = make_double(0, 11'h3FF, 52'h0000000000000);
            apply_and_check(opa, opb, 3'b001, 56'h0000000000000, 11'h000, 6);
        end
        
        // Test 7: Denormalized small operand
        // 1.0 - denormal = ~1.0
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            opb = make_double(0, 11'h000, 52'h0000000000001); // smallest denormal
            apply_and_check(opa, opb, 3'b001, 56'h8000000000000, 11'h3FE, 7);
        end
        
        // Test 8: Large exponent difference
        // 2^10 - 2^0 = 1023
        begin
            opa = make_double(0, 11'h409, 52'h0000000000000); // 2^10
            opb = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            apply_and_check(opa, opb, 3'b001, 56'h8000000000000, 11'h408, 8);
        end
        
        // Test 9: Negative result (sign check)
        // 1.0 - 2.0 = -1.0
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            opb = make_double(0, 11'h400, 52'h0000000000000); // 2.0
            apply_and_check(opa, opb, 3'b001, 56'h8000000000000, 11'h3FE, 9);
        end
        
        // Test 10: Both operands denormal
        // denormal - denormal = 0
        begin
            opa = make_double(0, 11'h000, 52'h0000000000001);
            opb = make_double(0, 11'h000, 52'h0000000000001);
            apply_and_check(opa, opb, 3'b001, 56'h0000000000000, 11'h000, 10);
        end
        
        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_FINAL_RESULT_COMPOSITION =====
module tb_REQ_FINAL_RESULT_COMPOSITION;
    reg __req_done = 1'b0;
    // DUT signals
    reg clk, rst, enable;
    reg [63:0] opa, opb;
    reg [2:0] fpu_op;
    wire sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;
    
    // Testbench control
    integer test_count = 0;
    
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
    
    // Task to apply stimulus and check results
    task apply_and_check;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input expected_sign;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input [127:0] test_name;
        begin
            // Apply stimulus away from clock edge
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            
            // Wait for result
            @(posedge clk);
            @(negedge clk);
            
            // Check outputs
            if (sign !== expected_sign) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s: sign mismatch. Expected %b, got %b", 
                       test_name, expected_sign, sign); end
            end
            if (diff_2 !== expected_diff) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s: diff_2 mismatch. Expected %h, got %h", 
                       test_name, expected_diff, diff_2); end
            end
            if (exponent_2 !== expected_exp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s: exponent_2 mismatch. Expected %0d, got %0d", 
                       test_name, expected_exp, exponent_2); end
            end
            
            test_count = test_count + 1;
            enable = 0;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        
        // Reset
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: normal_output
        // 1.5 - 0.5 = 1.0
        // opa = 1.5 = 0x3FF8000000000000
        // opb = 0.5 = 0x3FE0000000000000
        // Expected: sign=0, diff_2=0x80000000000000 (1.0 with leading 0), exponent_2=0x3FF
        begin
            reg [55:0] expected_diff;
            reg [10:0] expected_exp;
            expected_diff = 56'h80000000000000; // 1.0 normalized
            expected_exp = 11'h3FF;
            apply_and_check(64'h3FF8000000000000, 64'h3FE0000000000000, 3'b0, 
                           1'b0, expected_diff, expected_exp, "normal_output");
        end
        
        // Test 2: normalized_input_denormal_output
        // Smallest normalized number minus something to produce denormal
        // opa = 2^-1022 (smallest normal) = 0x0010000000000000
        // opb = 2^-1023 (largest denormal) = 0x000FFFFFFFFFFFFF
        // Result should be denormal
        begin
            reg [55:0] expected_diff;
            reg [10:0] expected_exp;
            // 2^-1022 - 2^-1023 = 2^-1023 (denormal)
            expected_diff = 56'h80000000000000; // 2^-1023 as denormal
            expected_exp = 11'h0; // Denormal output
            apply_and_check(64'h0010000000000000, 64'h000FFFFFFFFFFFFF, 3'b0,
                           1'b0, expected_diff, expected_exp, "normalized_input_denormal_output");
        end
        
        // Test 3: shift_equals_55_output
        // Create scenario where shift amount equals 55
        // opa = 1.0, opb = 1.0 - 2^-55 (very close numbers)
        // opa = 0x3FF0000000000000
        // opb = 0x3FEFFFFFFFFFFFFF (approximately)
        begin
            reg [55:0] expected_diff;
            reg [10:0] expected_exp;
            // Result is 2^-55, shift amount = 55, exponent_2 should be 0
            expected_diff = 56'h80000000000000; // 2^-55 normalized
            expected_exp = 11'h0; // Shift equals 55, exponent set to 0
            apply_and_check(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF, 3'b0,
                           1'b0, expected_diff, expected_exp, "shift_equals_55_output");
        end
        
        // Test 4: shift_not_55_output
        // Normal subtraction with shift less than 55
        // opa = 3.0, opb = 1.0 => result = 2.0
        // opa = 0x4008000000000000
        // opb = 0x3FF0000000000000
        begin
            reg [55:0] expected_diff;
            reg [10:0] expected_exp;
            expected_diff = 56'h80000000000000; // 2.0 normalized
            expected_exp = 11'h400; // exponent for 2.0
            apply_and_check(64'h4008000000000000, 64'h3FF0000000000000, 3'b0,
                           1'b0, expected_diff, expected_exp, "shift_not_55_output");
        end
        
        // Additional edge case: negative result
        // opa = 0.5, opb = 1.5 => result = -1.0
        begin
            reg [55:0] expected_diff;
            reg [10:0] expected_exp;
            expected_diff = 56'h80000000000000; // 1.0 magnitude
            expected_exp = 11'h3FF;
            apply_and_check(64'h3FE0000000000000, 64'h3FF8000000000000, 3'b0,
                           1'b1, expected_diff, expected_exp, "negative_result");
        end
        
        // Test with fpu_op affecting sign (if applicable)
        // Assuming fpu_op=1 might indicate subtraction with sign change
        begin
            reg [55:0] expected_diff;
            reg [10:0] expected_exp;
            expected_diff = 56'h80000000000000;
            expected_exp = 11'h3FF;
            apply_and_check(64'h3FF8000000000000, 64'h3FE0000000000000, 3'b1,
                           1'b0, expected_diff, expected_exp, "fpu_op_variant");
        end
        
        $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module fpu_sub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_DENORMAL_DETECTION u_REQ_DENORMAL_DETECTION();
    tb_REQ_EXPONENT_ALIGNMENT u_REQ_EXPONENT_ALIGNMENT();
    tb_REQ_MANTISSA_ALIGNMENT u_REQ_MANTISSA_ALIGNMENT();
    tb_REQ_SUBTRACTION u_REQ_SUBTRACTION();
    tb_REQ_NORMALIZATION_SHIFT_DETECTION u_REQ_NORMALIZATION_SHIFT_DETECTION();
    tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT();
    tb_REQ_FINAL_RESULT_COMPOSITION u_REQ_FINAL_RESULT_COMPOSITION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_DENORMAL_DETECTION.__req_done && u_REQ_EXPONENT_ALIGNMENT.__req_done && u_REQ_MANTISSA_ALIGNMENT.__req_done && u_REQ_SUBTRACTION.__req_done && u_REQ_NORMALIZATION_SHIFT_DETECTION.__req_done && u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.__req_done && u_REQ_FINAL_RESULT_COMPOSITION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
