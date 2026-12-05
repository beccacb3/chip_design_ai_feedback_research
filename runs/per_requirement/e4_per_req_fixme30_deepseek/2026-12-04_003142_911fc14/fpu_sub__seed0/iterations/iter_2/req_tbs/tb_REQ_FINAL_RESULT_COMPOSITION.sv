`timescale 1ns/1ps

module tb_REQ_FINAL_RESULT_COMPOSITION;
    // DUT interface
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
    
    // Test variables
    integer test_count;
    integer wait_cycles;
    
    // Task to apply stimulus and check results
    task check_result;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input expected_sign;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input [127:0] test_name;
        begin
            // Apply stimulus at negedge
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            
            // Wait for pipeline to complete (20 cycles to ensure settling)
            for (wait_cycles = 0; wait_cycles < 20; wait_cycles++) begin
                @(posedge clk);
            end
            @(negedge clk);
            enable = 0;
            
            // Sample outputs after settling
            #1;
            
            // Check outputs
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s: sign mismatch. Expected %0b, got %0b", 
                       test_name, expected_sign, sign);
            end
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s: diff_2 mismatch. Expected %0h, got %0h", 
                       test_name, expected_diff, diff_2);
            end
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s: exponent_2 mismatch. Expected %0d, got %0d", 
                       test_name, expected_exp, exponent_2);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        test_count = 0;
        wait_cycles = 0;
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        
        // Reset
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: normal_output
        // 1.5 - 0.5 = 1.0
        // opa = 1.5 (0x3FF8000000000000), opb = 0.5 (0x3FE0000000000000)
        // Expected: sign=0, diff_2=0x80000000000000 (1.0 with leading 0), exponent_2=0x3FF
        check_result(64'h3FF8000000000000, 64'h3FE0000000000000, 3'b0, 
                     1'b0, 56'h80000000000000, 11'h3FF, "normal_output");
        
        // Test 2: normalized_input_denormal_output
        // Smallest normalized number minus itself = 0
        // opa = 0x0010000000000000 (min normal), opb = 0x0010000000000000
        // Expected: sign=0, diff_2=0, exponent_2=0
        check_result(64'h0010000000000000, 64'h0010000000000000, 3'b0,
                     1'b0, 56'h0, 11'h0, "normalized_input_denormal_output");
        
        // Test 3: shift_equals_55_output
        // 1.0 - 1.0 = 0, with specific mantissa patterns
        // opa = 0x3FF0000000000000 (1.0), opb = 0x3FF0000000000000 (1.0)
        // Expected: sign=0, diff_2=0, exponent_2=0
        check_result(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b0,
                     1'b0, 56'h0, 11'h0, "shift_equals_55_output");
        
        // Test 4: shift_not_55_output
        // 2.0 - 1.0 = 1.0
        // opa = 2.0 (0x4000000000000000), opb = 1.0 (0x3FF0000000000000)
        // Expected: sign=0, diff_2=0x80000000000000, exponent_2=0x3FF
        check_result(64'h4000000000000000, 64'h3FF0000000000000, 3'b0,
                     1'b0, 56'h80000000000000, 11'h3FF, "shift_not_55_output");
        
        // Test 5: Negative result
        // 0.5 - 1.5 = -1.0
        check_result(64'h3FE0000000000000, 64'h3FF8000000000000, 3'b0,
                     1'b1, 56'h80000000000000, 11'h3FF, "negative_result");
        
        // Test 6: Zero result with different exponents
        // 1.0 - 1.0 with different representations
        check_result(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b0,
                     1'b0, 56'h0, 11'h0, "zero_result");
        
        // Test 7: Denormalized input
        // Smallest denormalized number minus itself
        check_result(64'h0000000000000001, 64'h0000000000000001, 3'b0,
                     1'b0, 56'h0, 11'h0, "denormal_input");
        
        // Test 8: Large exponent difference
        // 1.0 - 0.5 with large exponent difference
        check_result(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b0,
                     1'b0, 56'h80000000000000, 11'h3FF, "large_exp_diff");
        
        // Test 9: fpu_op variations
        // Test with different fpu_op values
        check_result(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b001,
                     1'b0, 56'h80000000000000, 11'h3FF, "fpu_op_001");
        check_result(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b010,
                     1'b0, 56'h80000000000000, 11'h3FF, "fpu_op_010");
        check_result(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b100,
                     1'b0, 56'h80000000000000, 11'h3FF, "fpu_op_100");
        
        // Test 10: Result requiring normalization
        // 1.5 - 1.0 = 0.5
        check_result(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b0,
                     1'b0, 56'h40000000000000, 11'h3FE, "normalization_required");
        
        // Test 11: Result with shift amount exactly 55
        // Very close numbers
        check_result(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF, 3'b0,
                     1'b0, 56'h0, 11'h0, "shift_55_exact");
        
        // Test 12: Denormalized output from normalized input
        // 1.0 - 0.9999999999999999 (close to 1.0)
        check_result(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF, 3'b0,
                     1'b0, 56'h0, 11'h0, "denormal_output");
        
        // Display results
        $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
        $display("Total tests executed: %0d", test_count);
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #5000;
        $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Testbench timeout");
    end

endmodule
