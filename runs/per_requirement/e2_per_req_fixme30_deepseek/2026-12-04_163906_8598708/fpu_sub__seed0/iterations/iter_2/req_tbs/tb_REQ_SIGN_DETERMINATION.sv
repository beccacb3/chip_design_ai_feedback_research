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
    
    // Helper function to create IEEE 754 double
    function [63:0] make_double;
        input logic sign_bit;
        input logic [10:0] exponent;
        input logic [51:0] mantissa;
        begin
            make_double = {sign_bit, exponent, mantissa};
        end
    endfunction
    
    // Task to apply stimulus and check sign
    task check_sign;
        input logic [63:0] a;
        input logic [63:0] b;
        input logic [2:0] op;
        input logic expected_sign;
        input integer scenario_id;
        begin
            // Apply stimulus at negedge
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            
            // Wait for result (allow multiple clock cycles for pipeline)
            repeat (2) @(posedge clk);
            @(negedge clk);
            
            // Check sign
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] Scenario %0d: Expected sign=%0d, got sign=%0d", 
                       scenario_id, expected_sign, sign);
            end
            
            test_count++;
            $display("INFO: [REQ_SIGN_DETERMINATION] Scenario %0d passed (sign=%0d)", scenario_id, sign);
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
            1
        );
        
        // Test 2: a_greater_than_b - negative a, positive b, subtraction
        // a = -2.0, b = 1.0, |a| > |b|, sign should be sign of a (1)
        check_sign(
            make_double(1'b1, 11'h400, 52'h0),  // -2.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            3'b000,
            1'b1,
            2
        );
        
        // Test 3: a_greater_than_b - positive a, negative b, subtraction
        // a = 2.0, b = -1.0, a > b, sign should be sign of a (0)
        check_sign(
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            3'b000,
            1'b0,
            3
        );
        
        // Test 4: a_less_than_b_subtraction - positive a, positive b
        // a = 1.0, b = 2.0, a < b, subtraction op (000)
        // sign = ~sign_b XOR (fpu_op == 000) = ~0 XOR 1 = 1
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            3'b000,
            1'b1,
            4
        );
        
        // Test 5: a_less_than_b_subtraction - negative a, positive b
        // a = -1.0, b = 2.0, a < b, subtraction op (000)
        // sign = ~sign_b XOR 1 = ~0 XOR 1 = 1
        check_sign(
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            3'b000,
            1'b1,
            5
        );
        
        // Test 6: a_less_than_b_other_op - positive a, positive b
        // a = 1.0, b = 2.0, a < b, other op (001)
        // sign = ~sign_b XOR 0 = ~0 XOR 0 = 1
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            3'b001,
            1'b1,
            6
        );
        
        // Test 7: a_less_than_b_other_op - negative a, negative b
        // a = -1.0, b = -2.0, a > b in magnitude but a < b in value
        // sign = ~sign_b XOR 0 = ~1 XOR 0 = 0
        check_sign(
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            make_double(1'b1, 11'h400, 52'h0),  // -2.0
            3'b001,
            1'b0,
            7
        );
        
        // Test 8: b_selected_positive_sign_bit
        // a = 1.0, b = 2.0, a < b, subtraction op
        // sign_b = 0, so ~sign_b = 1, XOR with 1 = 0
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            3'b000,
            1'b1,
            8
        );
        
        // Test 9: b_selected_negative_sign_bit
        // a = 1.0, b = -2.0, a < b, subtraction op
        // sign_b = 1, so ~sign_b = 0, XOR with 1 = 1
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b1, 11'h400, 52'h0),  // -2.0
            3'b000,
            1'b1,
            9
        );
        
        // Test 10: Equal operands (a == b)
        // a = 1.0, b = 1.0, a >= b, sign = sign of a (0)
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            3'b000,
            1'b0,
            10
        );
        
        // Test 11: Equal operands with negative sign
        // a = -1.0, b = -1.0, a >= b, sign = sign of a (1)
        check_sign(
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            3'b000,
            1'b1,
            11
        );
        
        // Test 12: a_less_than_b with different exponents
        // a = 1.0, b = 4.0, a < b, subtraction op
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h401, 52'h0),  // 4.0
            3'b000,
            1'b1,
            12
        );
        
        // Test 13: a_greater_than_b with different exponents
        // a = 4.0, b = 1.0, a > b, sign = sign of a (0)
        check_sign(
            make_double(1'b0, 11'h401, 52'h0),  // 4.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            3'b000,
            1'b0,
            13
        );
        
        // Test 14: a_less_than_b with negative a and positive b
        // a = -1.0, b = 2.0, a < b, subtraction op
        // sign = ~sign_b XOR 1 = ~0 XOR 1 = 1
        check_sign(
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            3'b000,
            1'b1,
            14
        );
        
        // Test 15: a_less_than_b with positive a and negative b
        // a = 1.0, b = -2.0, a > b in value, sign = sign of a (0)
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b1, 11'h400, 52'h0),  // -2.0
            3'b000,
            1'b0,
            15
        );
        
        // Test 16: a_greater_than_b_positive_opa
        // a = 3.0, b = 1.0, a > b, sign = sign of a (0)
        check_sign(
            make_double(1'b0, 11'h400, 52'h8000000000000),  // 3.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            3'b000,
            1'b0,
            16
        );
        
        // Test 17: a_greater_than_b_negative_opa
        // a = -3.0, b = 1.0, a < b in value, but |a| > |b|
        // sign = sign of a (1)
        check_sign(
            make_double(1'b1, 11'h400, 52'h8000000000000),  // -3.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            3'b000,
            1'b1,
            17
        );
        
        // Disable module and check no change
        @(negedge clk);
        enable = 0;
        opa = make_double(1'b0, 11'h400, 52'h0);  // 2.0
        opb = make_double(1'b0, 11'h3FF, 52'h0);  // 1.0
        fpu_op = 3'b000;
        
        repeat (2) @(posedge clk);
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
