`timescale 1ns/1ps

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
    
    // Task to apply stimulus and check sign
    task automatic check_sign(
        input [63:0] a,
        input [63:0] b,
        input [2:0] op,
        input logic expected_sign,
        input string test_name
    );
        begin
            @(negedge clk);
            rst = 0;
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            @(posedge clk);
            @(negedge clk);
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] %s - Expected sign=%0b, got %0b", test_name, expected_sign, sign);
            end
            test_count++;
        end
    endtask
    
    // Helper function to create IEEE 754 double
    function automatic [63:0] make_double(
        input logic sign_bit,
        input [10:0] exponent,
        input [51:0] mantissa
    );
        make_double = {sign_bit, exponent, mantissa};
    endfunction
    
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
        
        // Test 1: a_greater_than_b - positive opa
        // a = 1.5, b = 1.0, both positive
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            3'b000,
            1'b0, // sign from opa (positive)
            "a_greater_than_b_positive_opa"
        );
        
        // Test 2: a_greater_than_b - negative opa
        // a = -1.5, b = 1.0
        check_sign(
            make_double(1'b1, 11'h3FF, 52'h8000000000000), // -1.5
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            3'b000,
            1'b1, // sign from opa (negative)
            "a_greater_than_b_negative_opa"
        );
        
        // Test 3: a_less_than_b_subtraction (fpu_op = 000)
        // a = 1.0, b = 1.5, subtraction operation
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            3'b000,
            1'b1, // XOR of ~sign_b(1) and fpu_op==000(1) = 0, but b is larger so sign = ~sign_b XOR (fpu_op==000)
            "a_less_than_b_subtraction"
        );
        
        // Test 4: a_less_than_b_other_op (fpu_op != 000)
        // a = 1.0, b = 1.5, addition operation
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            3'b001,
            1'b1, // XOR of ~sign_b(1) and fpu_op==000(0) = 1
            "a_less_than_b_other_op"
        );
        
        // Test 5: a_greater_than_b (general case)
        // a = 2.0, b = 1.0
        check_sign(
            make_double(1'b0, 11'h400, 52'h0000000000000), // 2.0
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            3'b000,
            1'b0, // sign from opa (positive)
            "a_greater_than_b"
        );
        
        // Test 6: b_selected_positive_sign_bit
        // a = 1.0, b = -1.5, subtraction
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b1, 11'h3FF, 52'h8000000000000), // -1.5
            3'b000,
            1'b0, // ~sign_b(0) XOR (fpu_op==000)(1) = 1, but b is larger so sign = ~sign_b XOR condition
            "b_selected_positive_sign_bit"
        );
        
        // Test 7: b_selected_negative_sign_bit
        // a = 1.0, b = 1.5, subtraction
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            3'b000,
            1'b1, // ~sign_b(1) XOR (fpu_op==000)(1) = 0, but b is larger so sign = ~sign_b XOR condition
            "b_selected_negative_sign_bit"
        );
        
        // Test 8: Equal operands (a >= b case)
        // a = 1.0, b = 1.0
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            3'b000,
            1'b0, // sign from opa (positive)
            "a_equal_b"
        );
        
        // Test 9: a_less_than_b with negative b
        // a = 1.0, b = -2.0, subtraction
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b1, 11'h400, 52'h0000000000000), // -2.0
            3'b000,
            1'b0, // ~sign_b(0) XOR (fpu_op==000)(1) = 1, but b is larger so sign = ~sign_b XOR condition
            "a_less_than_b_negative_b"
        );
        
        // Test 10: a_greater_than_b with negative b
        // a = 2.0, b = -1.0, subtraction
        check_sign(
            make_double(1'b0, 11'h400, 52'h0000000000000), // 2.0
            make_double(1'b1, 11'h3FF, 52'h0000000000000), // -1.0
            3'b000,
            1'b0, // sign from opa (positive)
            "a_greater_than_b_negative_b"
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
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] disabled_module - Sign changed when disabled");
        end
        test_count++;
        
        // Reset test
        @(negedge clk);
        rst = 1;
        @(posedge clk);
        @(negedge clk);
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] reset - Sign not cleared on reset");
        end
        test_count++;
        rst = 0;
        
        $display("PASS: [REQ_SIGN_DETERMINATION]");
        $finish;
    end
    
endmodule
