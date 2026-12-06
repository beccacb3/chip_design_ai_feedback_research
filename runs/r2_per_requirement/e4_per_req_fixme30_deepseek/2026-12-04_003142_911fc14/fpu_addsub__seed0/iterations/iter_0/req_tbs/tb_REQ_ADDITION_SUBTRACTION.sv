`timescale 1ns/1ps

module tb_REQ_ADDITION_SUBTRACTION;
    // DUT signals
    logic clk;
    logic rst;
    logic enable;
    logic fpu_op;
    logic [1:0] rmode;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
    // Testbench control
    integer test_count = 0;
    integer errors = 0;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // DUT instantiation
    fpu_addsub dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .fpu_op(fpu_op),
        .rmode(rmode),
        .opa(opa),
        .opb(opb),
        .out(out),
        .ready(ready)
    );
    
    // Task to apply reset
    task apply_reset();
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to send operation and wait for result
    task send_operation(
        input logic op,
        input logic [1:0] rm,
        input logic [63:0] a,
        input logic [63:0] b
    );
        begin
            @(negedge clk);
            enable = 1;
            fpu_op = op;
            rmode = rm;
            opa = a;
            opb = b;
            @(posedge clk);
            #1;
            enable = 0;
            
            // Wait for ready
            wait(ready === 1);
            #1;
        end
    endtask
    
    // Helper function to extract sign, exponent, mantissa
    function automatic void unpack_double(
        input logic [63:0] value,
        output logic sign,
        output logic [10:0] exponent,
        output logic [51:0] mantissa
    );
        begin
            sign = value[63];
            exponent = value[62:52];
            mantissa = value[51:0];
        end
    endfunction
    
    // Helper function to check if value is NaN
    function automatic logic is_nan(input logic [63:0] value);
        logic [10:0] exp;
        logic [51:0] man;
        unpack_double(value, , exp, man);
        return (exp == 11'h7FF) && (man != 52'h0);
    endfunction
    
    // Helper function to check if value is infinity
    function automatic logic is_inf(input logic [63:0] value);
        logic [10:0] exp;
        logic [51:0] man;
        unpack_double(value, , exp, man);
        return (exp == 11'h7FF) && (man == 52'h0);
    endfunction
    
    // Helper function to check if value is zero
    function automatic logic is_zero(input logic [63:0] value);
        return (value == 64'h0) || (value == 64'h8000000000000000);
    endfunction
    
    // Task to check result
    task check_result(
        input logic [63:0] expected,
        input string test_name
    );
        begin
            if (out !== expected) begin
                $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Expected %h, got %h", test_name, expected, out);
            end
            test_count++;
        end
    endtask
    
    // Task to check sign of result
    task check_sign(
        input logic expected_sign,
        input string test_name
    );
        begin
            if (out[63] !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Expected sign %b, got %b", test_name, expected_sign, out[63]);
            end
            test_count++;
        end
    endtask
    
    // Task to check exponent
    task check_exponent(
        input logic [10:0] expected_exp,
        input string test_name
    );
        begin
            if (out[62:52] !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Expected exponent %h, got %h", test_name, expected_exp, out[62:52]);
            end
            test_count++;
        end
    endtask
    
    // Task to check mantissa
    task check_mantissa(
        input logic [51:0] expected_man,
        input string test_name
    );
        begin
            if (out[51:0] !== expected_man) begin
                $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Expected mantissa %h, got %h", test_name, expected_man, out[51:0]);
            end
            test_count++;
        end
    endtask
    
    // Test addition operation
    task test_addition_operation();
        logic [63:0] a, b;
        logic [63:0] expected;
        logic sign_a, sign_b;
        logic [10:0] exp_a, exp_b;
        logic [51:0] man_a, man_b;
        
        // Test 1: Simple addition of positive numbers
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FF0000000000000; // 1.0
        expected = 64'h4000000000000000; // 2.0
        send_operation(0, 2'b00, a, b);
        check_result(expected, "addition_operation simple");
        
        // Test 2: Addition with different exponents
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h4000000000000000; // 2.0
        expected = 64'h4008000000000000; // 3.0
        send_operation(0, 2'b00, a, b);
        check_result(expected, "addition_operation different exponents");
        
        // Test 3: Addition with negative number
        a = 64'h3FF0000000000000; // 1.0
        b = 64'hBFF0000000000000; // -1.0
        expected = 64'h0000000000000000; // 0.0
        send_operation(0, 2'b00, a, b);
        check_result(expected, "addition_operation with negative");
        
        // Test 4: Addition with zero
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h0000000000000000; // 0.0
        expected = 64'h3FF0000000000000; // 1.0
        send_operation(0, 2'b00, a, b);
        check_result(expected, "addition_operation with zero");
        
        // Test 5: Addition with large numbers
        a = 64'h7FEFFFFFFFFFFFFF; // max finite
        b = 64'h7FEFFFFFFFFFFFFF; // max finite
        send_operation(0, 2'b00, a, b);
        if (!is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] addition_operation overflow should produce infinity");
        end
        test_count++;
    endtask
    
    // Test subtraction operation
    task test_subtraction_operation();
        logic [63:0] a, b;
        logic [63:0] expected;
        
        // Test 1: Simple subtraction
        a = 64'h4000000000000000; // 2.0
        b = 64'h3FF0000000000000; // 1.0
        expected = 64'h3FF0000000000000; // 1.0
        send_operation(1, 2'b00, a, b);
        check_result(expected, "subtraction_operation simple");
        
        // Test 2: Subtraction resulting in negative
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h4000000000000000; // 2.0
        expected = 64'hBFF0000000000000; // -1.0
        send_operation(1, 2'b00, a, b);
        check_result(expected, "subtraction_operation negative result");
        
        // Test 3: Subtraction with equal numbers
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FF0000000000000; // 1.0
        expected = 64'h0000000000000000; // 0.0
        send_operation(1, 2'b00, a, b);
        check_result(expected, "subtraction_operation equal numbers");
        
        // Test 4: Subtraction with zero
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h0000000000000000; // 0.0
        expected = 64'h3FF0000000000000; // 1.0
        send_operation(1, 2'b00, a, b);
        check_result(expected, "subtraction_operation with zero");
        
        // Test 5: Subtraction with negative numbers
        a = 64'hBFF0000000000000; // -1.0
        b = 64'h4000000000000000; // 2.0
        expected = 64'hC008000000000000; // -3.0
        send_operation(1, 2'b00, a, b);
        check_result(expected, "subtraction_operation with negative");
    endtask
    
    // Test sum overflow
    task test_sum_overflow();
        logic [63:0] a, b;
        
        // Test 1: Overflow in addition
        a = 64'h7FEFFFFFFFFFFFFF; // max finite
        b = 64'h7FEFFFFFFFFFFFFF; // max finite
        send_operation(0, 2'b00, a, b);
        if (!is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] sum_overflow should produce infinity");
        end
        test_count++;
        
        // Test 2: Overflow in subtraction (should not overflow)
        a = 64'h7FEFFFFFFFFFFFFF; // max finite
        b = 64'h8000000000000000; // -0.0
        send_operation(1, 2'b00, a, b);
        if (is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] sum_overflow subtraction should not overflow");
        end
        test_count++;
    endtask
    
    // Test no sum overflow
    task test_no_sum_overflow();
        logic [63:0] a, b;
        logic [63:0] expected;
        
        // Test 1: Normal addition without overflow
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FF0000000000000; // 1.0
        expected = 64'h4000000000000000; // 2.0
        send_operation(0, 2'b00, a, b);
        check_result(expected, "no_sum_overflow normal addition");
        
        // Test 2: Addition with small numbers
        a = 64'h3F00000000000000; // 1.0e-4
        b = 64'h3F00000000000000; // 1.0e-4
        expected = 64'h3F10000000000000; // 2.0e-4
        send_operation(0, 2'b00, a, b);
        check_result(expected, "no_sum_overflow small numbers");
        
        // Test 3: Addition with different magnitudes
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3F00000000000000; // 1.0e-4
        expected = 64'h3FF0000000000000; // 1.0 (approximately)
        send_operation(0, 2'b00, a, b);
        check_result(expected, "no_sum_overflow different magnitudes");
    endtask
    
    // Test diff shift greater than exponent
    task test_diff_shift_gt_exponent();
        logic [63:0] a, b;
        logic [63:0] expected;
        
        // Test 1: Large exponent difference
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3F00000000000000; // 1.0e-4
        expected = 64'h3FF0000000000000; // 1.0 (b is too small to affect)
        send_operation(0, 2'b00, a, b);
        check_result(expected, "diff_shift_gt_exponent large difference");
        
        // Test 2: Very large exponent difference
        a = 64'h7FEFFFFFFFFFFFFF; // max finite
        b = 64'h0000000000000001; // smallest denormal
        expected = 64'h7FEFFFFFFFFFFFFF; // max finite (b is negligible)
        send_operation(0, 2'b00, a, b);
        check_result(expected, "diff_shift_gt_exponent very large difference");
        
        // Test 3: Subtraction with large exponent difference
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3F00000000000000; // 1.0e-4
        expected = 64'h3FF0000000000000; // 1.0 (b is too small to affect)
        send_operation(1, 2'b00, a, b);
        check_result(expected, "diff_shift_gt_exponent subtraction");
    endtask
    
    // Test diff shift equal to 55
    task test_diff_shift_et_55();
        logic [63:0] a, b;
        logic [63:0] expected;
        
        // Test 1: Exponent difference of 55
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3B80000000000000; // 2^-55
        expected = 64'h3FF0000000000000; // 1.0 (b is too small to affect)
        send_operation(0, 2'b00, a, b);
        check_result(expected, "diff_shift_et_55 addition");
        
        // Test 2: Subtraction with exponent difference of 55
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3B80000000000000; // 2^-55
        expected = 64'h3FF0000000000000; // 1.0 (b is too small to affect)
        send_operation(1, 2'b00, a, b);
        check_result(expected, "diff_shift_et_55 subtraction");
        
        // Test 3: Exponent difference slightly less than 55
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3B90000000000000; // 2^-54
        expected = 64'h3FF0000000000000; // 1.0 (b is too small to affect)
        send_operation(0, 2'b00, a, b);
        check_result(expected, "diff_shift_et_55 slightly less");
    endtask
    
    // Test a magnitude >= b
    task test_a_magnitude_ge_b();
        logic [63:0] a, b;
        logic [63:0] expected;
        
        // Test 1: a > b
        a = 64'h4000000000000000; // 2.0
        b = 64'h3FF0000000000000; // 1.0
        expected = 64'h4008000000000000; // 3.0
        send_operation(0, 2'b00, a, b);
        check_result(expected, "a_magnitude_ge_b a > b");
        
        // Test 2: a == b
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FF0000000000000; // 1.0
        expected = 64'h4000000000000000; // 2.0
        send_operation(0, 2'b00, a, b);
        check_result(expected, "a_magnitude_ge_b a == b");
        
        // Test 3: a > b with subtraction
        a = 64'h4000000000000000; // 2.0
        b = 64'h3FF0000000000000; // 1.0
        expected = 64'h3FF0000000000000; // 1.0
        send_operation(1, 2'b00, a, b);
        check_result(expected, "a_magnitude_ge_b subtraction a > b");
        
        // Test 4: a == b with subtraction
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FF0000000000000; // 1.0
        expected = 64'h0000000000000000; // 0.0
        send_operation(1, 2'b00, a, b);
        check_result(expected, "a_magnitude_ge_b subtraction a == b");
    endtask
    
    // Test b magnitude > a
    task test_b_magnitude_gt_a();
        logic [63:0] a, b;
        logic [63:0] expected;
        
        // Test 1: b > a
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h4000000000000000; // 2.0
        expected = 64'h4008000000000000; // 3.0
        send_operation(0, 2'b00, a, b);
        check_result(expected, "b_magnitude_gt_a b > a");
        
        // Test 2: b > a with subtraction
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h4000000000000000; // 2.0
        expected = 64'hBFF0000000000000; // -1.0
        send_operation(1, 2'b00, a, b);
        check_result(expected, "b_magnitude_gt_a subtraction b > a");
        
        // Test 3: b much larger than a
        a = 64'h3F00000000000000; // 1.0e-4
        b = 64'h4000000000000000; // 2.0
        expected = 64'h4000000000000000; // 2.0 (a is negligible)
        send_operation(0, 2'b00, a, b);
        check_result(expected, "b_magnitude_gt_a b much larger");
        
        // Test 4: b much larger with subtraction
        a = 64'h3F00000000000000; // 1.0e-4
        b = 64'h4000000000000000; // 2.0
        expected = 64'hC000000000000000; // -2.0 (a is negligible)
        send_operation(1, 2'b00, a, b);
        check_result(expected, "b_magnitude_gt_a b much larger subtraction");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 0;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        
        // Apply reset
        apply_reset();
        
        // Run all tests
        test_addition_operation();
        test_subtraction_operation();
        test_sum_overflow();
        test_no_sum_overflow();
        test_diff_shift_gt_exponent();
        test_diff_shift_et_55();
        test_a_magnitude_ge_b();
        test_b_magnitude_gt_a();
        
        // All tests passed
        $display("PASS: [REQ_ADDITION_SUBTRACTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Testbench timeout");
    end

endmodule
