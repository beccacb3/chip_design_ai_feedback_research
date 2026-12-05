`timescale 1ns/1ps

module tb_REQ_OPERAND_SELECTION;
    // DUT interface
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
    
    // Test helper task
    task check_selection;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input [10:0] expected_exp_small;
        input [10:0] expected_exp_large;
        input [55:0] expected_man_small;
        input [55:0] expected_man_large;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input expected_sign;
        input string test_name;
        begin
            // Apply stimulus
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            rst = 0;
            
            // Wait for operation to complete
            @(posedge clk);
            @(negedge clk);
            
            // Check outputs
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: diff_2 mismatch. Expected %h, got %h", 
                       test_name, expected_diff, diff_2);
            end
            
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: exponent_2 mismatch. Expected %h, got %h", 
                       test_name, expected_exp, exponent_2);
            end
            
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: sign mismatch. Expected %b, got %b", 
                       test_name, expected_sign, sign);
            end
            
            // Disable for next test
            @(negedge clk);
            enable = 0;
        end
    endtask
    
    // Test 1: a > b (both positive, a has larger exponent)
    task test_a_greater_than_b;
        begin
            // a = 1.5 * 2^10, b = 1.25 * 2^5
            // a: sign=0, exp=10+1023=1033, mantissa=1.5
            // b: sign=0, exp=5+1023=1028, mantissa=1.25
            opa = 64'h4098000000000000; // 1.5 * 2^10
            opb = 64'h4024000000000000; // 1.25 * 2^5
            fpu_op = 3'b000;
            
            // Expected: larger = a, smaller = b
            // diff = 1.5*2^10 - 1.25*2^5 = 1536 - 40 = 1496
            // 1496 = 1.4609375 * 2^10
            // mantissa = 1.4609375, exponent = 10
            // diff_2 = 0x4E000000000000 (normalized mantissa)
            // exponent_2 = 10 + 1023 = 1033 = 0x409
            check_selection(opa, opb, 3'b000, 
                           1028, 1033, // exp_small, exp_large
                           55'h40000000000000, 55'h60000000000000, // man_small, man_large
                           55'h4E000000000000, 11'h409, 1'b0, "a_greater_than_b_selection");
        end
    endtask
    
    // Test 2: a < b (both positive, b has larger exponent)
    task test_a_less_than_b;
        begin
            // a = 1.25 * 2^5, b = 1.5 * 2^10
            opa = 64'h4024000000000000; // 1.25 * 2^5
            opb = 64'h4098000000000000; // 1.5 * 2^10
            fpu_op = 3'b000;
            
            // Expected: larger = b, smaller = a
            // diff = 1.5*2^10 - 1.25*2^5 = 1496
            // sign = 0 (b - a is positive)
            check_selection(opa, opb, 3'b000,
                           1028, 1033, // exp_small, exp_large
                           55'h40000000000000, 55'h60000000000000, // man_small, man_large
                           55'h4E000000000000, 11'h409, 1'b0, "a_less_than_b_selection");
        end
    endtask
    
    // Test 3: a == b (equal operands)
    task test_a_equal_b;
        begin
            // a = b = 1.5 * 2^10
            opa = 64'h4098000000000000;
            opb = 64'h4098000000000000;
            fpu_op = 3'b000;
            
            // Expected: larger = a (or b), smaller = b (or a)
            // diff = 0
            // sign = 0
            // exponent = 0 (or minimal)
            check_selection(opa, opb, 3'b000,
                           1033, 1033, // exp_small, exp_large
                           55'h60000000000000, 55'h60000000000000, // man_small, man_large
                           55'h00000000000000, 11'h000, 1'b0, "a_equal_b_selection");
        end
    endtask
    
    // Test 4: a > b with different signs (a positive, b negative)
    task test_a_greater_than_b_diff_sign;
        begin
            // a = 1.5 * 2^10, b = -1.25 * 2^5
            opa = 64'h4098000000000000;
            opb = 64'hC024000000000000; // negative
            fpu_op = 3'b000;
            
            // Expected: larger = a, smaller = b
            // diff = 1.5*2^10 - (-1.25*2^5) = 1536 + 40 = 1576
            // 1576 = 1.5390625 * 2^10
            check_selection(opa, opb, 3'b000,
                           1028, 1033,
                           55'h40000000000000, 55'h60000000000000,
                           55'h4A000000000000, 11'h409, 1'b0, "a_greater_than_b_diff_sign");
        end
    endtask
    
    // Test 5: a < b with different signs (a negative, b positive)
    task test_a_less_than_b_diff_sign;
        begin
            // a = -1.25 * 2^5, b = 1.5 * 2^10
            opa = 64'hC024000000000000;
            opb = 64'h4098000000000000;
            fpu_op = 3'b000;
            
            // Expected: larger = b, smaller = a
            // diff = 1.5*2^10 - (-1.25*2^5) = 1576
            check_selection(opa, opb, 3'b000,
                           1028, 1033,
                           55'h40000000000000, 55'h60000000000000,
                           55'h4A000000000000, 11'h409, 1'b0, "a_less_than_b_diff_sign");
        end
    endtask
    
    // Test 6: a > b with same exponent but different mantissa
    task test_a_greater_than_b_same_exp;
        begin
            // a = 1.5 * 2^10, b = 1.25 * 2^10
            opa = 64'h4098000000000000;
            opb = 64'h4094000000000000;
            fpu_op = 3'b000;
            
            // Expected: larger = a, smaller = b
            // diff = 0.25 * 2^10 = 256
            // 256 = 1.0 * 2^8
            check_selection(opa, opb, 3'b000,
                           1033, 1033,
                           55'h40000000000000, 55'h60000000000000,
                           55'h40000000000000, 11'h408, 1'b0, "a_greater_than_b_same_exp");
        end
    endtask
    
    // Test 7: a < b with same exponent but different mantissa
    task test_a_less_than_b_same_exp;
        begin
            // a = 1.25 * 2^10, b = 1.5 * 2^10
            opa = 64'h4094000000000000;
            opb = 64'h4098000000000000;
            fpu_op = 3'b000;
            
            // Expected: larger = b, smaller = a
            // diff = 0.25 * 2^10 = 256
            check_selection(opa, opb, 3'b000,
                           1033, 1033,
                           55'h40000000000000, 55'h60000000000000,
                           55'h40000000000000, 11'h408, 1'b0, "a_less_than_b_same_exp");
        end
    endtask
    
    // Test 8: a > b with denormalized b
    task test_a_greater_than_b_denorm;
        begin
            // a = 1.5 * 2^10, b = denormalized (very small)
            opa = 64'h4098000000000000;
            opb = 64'h0000000000000001; // smallest denormal
            fpu_op = 3'b000;
            
            // Expected: larger = a, smaller = b
            // diff ≈ 1.5 * 2^10
            check_selection(opa, opb, 3'b000,
                           0, 1033, // exp_small (denorm treated as 0), exp_large
                           55'h00000000000001, 55'h60000000000000, // man_small, man_large
                           55'h60000000000000, 11'h409, 1'b0, "a_greater_than_b_denorm");
        end
    endtask
    
    // Test 9: a < b with denormalized a
    task test_a_less_than_b_denorm;
        begin
            // a = denormalized, b = 1.5 * 2^10
            opa = 64'h0000000000000001;
            opb = 64'h4098000000000000;
            fpu_op = 3'b000;
            
            // Expected: larger = b, smaller = a
            // diff ≈ 1.5 * 2^10
            check_selection(opa, opb, 3'b000,
                           0, 1033,
                           55'h00000000000001, 55'h60000000000000,
                           55'h60000000000000, 11'h409, 1'b0, "a_less_than_b_denorm");
        end
    endtask
    
    // Test 10: a == b with both zero
    task test_a_equal_b_zero;
        begin
            opa = 64'h0000000000000000;
            opb = 64'h0000000000000000;
            fpu_op = 3'b000;
            
            // Expected: larger = a, smaller = b (or vice versa)
            // diff = 0
            check_selection(opa, opb, 3'b000,
                           0, 0,
                           55'h00000000000000, 55'h00000000000000,
                           55'h00000000000000, 11'h000, 1'b0, "a_equal_b_zero");
        end
    endtask
    
    // Test 11: a > b with negative numbers
    task test_a_greater_than_b_neg;
        begin
            // a = -1.5 * 2^10, b = -1.25 * 2^5
            opa = 64'hC098000000000000;
            opb = 64'hC024000000000000;
            fpu_op = 3'b000;
            
            // Expected: larger = a (less negative), smaller = b (more negative)
            // diff = -1.5*2^10 - (-1.25*2^5) = -1536 + 40 = -1496
            // sign = 1
            check_selection(opa, opb, 3'b000,
                           1028, 1033,
                           55'h40000000000000, 55'h60000000000000,
                           55'h4E000000000000, 11'h409, 1'b1, "a_greater_than_b_neg");
        end
    endtask
    
    // Test 12: a < b with negative numbers
    task test_a_less_than_b_neg;
        begin
            // a = -1.25 * 2^5, b = -1.5 * 2^10
            opa = 64'hC024000000000000;
            opb = 64'hC098000000000000;
            fpu_op = 3'b000;
            
            // Expected: larger = a (less negative), smaller = b (more negative)
            // diff = -1.25*2^5 - (-1.5*2^10) = -40 + 1536 = 1496
            // sign = 0
            check_selection(opa, opb, 3'b000,
                           1028, 1033,
                           55'h40000000000000, 55'h60000000000000,
                           55'h4E000000000000, 11'h409, 1'b0, "a_less_than_b_neg");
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
        rst = 0;
        @(negedge clk);
        
        // Run all tests
        test_a_greater_than_b();
        test_a_less_than_b();
        test_a_equal_b();
        test_a_greater_than_b_diff_sign();
        test_a_less_than_b_diff_sign();
        test_a_greater_than_b_same_exp();
        test_a_less_than_b_same_exp();
        test_a_greater_than_b_denorm();
        test_a_less_than_b_denorm();
        test_a_equal_b_zero();
        test_a_greater_than_b_neg();
        test_a_less_than_b_neg();
        
        // All tests passed
        $display("PASS: [REQ_OPERAND_SELECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] Testbench timeout");
    end

endmodule
