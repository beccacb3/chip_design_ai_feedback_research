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
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal: expected exponent 0x3FF, got 0x%h", exponent_2);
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
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal: expected exponent 0x3FF, got 0x%h", exponent_2);
            end
            if (sign != 1'b1) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal: expected negative sign");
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
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case: expected exponent 0x3FF, got 0x%h", exponent_2);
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
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_exponent: expected exponent 0x3FF, got 0x%h", exponent_2);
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
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_mantissa: expected exponent 0x3FF, got 0x%h", exponent_2);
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
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: expected exponent 0x3FF, got 0x%h", exponent_2);
            end
            if (diff_2 != 56'h80000000000000) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: expected mantissa 0x80000000000000, got 0x%h", diff_2);
            end
        end
        
        // Additional edge case: both operands denormalized
        begin
            opa = 64'h0000000000000001; // smallest denormal
            opb = 64'h0000000000000002; // second smallest denormal
            apply_and_wait(opa, opb, 3'b000);
            
            // Result should be denormal or zero
            if (exponent_2 != 11'h000) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] both_denormal: expected exponent 0x000, got 0x%h", exponent_2);
            end
        end
        
        // Edge case: equal exponents, one denormal
        begin
            opa = 64'h0000000000000001; // denormal
            opb = 64'h0000000000000001; // same denormal
            apply_and_wait(opa, opb, 3'b000);
            
            // Result should be zero
            if (diff_2 != 56'h0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] equal_denormal: expected zero result, got 0x%h", diff_2);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] Testbench timeout");
    end

endmodule
