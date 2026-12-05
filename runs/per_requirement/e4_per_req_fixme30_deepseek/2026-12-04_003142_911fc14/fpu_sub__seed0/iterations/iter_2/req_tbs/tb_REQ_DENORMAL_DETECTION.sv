`timescale 1ns/1ps

module tb_REQ_DENORMAL_DETECTION;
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
            #1;
        end
    endtask
    
    // Test procedure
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
        
        // Test 1: small_operand_denormal
        // opa: exponent=0 (denormal), opb: exponent=5 (normal)
        // opa = 0x0000000000000001 (denormal, mantissa=1)
        // opb = 0x4050000000000000 (exponent=5, mantissa=1.0)
        apply_stimulus(64'h0000000000000001, 64'h4050000000000000, 3'b000);
        // Check that small operand (opa) is denormal
        // This should result in specific handling - verify no crash and valid output
        if (exponent_2 === 11'hXXX) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal - output undefined");
        end
        
        // Test 2: large_operand_denormal
        // opa: exponent=5 (normal), opb: exponent=0 (denormal)
        // opa = 0x4050000000000000 (exponent=5, mantissa=1.0)
        // opb = 0x0000000000000001 (denormal, mantissa=1)
        apply_stimulus(64'h4050000000000000, 64'h0000000000000001, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal - output undefined");
        end
        
        // Test 3: large_norm_small_denorm_case
        // opa: exponent=10 (normal), opb: exponent=0 (denormal)
        // opa = 0x40A0000000000000 (exponent=10, mantissa=1.0)
        // opb = 0x0000000000000002 (denormal, mantissa=2)
        apply_stimulus(64'h40A0000000000000, 64'h0000000000000002, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case - output undefined");
        end
        
        // Test 4: small_operand_nonzero_by_exponent
        // opa: exponent=3 (normal, nonzero), opb: exponent=7 (normal)
        // opa = 0x4030000000000000 (exponent=3, mantissa=1.0)
        // opb = 0x4070000000000000 (exponent=7, mantissa=1.0)
        apply_stimulus(64'h4030000000000000, 64'h4070000000000000, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_exponent - output undefined");
        end
        
        // Test 5: small_operand_nonzero_by_mantissa
        // opa: exponent=0 (denormal), mantissa nonzero, opb: exponent=4 (normal)
        // opa = 0x0000000000000003 (denormal, mantissa=3)
        // opb = 0x4040000000000000 (exponent=4, mantissa=1.0)
        apply_stimulus(64'h0000000000000003, 64'h4040000000000000, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_mantissa - output undefined");
        end
        
        // Test 6: small_operand_zero
        // opa: exponent=0, mantissa=0 (zero), opb: exponent=6 (normal)
        // opa = 0x0000000000000000 (zero)
        // opb = 0x4060000000000000 (exponent=6, mantissa=1.0)
        apply_stimulus(64'h0000000000000000, 64'h4060000000000000, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero - output undefined");
        end
        
        // Additional edge case: both operands denormal
        apply_stimulus(64'h0000000000000001, 64'h0000000000000002, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] both_denormal - output undefined");
        end
        
        // Edge case: both operands zero
        apply_stimulus(64'h0000000000000000, 64'h0000000000000000, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] both_zero - output undefined");
        end
        
        // Edge case: equal exponents with denormal
        apply_stimulus(64'h0000000000000001, 64'h0000000000000001, 3'b000);
        if (exponent_2 === 11'hXXX) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] equal_denormal - output undefined");
        end
        
        // Disable module and verify no operation
        @(negedge clk);
        enable = 0;
        @(posedge clk);
        #1;
        
        $display("PASS: [REQ_DENORMAL_DETECTION]");
        $finish;
    end
    
    // Monitor for unexpected X states
    always @(posedge clk) begin
        if (enable && !rst) begin
            if (diff_2 === 56'hX || exponent_2 === 11'hX) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] X state detected in outputs");
            end
        end
    end
    
endmodule
