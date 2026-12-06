`timescale 1ns/1ps

module tb_REQ_DENORMAL_DETECTION;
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
    
    // Test control
    integer test_count = 0;
    
    // Task to apply stimulus and wait for result
    task apply_stimulus;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        begin
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            @(posedge clk);
            @(negedge clk);
            enable = 0;
        end
    endtask
    
    // Task to check denormal detection for specific scenario
    task check_denormal_detection;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input expected_small_denorm;
        input expected_large_denorm;
        input expected_large_norm_small_denorm;
        input expected_small_nonzero;
        input [10:0] expected_exponent;
        input [55:0] expected_diff;
        input expected_sign;
        input string scenario_name;
        begin
            // Extract exponent fields
            reg [10:0] exp_a, exp_b;
            reg [51:0] man_a, man_b;
            reg small_denorm, large_denorm, large_norm_small_denorm, small_nonzero;
            reg a_gt_b;
            
            exp_a = a[62:52];
            exp_b = b[62:52];
            man_a = a[51:0];
            man_b = b[51:0];
            
            // Determine which operand has larger exponent
            if (exp_a > exp_b) begin
                a_gt_b = 1;
                small_denorm = (exp_b == 0);
                large_denorm = (exp_a == 0);
                large_norm_small_denorm = (exp_a != 0) && (exp_b == 0);
                small_nonzero = (exp_b > 0) || (man_b != 0);
            end else if (exp_b > exp_a) begin
                a_gt_b = 0;
                small_denorm = (exp_a == 0);
                large_denorm = (exp_b == 0);
                large_norm_small_denorm = (exp_b != 0) && (exp_a == 0);
                small_nonzero = (exp_a > 0) || (man_a != 0);
            end else begin
                // Equal exponents - compare mantissas
                if (man_a >= man_b) begin
                    a_gt_b = 1;
                    small_denorm = (exp_b == 0);
                    large_denorm = (exp_a == 0);
                    large_norm_small_denorm = (exp_a != 0) && (exp_b == 0);
                    small_nonzero = (exp_b > 0) || (man_b != 0);
                end else begin
                    a_gt_b = 0;
                    small_denorm = (exp_a == 0);
                    large_denorm = (exp_b == 0);
                    large_norm_small_denorm = (exp_b != 0) && (exp_a == 0);
                    small_nonzero = (exp_a > 0) || (man_a != 0);
                end
            end
            
            // Apply stimulus
            apply_stimulus(a, b, op);
            
            // Check outputs
            if (small_denorm != expected_small_denorm) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: small_denorm mismatch (expected %0d, got %0d)", 
                       scenario_name, expected_small_denorm, small_denorm);
            end
            
            if (large_denorm != expected_large_denorm) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: large_denorm mismatch (expected %0d, got %0d)", 
                       scenario_name, expected_large_denorm, large_denorm);
            end
            
            if (large_norm_small_denorm != expected_large_norm_small_denorm) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: large_norm_small_denorm mismatch (expected %0d, got %0d)", 
                       scenario_name, expected_large_norm_small_denorm, large_norm_small_denorm);
            end
            
            if (small_nonzero != expected_small_nonzero) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: small_nonzero mismatch (expected %0d, got %0d)", 
                       scenario_name, expected_small_nonzero, small_nonzero);
            end
            
            // Check exponent output (should be adjusted for normalization)
            if (exponent_2 !== expected_exponent) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: exponent mismatch (expected %0d, got %0d)", 
                       scenario_name, expected_exponent, exponent_2);
            end
            
            // Check diff output
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: diff mismatch (expected %0h, got %0h)", 
                       scenario_name, expected_diff, diff_2);
            end
            
            // Check sign output
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: sign mismatch (expected %0d, got %0d)", 
                       scenario_name, expected_sign, sign);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        
        // Reset sequence
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: small_operand_denormal
        // opa = 1.0 (normal), opb = denormal (exp=0, man!=0)
        // opa = 0x3FF0000000000000 (1.0)
        // opb = 0x0000000000000001 (smallest denormal)
        check_denormal_detection(
            64'h3FF0000000000000,  // opa: 1.0
            64'h0000000000000001,  // opb: denormal
            3'b000,                // fpu_op
            1,                     // expected_small_denorm (opb has exp=0)
            0,                     // expected_large_denorm (opa has exp!=0)
            1,                     // expected_large_norm_small_denorm
            1,                     // expected_small_nonzero (mantissa != 0)
            11'h3FF,               // expected_exponent (after normalization)
            56'h00000000000001,    // expected_diff (1.0 - denormal ≈ 1.0)
            0,                     // expected_sign
            "small_operand_denormal"
        );
        
        // Test 2: large_operand_denormal
        // opa = denormal, opb = 1.0 (normal)
        check_denormal_detection(
            64'h0000000000000001,  // opa: denormal
            64'h3FF0000000000000,  // opb: 1.0
            3'b000,                // fpu_op
            1,                     // expected_small_denorm (opa has exp=0)
            0,                     // expected_large_denorm (opb has exp!=0)
            1,                     // expected_large_norm_small_denorm
            1,                     // expected_small_nonzero (mantissa != 0)
            11'h3FF,               // expected_exponent
            56'h00000000000001,    // expected_diff
            1,                     // expected_sign (negative result)
            "large_operand_denormal"
        );
        
        // Test 3: large_norm_small_denorm_case
        // Both operands denormal, larger exponent is denormal
        // opa = 0x0000000000000002 (denormal)
        // opb = 0x0000000000000001 (denormal)
        check_denormal_detection(
            64'h0000000000000002,  // opa: denormal
            64'h0000000000000001,  // opb: denormal
            3'b000,                // fpu_op
            1,                     // expected_small_denorm (both have exp=0)
            1,                     // expected_large_denorm (both have exp=0)
            0,                     // expected_large_norm_small_denorm (both denormal)
            1,                     // expected_small_nonzero (mantissa != 0)
            11'h000,               // expected_exponent (denormal result)
            56'h00000000000001,    // expected_diff (2-1=1)
            0,                     // expected_sign
            "large_norm_small_denorm_case"
        );
        
        // Test 4: small_operand_nonzero_by_exponent
        // opa = 1.0, opb = 0.5 (normal, nonzero by exponent)
        check_denormal_detection(
            64'h3FF0000000000000,  // opa: 1.0
            64'h3FE0000000000000,  // opb: 0.5
            3'b000,                // fpu_op
            0,                     // expected_small_denorm (both normal)
            0,                     // expected_large_denorm (both normal)
            0,                     // expected_large_norm_small_denorm
            1,                     // expected_small_nonzero (exp > 0)
            11'h3FE,               // expected_exponent (0.5)
            56'h00000000000001,    // expected_diff (1.0-0.5=0.5)
            0,                     // expected_sign
            "small_operand_nonzero_by_exponent"
        );
        
        // Test 5: small_operand_nonzero_by_mantissa
        // opa = 1.0, opb = denormal with nonzero mantissa
        check_denormal_detection(
            64'h3FF0000000000000,  // opa: 1.0
            64'h0000000000000001,  // opb: denormal with mantissa
            3'b000,                // fpu_op
            1,                     // expected_small_denorm
            0,                     // expected_large_denorm
            1,                     // expected_large_norm_small_denorm
            1,                     // expected_small_nonzero (mantissa != 0)
            11'h3FF,               // expected_exponent
            56'h00000000000001,    // expected_diff
            0,                     // expected_sign
            "small_operand_nonzero_by_mantissa"
        );
        
        // Test 6: small_operand_zero
        // opa = 1.0, opb = 0.0 (zero)
        check_denormal_detection(
            64'h3FF0000000000000,  // opa: 1.0
            64'h0000000000000000,  // opb: 0.0
            3'b000,                // fpu_op
            1,                     // expected_small_denorm (exp=0)
            0,                     // expected_large_denorm
            1,                     // expected_large_norm_small_denorm
            0,                     // expected_small_nonzero (zero)
            11'h3FF,               // expected_exponent
            56'h00000000000000,    // expected_diff (1.0-0.0=1.0)
            0,                     // expected_sign
            "small_operand_zero"
        );
        
        // All tests passed
        $display("PASS: [REQ_DENORMAL_DETECTION]");
        $finish;
    end
    
endmodule
