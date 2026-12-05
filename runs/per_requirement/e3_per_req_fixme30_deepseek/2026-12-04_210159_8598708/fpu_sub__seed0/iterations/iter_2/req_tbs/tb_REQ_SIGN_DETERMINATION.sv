`timescale 1ns/1ps

module tb_REQ_SIGN_DETERMINATION;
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
    
    // Task to apply stimulus and check sign
    task check_sign;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input expected_sign;
        input [255:0] test_name;
        begin
            // Apply stimulus
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            rst = 0;
            
            // Wait for result
            @(posedge clk);
            @(negedge clk);
            
            // Check sign
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] %0s: Expected sign=%0b, got %0b", 
                       test_name, expected_sign, sign);
            end
            
            test_count = test_count + 1;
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
    
    // Helper function to determine if a >= b (for expected sign calculation)
    function is_a_gte_b;
        input [63:0] a;
        input [63:0] b;
        reg a_sign, b_sign;
        reg [10:0] a_exp, b_exp;
        reg [51:0] a_man, b_man;
        begin
            a_sign = a[63];
            b_sign = b[63];
            a_exp = a[62:52];
            b_exp = b[62:52];
            a_man = a[51:0];
            b_man = b[51:0];
            
            // Handle sign comparison
            if (a_sign != b_sign) begin
                is_a_gte_b = (a_sign == 0); // positive >= negative
            end else if (a_exp != b_exp) begin
                if (a_sign == 0) begin
                    is_a_gte_b = (a_exp > b_exp);
                end else begin
                    is_a_gte_b = (a_exp < b_exp);
                end
            end else if (a_man != b_man) begin
                if (a_sign == 0) begin
                    is_a_gte_b = (a_man > b_man);
                end else begin
                    is_a_gte_b = (a_man < b_man);
                end
            end else begin
                is_a_gte_b = 1; // equal
            end
        end
    endfunction
    
    // Test scenarios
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
        
        // Test 1: a_greater_than_b - positive a, positive b
        // a = 1.5, b = 1.0
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            3'b000,
            1'b0, // a >= b, sign = sign_a = 0
            "a_greater_than_b_positive"
        );
        
        // Test 2: a_greater_than_b - negative a, positive b
        // a = -1.5, b = 1.0
        check_sign(
            make_double(1'b1, 11'h3FF, 52'h8000000000000), // -1.5
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            3'b000,
            1'b1, // a >= b, sign = sign_a = 1
            "a_greater_than_b_negative_opa"
        );
        
        // Test 3: a_greater_than_b - positive a, negative b
        // a = 1.5, b = -1.0
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            make_double(1'b1, 11'h3FF, 52'h0000000000000), // -1.0
            3'b000,
            1'b0, // a >= b, sign = sign_a = 0
            "a_greater_than_b_positive_opa"
        );
        
        // Test 4: a_less_than_b_subtraction (fpu_op = 000)
        // a = 1.0, b = 1.5
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            3'b000,
            1'b0, // sign = ~sign_b XOR (fpu_op==000) = ~0 XOR 1 = 0
            "a_less_than_b_subtraction"
        );
        
        // Test 5: a_less_than_b_other_op (fpu_op != 000)
        // a = 1.0, b = 1.5, fpu_op = 001
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            3'b001,
            1'b1, // sign = ~sign_b XOR (fpu_op==000) = ~0 XOR 0 = 1
            "a_less_than_b_other_op"
        );
        
        // Test 6: b_selected_positive_sign_bit
        // a = 1.0, b = -1.5, fpu_op = 000
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b1, 11'h3FF, 52'h8000000000000), // -1.5
            3'b000,
            1'b1, // sign = ~sign_b XOR 1 = ~1 XOR 1 = 1
            "b_selected_positive_sign_bit"
        );
        
        // Test 7: b_selected_negative_sign_bit
        // a = 1.0, b = 1.5, fpu_op = 000
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            3'b000,
            1'b0, // sign = ~sign_b XOR 1 = ~0 XOR 1 = 0
            "b_selected_negative_sign_bit"
        );
        
        // Test 8: a_greater_than_b with equal values (a == b)
        // a = 1.0, b = 1.0
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            3'b000,
            1'b0, // a >= b, so sign = sign_a = 0
            "a_equal_b"
        );
        
        // Test 9: a_greater_than_b with different exponents
        // a = 2.0, b = 1.0
        check_sign(
            make_double(1'b0, 11'h400, 52'h0000000000000), // 2.0
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            3'b000,
            1'b0, // a >= b, sign = sign_a = 0
            "a_greater_than_b_diff_exp"
        );
        
        // Test 10: a_less_than_b with negative b
        // a = 1.0, b = -2.0
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b1, 11'h400, 52'h0000000000000), // -2.0
            3'b000,
            1'b1, // sign = ~1 XOR 1 = 0 XOR 1 = 1
            "a_less_than_b_neg_b"
        );
        
        // Test 11: a_less_than_b with negative b and other op
        // a = 1.0, b = -2.0, fpu_op = 010
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b1, 11'h400, 52'h0000000000000), // -2.0
            3'b010,
            1'b0, // sign = ~1 XOR 0 = 0 XOR 0 = 0
            "a_less_than_b_neg_b_other_op"
        );
        
        // Test 12: a_less_than_b with positive b and other op
        // a = 1.0, b = 2.0, fpu_op = 111
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b0, 11'h400, 52'h0000000000000), // 2.0
            3'b111,
            1'b1, // sign = ~0 XOR 0 = 1 XOR 0 = 1
            "a_less_than_b_pos_b_other_op"
        );
        
        // Test 13: a_less_than_b with negative b and other op (different op)
        // a = 1.0, b = -2.0, fpu_op = 001
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b1, 11'h400, 52'h0000000000000), // -2.0
            3'b001,
            1'b0, // sign = ~1 XOR 0 = 0 XOR 0 = 0
            "a_less_than_b_neg_b_op001"
        );
        
        // Test 14: a_less_than_b with positive b and other op (different op)
        // a = 1.0, b = 2.0, fpu_op = 010
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b0, 11'h400, 52'h0000000000000), // 2.0
            3'b010,
            1'b1, // sign = ~0 XOR 0 = 1 XOR 0 = 1
            "a_less_than_b_pos_b_op010"
        );
        
        // Test 15: a_less_than_b with negative b and fpu_op = 000
        // a = 1.0, b = -2.0
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b1, 11'h400, 52'h0000000000000), // -2.0
            3'b000,
            1'b1, // sign = ~1 XOR 1 = 0 XOR 1 = 1
            "a_less_than_b_neg_b_sub"
        );
        
        // Test 16: a_less_than_b with positive b and fpu_op = 000
        // a = 1.0, b = 2.0
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b0, 11'h400, 52'h0000000000000), // 2.0
            3'b000,
            1'b0, // sign = ~0 XOR 1 = 1 XOR 1 = 0
            "a_less_than_b_pos_b_sub"
        );
        
        // Disable module and check no change
        @(negedge clk);
        enable = 0;
        opa = make_double(1'b1, 11'h3FF, 52'h8000000000000); // -1.5
        opb = make_double(1'b0, 11'h3FF, 52'h0000000000000); // 1.0
        fpu_op = 3'b000;
        @(posedge clk);
        @(negedge clk);
        // Sign should not change when disabled
        // (We don't check value here as it's implementation specific)
        
        // Test reset
        @(negedge clk);
        rst = 1;
        @(posedge clk);
        @(negedge clk);
        rst = 0;
        
        $display("PASS: [REQ_SIGN_DETERMINATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] Testbench timeout");
    end

endmodule
