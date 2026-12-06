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
    
    // Helper function to determine if a >= b (for expected sign calculation)
    function automatic logic compare_ge(
        input [63:0] a,
        input [63:0] b
    );
        logic a_sign, b_sign;
        logic [10:0] a_exp, b_exp;
        logic [51:0] a_man, b_man;
        
        a_sign = a[63];
        b_sign = b[63];
        a_exp = a[62:52];
        b_exp = b[62:52];
        a_man = a[51:0];
        b_man = b[51:0];
        
        // Handle sign first
        if (a_sign != b_sign) begin
            compare_ge = ~a_sign; // positive > negative
        end else if (a_exp != b_exp) begin
            if (a_sign) begin
                compare_ge = a_exp < b_exp; // more negative is smaller
            end else begin
                compare_ge = a_exp > b_exp;
            end
        end else if (a_man != b_man) begin
            if (a_sign) begin
                compare_ge = a_man < b_man;
            end else begin
                compare_ge = a_man > b_man;
            end
        end else begin
            compare_ge = 1; // equal
        end
    endfunction
    
    // Helper function to compute expected sign
    function automatic logic expected_sign(
        input [63:0] a,
        input [63:0] b,
        input [2:0] op
    );
        if (compare_ge(a, b)) begin
            expected_sign = a[63];
        end else begin
            expected_sign = ~b[63] ^ (op == 3'b000);
        end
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
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            3'b000,
            expected_sign(make_double(1'b0, 11'h3FF, 52'h8000000000000), 
                         make_double(1'b0, 11'h3FF, 52'h0000000000000), 3'b000),
            "a_greater_than_b_positive_opa"
        );
        
        // Test 2: a_greater_than_b - negative opa
        check_sign(
            make_double(1'b1, 11'h3FF, 52'h8000000000000), // -1.5
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            3'b000,
            expected_sign(make_double(1'b1, 11'h3FF, 52'h8000000000000), 
                         make_double(1'b0, 11'h3FF, 52'h0000000000000), 3'b000),
            "a_greater_than_b_negative_opa"
        );
        
        // Test 3: a_less_than_b_subtraction (fpu_op = 000)
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            3'b000,
            expected_sign(make_double(1'b0, 11'h3FF, 52'h0000000000000), 
                         make_double(1'b0, 11'h3FF, 52'h8000000000000), 3'b000),
            "a_less_than_b_subtraction"
        );
        
        // Test 4: a_less_than_b_other_op (fpu_op != 000)
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            3'b001,
            expected_sign(make_double(1'b0, 11'h3FF, 52'h0000000000000), 
                         make_double(1'b0, 11'h3FF, 52'h8000000000000), 3'b001),
            "a_less_than_b_other_op"
        );
        
        // Test 5: a_greater_than_b (general case)
        check_sign(
            make_double(1'b0, 11'h400, 52'h0000000000000), // 2.0
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            3'b000,
            expected_sign(make_double(1'b0, 11'h400, 52'h0000000000000), 
                         make_double(1'b0, 11'h3FF, 52'h0000000000000), 3'b000),
            "a_greater_than_b"
        );
        
        // Test 6: b_selected_positive_sign_bit
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b1, 11'h3FF, 52'h8000000000000), // -1.5
            3'b000,
            expected_sign(make_double(1'b0, 11'h3FF, 52'h0000000000000), 
                         make_double(1'b1, 11'h3FF, 52'h8000000000000), 3'b000),
            "b_selected_positive_sign_bit"
        );
        
        // Test 7: b_selected_negative_sign_bit
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            3'b000,
            expected_sign(make_double(1'b0, 11'h3FF, 52'h0000000000000), 
                         make_double(1'b0, 11'h3FF, 52'h8000000000000), 3'b000),
            "b_selected_negative_sign_bit"
        );
        
        // Test 8: Equal operands (a >= b case)
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            3'b000,
            expected_sign(make_double(1'b0, 11'h3FF, 52'h0000000000000), 
                         make_double(1'b0, 11'h3FF, 52'h0000000000000), 3'b000),
            "a_equal_b"
        );
        
        // Test 9: a_less_than_b with negative b
        check_sign(
            make_double(1'b0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(1'b1, 11'h400, 52'h0000000000000), // -2.0
            3'b000,
            expected_sign(make_double(1'b0, 11'h3FF, 52'h0000000000000), 
                         make_double(1'b1, 11'h400, 52'h0000000000000), 3'b000),
            "a_less_than_b_negative_b"
        );
        
        // Test 10: a_greater_than_b with negative b
        check_sign(
            make_double(1'b0, 11'h400, 52'h0000000000000), // 2.0
            make_double(1'b1, 11'h3FF, 52'h0000000000000), // -1.0
            3'b000,
            expected_sign(make_double(1'b0, 11'h400, 52'h0000000000000), 
                         make_double(1'b1, 11'h3FF, 52'h0000000000000), 3'b000),
            "a_greater_than_b_negative_b"
        );
        
        // Test 11: a_less_than_b with negative a and positive b
        check_sign(
            make_double(1'b1, 11'h3FF, 52'h0000000000000), // -1.0
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            3'b000,
            expected_sign(make_double(1'b1, 11'h3FF, 52'h0000000000000), 
                         make_double(1'b0, 11'h3FF, 52'h8000000000000), 3'b000),
            "a_less_than_b_negative_a"
        );
        
        // Test 12: a_less_than_b with both negative
        check_sign(
            make_double(1'b1, 11'h3FF, 52'h0000000000000), // -1.0
            make_double(1'b1, 11'h3FF, 52'h8000000000000), // -1.5
            3'b000,
            expected_sign(make_double(1'b1, 11'h3FF, 52'h0000000000000), 
                         make_double(1'b1, 11'h3FF, 52'h8000000000000), 3'b000),
            "a_less_than_b_both_negative"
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
