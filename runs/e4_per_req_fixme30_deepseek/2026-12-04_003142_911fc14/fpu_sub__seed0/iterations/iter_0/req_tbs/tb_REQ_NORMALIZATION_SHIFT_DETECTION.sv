`timescale 1ns/1ps

module tb_REQ_NORMALIZATION_SHIFT_DETECTION;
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
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            @(posedge clk);
            @(negedge clk);
            enable = 0;
        end
    endtask
    
    // Task to check normalization shift detection scenarios
    task check_normalization;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input [1:0] expected_sign;
        input string scenario;
        begin
            apply_stimulus(a, b, op);
            // Sample after outputs settle
            @(negedge clk);
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_2 mismatch. Expected %h, got %h", 
                       scenario, expected_diff, diff_2);
            end
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: exponent_2 mismatch. Expected %h, got %h", 
                       scenario, expected_exp, exponent_2);
            end
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: sign mismatch. Expected %b, got %b", 
                       scenario, expected_sign, sign);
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
        fpu_op = 3'b0;
        
        // Reset sequence
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: diff_msb_set - MSB of diff is set (normalization shift = 0)
        // 1.5 - 1.0 = 0.5 (mantissa has MSB set)
        // opa = 1.5 = 0x3FF8000000000000
        // opb = 1.0 = 0x3FF0000000000000
        // Expected: diff_2 = 0x80000000000000 (0.5 normalized), exponent = 0x3FE
        check_normalization(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b0,
                          56'h80000000000000, 11'h3FE, 1'b0, "diff_msb_set");
        
        // Test 2: diff_second_bit_set - Second bit of diff is set (normalization shift = 1)
        // 1.75 - 1.5 = 0.25 (mantissa has second bit set)
        // opa = 1.75 = 0x3FFC000000000000
        // opb = 1.5 = 0x3FF8000000000000
        // Expected: diff_2 = 0x80000000000000 (0.25 normalized), exponent = 0x3FD
        check_normalization(64'h3FFC000000000000, 64'h3FF8000000000000, 3'b0,
                          56'h80000000000000, 11'h3FD, 1'b0, "diff_second_bit_set");
        
        // Test 3: diff_zero - Subtraction result is zero
        // 1.0 - 1.0 = 0.0
        // opa = 1.0 = 0x3FF0000000000000
        // opb = 1.0 = 0x3FF0000000000000
        // Expected: diff_2 = 0, exponent = 0
        check_normalization(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b0,
                          56'h0, 11'h0, 1'b0, "diff_zero");
        
        // Test 4: diff_shift_2 - Normalization shift of 2
        // 1.125 - 1.0 = 0.125 (requires shift of 3)
        // opa = 1.125 = 0x3FF2000000000000
        // opb = 1.0 = 0x3FF0000000000000
        // Expected: diff_2 = 0x80000000000000 (0.125 normalized), exponent = 0x3FC
        check_normalization(64'h3FF2000000000000, 64'h3FF0000000000000, 3'b0,
                          56'h80000000000000, 11'h3FC, 1'b0, "diff_shift_2");
        
        // Test 5: large_normalization_shift - Large shift amount
        // 1.0000000000000002 - 1.0 = very small number (requires large shift)
        // opa = 1.0000000000000002 = 0x3FF0000000000001
        // opb = 1.0 = 0x3FF0000000000000
        // Expected: diff_2 = 0x80000000000000 (normalized), exponent = 0x3BD
        check_normalization(64'h3FF0000000000001, 64'h3FF0000000000000, 3'b0,
                          56'h80000000000000, 11'h3BD, 1'b0, "large_normalization_shift");
        
        // Test 6: Additional - Negative result (sign detection)
        // 1.0 - 1.5 = -0.5
        // opa = 1.0 = 0x3FF0000000000000
        // opb = 1.5 = 0x3FF8000000000000
        // Expected: diff_2 = 0x80000000000000 (0.5 normalized), exponent = 0x3FE, sign = 1
        check_normalization(64'h3FF0000000000000, 64'h3FF8000000000000, 3'b0,
                          56'h80000000000000, 11'h3FE, 1'b1, "negative_result");
        
        // Test 7: Denormalized operand handling
        // Smallest denormalized - 0 = denormalized result
        // opa = 0x0000000000000001 (smallest denormal)
        // opb = 0x0000000000000000 (zero)
        // Expected: diff_2 = 0x00000000000001, exponent = 0x000
        check_normalization(64'h0000000000000001, 64'h0000000000000000, 3'b0,
                          56'h00000000000001, 11'h000, 1'b0, "denormalized_operand");
        
        // Test 8: Exponent difference requiring alignment
        // 2.0 - 1.0 = 1.0
        // opa = 2.0 = 0x4000000000000000
        // opb = 1.0 = 0x3FF0000000000000
        // Expected: diff_2 = 0x80000000000000 (1.0 normalized), exponent = 0x3FF
        check_normalization(64'h4000000000000000, 64'h3FF0000000000000, 3'b0,
                          56'h80000000000000, 11'h3FF, 1'b0, "exponent_alignment");
        
        // Test 9: Equal operands with different signs (should be zero)
        // 1.0 - (-1.0) = 2.0 (but with subtraction, this becomes addition)
        // opa = 1.0 = 0x3FF0000000000000
        // opb = -1.0 = 0xBFF0000000000000
        // Expected: diff_2 = 0x80000000000000 (2.0 normalized), exponent = 0x400
        check_normalization(64'h3FF0000000000000, 64'hBFF0000000000000, 3'b0,
                          56'h80000000000000, 11'h400, 1'b0, "opposite_signs");
        
        // Test 10: Maximum exponent difference
        // 1.0 - 0.0000000000000000000000000000000000000000000000000000000000000001
        // opa = 1.0 = 0x3FF0000000000000
        // opb = 0x0000000000000001 (smallest denormal)
        // Expected: diff_2 = 0x80000000000000 (1.0 normalized), exponent = 0x3FF
        check_normalization(64'h3FF0000000000000, 64'h0000000000000001, 3'b0,
                          56'h80000000000000, 11'h3FF, 1'b0, "max_exp_diff");
        
        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
        $display("Total tests executed: %0d", test_count);
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] Testbench timeout");
    end

endmodule
