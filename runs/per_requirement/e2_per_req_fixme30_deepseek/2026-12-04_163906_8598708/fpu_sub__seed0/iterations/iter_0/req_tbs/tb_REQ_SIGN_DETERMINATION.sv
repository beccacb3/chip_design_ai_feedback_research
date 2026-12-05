module tb_REQ_SIGN_DETERMINATION;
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
    
    // Testbench control
    int test_count = 0;
    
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
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Task to apply stimulus and check sign
    task check_sign;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input logic expected_sign;
        input string scenario;
        begin
            // Apply stimulus
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            
            // Wait for result
            @(posedge clk);
            @(negedge clk);
            
            // Check sign
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] %s: Expected sign=%0d, got sign=%0d", 
                       scenario, expected_sign, sign);
            end
            
            test_count++;
            $display("INFO: [REQ_SIGN_DETERMINATION] %s passed (sign=%0d)", scenario, sign);
        end
    endtask
    
    // Helper function to create IEEE 754 double
    function [63:0] make_double;
        input logic sign_bit;
        input [10:0] exponent;
        input [51:0] mantissa;
        begin
            make_double = {sign_bit, exponent, mantissa};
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
        
        // Test 1: a_greater_than_b - positive a, positive b, subtraction
        // a = 2.0, b = 1.0, a > b, sign should be sign of a (0)
        check_sign(
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            3'b000,
            1'b0,
            "a_greater_than_b_positive"
        );
        
        // Test 2: a_greater_than_b - negative a, positive b, subtraction
        // a = -2.0, b = 1.0, a < b in magnitude but sign logic uses comparison
        // Since a is negative and |a| > |b|, sign should be sign of a (1)
        check_sign(
            make_double(1'b1, 11'h400, 52'h0),  // -2.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            3'b000,
            1'b1,
            "a_greater_than_b_negative_opa"
        );
        
        // Test 3: a_greater_than_b - positive a, negative b, subtraction
        // a = 2.0, b = -1.0, a > b, sign should be sign of a (0)
        check_sign(
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            3'b000,
            1'b0,
            "a_greater_than_b_positive_opa"
        );
        
        // Test 4: a_less_than_b_subtraction - positive a, positive b
        // a = 1.0, b = 2.0, a < b, subtraction op (000)
        // sign = ~sign_b XOR (fpu_op == 000) = ~0 XOR 1 = 1
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            3'b000,
            1'b1,
            "a_less_than_b_subtraction"
        );
        
        // Test 5: a_less_than_b_subtraction - negative a, positive b
        // a = -1.0, b = 2.0, a < b, subtraction op (000)
        // sign = ~sign_b XOR 1 = ~0 XOR 1 = 1
        check_sign(
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            3'b000,
            1'b1,
            "a_less_than_b_subtraction_neg_a"
        );
        
        // Test 6: a_less_than_b_other_op - positive a, positive b
        // a = 1.0, b = 2.0, a < b, other op (001)
        // sign = ~sign_b XOR 0 = ~0 XOR 0 = 1
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            3'b001,
            1'b1,
            "a_less_than_b_other_op"
        );
        
        // Test 7: a_less_than_b_other_op - negative a, negative b
        // a = -1.0, b = -2.0, a > b in magnitude but a < b in value
        // sign = ~sign_b XOR 0 = ~1 XOR 0 = 0
        check_sign(
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            make_double(1'b1, 11'h400, 52'h0),  // -2.0
            3'b001,
            1'b0,
            "a_less_than_b_other_op_neg_b"
        );
        
        // Test 8: b_selected_positive_sign_bit
        // a = 1.0, b = 2.0, a < b, subtraction op
        // sign_b = 0, so ~sign_b = 1, XOR with 1 = 0
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            3'b000,
            1'b1,
            "b_selected_positive_sign_bit"
        );
        
        // Test 9: b_selected_negative_sign_bit
        // a = 1.0, b = -2.0, a < b, subtraction op
        // sign_b = 1, so ~sign_b = 0, XOR with 1 = 1
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b1, 11'h400, 52'h0),  // -2.0
            3'b000,
            1'b1,
            "b_selected_negative_sign_bit"
        );
        
        // Test 10: Equal operands (a == b)
        // a = 1.0, b = 1.0, a >= b, sign = sign of a (0)
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            3'b000,
            1'b0,
            "a_equal_b"
        );
        
        // Test 11: Equal operands with negative sign
        // a = -1.0, b = -1.0, a >= b, sign = sign of a (1)
        check_sign(
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            3'b000,
            1'b1,
            "a_equal_b_negative"
        );
        
        // Test 12: a_less_than_b with different exponents
        // a = 1.0, b = 4.0, a < b, subtraction op
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h401, 52'h0),  // 4.0
            3'b000,
            1'b1,
            "a_less_than_b_large_diff"
        );
        
        // Test 13: a_greater_than_b with different exponents
        // a = 4.0, b = 1.0, a > b, sign = sign of a (0)
        check_sign(
            make_double(1'b0, 11'h401, 52'h0),  // 4.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            3'b000,
            1'b0,
            "a_greater_than_b_large_diff"
        );
        
        // Test 14: a_less_than_b with negative a and positive b
        // a = -1.0, b = 2.0, a < b, subtraction op
        // sign = ~sign_b XOR 1 = ~0 XOR 1 = 1
        check_sign(
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            3'b000,
            1'b1,
            "a_less_than_b_neg_a_pos_b"
        );
        
        // Test 15: a_less_than_b with positive a and negative b
        // a = 1.0, b = -2.0, a > b in value, but sign logic
        // Since a > b, sign = sign of a (0)
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b1, 11'h400, 52'h0),  // -2.0
            3'b000,
            1'b0,
            "a_greater_than_b_pos_a_neg_b"
        );
        
        // Disable module and check no change
        @(negedge clk);
        enable = 0;
        opa = make_double(1'b0, 11'h400, 52'h0);  // 2.0
        opb = make_double(1'b0, 11'h3FF, 52'h0);  // 1.0
        fpu_op = 3'b000;
        
        @(posedge clk);
        @(negedge clk);
        
        // Sign should not change when disabled
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] disabled module changed sign");
        end
        
        // All tests passed
        $display("PASS: [REQ_SIGN_DETERMINATION]");
        $finish;
    end
    
endmodule
