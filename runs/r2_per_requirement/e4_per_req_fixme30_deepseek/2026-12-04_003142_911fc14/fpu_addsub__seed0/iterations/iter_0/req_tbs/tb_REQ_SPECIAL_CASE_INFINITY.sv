`timescale 1ns/1ps

module tb_REQ_SPECIAL_CASE_INFINITY;
    // DUT interface
    logic clk = 0;
    logic rst = 0;
    logic enable = 0;
    logic fpu_op = 0;
    logic [1:0] rmode = 2'b00;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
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
    
    // Clock generation
    always #5 clk = ~clk;
    
    // Test control
    int test_count = 0;
    logic [63:0] expected_out;
    
    // Task to apply stimulus and wait for result
    task automatic apply_and_wait(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic op,
        input logic [1:0] rm
    );
        @(negedge clk);
        opa = a;
        opb = b;
        fpu_op = op;
        rmode = rm;
        enable = 1;
        @(posedge clk);
        @(negedge clk);
        enable = 0;
        // Wait for ready
        wait(ready === 1);
        @(negedge clk);
    endtask
    
    // Task to check result
    task automatic check_result(
        input logic [63:0] expected,
        input string test_name
    );
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Expected %h, got %h", test_name, expected, out);
        end
        test_count++;
    endtask
    
    // Helper to create infinity with sign
    function automatic logic [63:0] make_inf(input logic sign);
        return {sign, 11'h7FF, 52'h0};
    endfunction
    
    // Helper to create NaN
    function automatic logic [63:0] make_nan();
        return {1'b0, 11'h7FF, 52'h1};
    endfunction
    
    // Helper to create normal number
    function automatic logic [63:0] make_normal(
        input logic sign,
        input logic [10:0] exp,
        input logic [51:0] mant
    );
        return {sign, exp, mant};
    endfunction
    
    // Initial reset
    initial begin
        rst = 1;
        repeat(2) @(posedge clk);
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    end
    
    // Main test sequence
    initial begin
        // Wait for reset to complete
        @(posedge rst);
        @(negedge rst);
        @(negedge clk);
        
        // Test 1: opa_infinity - positive infinity + normal number
        begin
            logic [63:0] a, b;
            a = make_inf(1'b0);
            b = make_normal(1'b0, 11'h3FE, 52'h8000000000000);
            expected_out = make_inf(1'b0);
            apply_and_wait(a, b, 1'b0, 2'b00);
            check_result(expected_out, "opa_infinity positive");
        end
        
        // Test 2: opa_infinity - negative infinity + normal number
        begin
            logic [63:0] a, b;
            a = make_inf(1'b1);
            b = make_normal(1'b0, 11'h3FE, 52'h8000000000000);
            expected_out = make_inf(1'b1);
            apply_and_wait(a, b, 1'b0, 2'b00);
            check_result(expected_out, "opa_infinity negative");
        end
        
        // Test 3: opb_infinity - normal + positive infinity
        begin
            logic [63:0] a, b;
            a = make_normal(1'b0, 11'h3FE, 52'h8000000000000);
            b = make_inf(1'b0);
            expected_out = make_inf(1'b0);
            apply_and_wait(a, b, 1'b0, 2'b00);
            check_result(expected_out, "opb_infinity positive");
        end
        
        // Test 4: opb_infinity - normal + negative infinity
        begin
            logic [63:0] a, b;
            a = make_normal(1'b0, 11'h3FE, 52'h8000000000000);
            b = make_inf(1'b1);
            expected_out = make_inf(1'b1);
            apply_and_wait(a, b, 1'b0, 2'b00);
            check_result(expected_out, "opb_infinity negative");
        end
        
        // Test 5: both_infinity - positive + positive infinity
        begin
            logic [63:0] a, b;
            a = make_inf(1'b0);
            b = make_inf(1'b0);
            expected_out = make_inf(1'b0);
            apply_and_wait(a, b, 1'b0, 2'b00);
            check_result(expected_out, "both_infinity positive positive");
        end
        
        // Test 6: both_infinity - negative + negative infinity
        begin
            logic [63:0] a, b;
            a = make_inf(1'b1);
            b = make_inf(1'b1);
            expected_out = make_inf(1'b1);
            apply_and_wait(a, b, 1'b0, 2'b00);
            check_result(expected_out, "both_infinity negative negative");
        end
        
        // Test 7: both_infinity - positive + negative infinity (addition)
        begin
            logic [63:0] a, b;
            a = make_inf(1'b0);
            b = make_inf(1'b1);
            // Should produce NaN for inf + (-inf)
            expected_out = make_nan();
            apply_and_wait(a, b, 1'b0, 2'b00);
            check_result(expected_out, "both_infinity positive negative add");
        end
        
        // Test 8: both_infinity - positive - positive infinity (subtraction)
        begin
            logic [63:0] a, b;
            a = make_inf(1'b0);
            b = make_inf(1'b0);
            // inf - inf should produce NaN
            expected_out = make_nan();
            apply_and_wait(a, b, 1'b1, 2'b00);
            check_result(expected_out, "both_infinity subtract same sign");
        end
        
        // Test 9: infinity_result_ready - check ready signal timing
        begin
            logic [63:0] a, b;
            a = make_inf(1'b0);
            b = make_normal(1'b0, 11'h3FE, 52'h8000000000000);
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = 1'b0;
            rmode = 2'b00;
            enable = 1;
            @(posedge clk);
            @(negedge clk);
            enable = 0;
            // Check ready eventually goes high
            wait(ready === 1);
            @(negedge clk);
            if (out !== make_inf(1'b0)) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: Expected %h, got %h", make_inf(1'b0), out);
            end
            test_count++;
        end
        
        // Test 10: opa_nan_encoding - NaN input
        begin
            logic [63:0] a, b;
            a = make_nan();
            b = make_normal(1'b0, 11'h3FE, 52'h8000000000000);
            expected_out = make_nan();
            apply_and_wait(a, b, 1'b0, 2'b00);
            check_result(expected_out, "opa_nan_encoding");
        end
        
        // Test 11: opb_nan_encoding - NaN input
        begin
            logic [63:0] a, b;
            a = make_normal(1'b0, 11'h3FE, 52'h8000000000000);
            b = make_nan();
            expected_out = make_nan();
            apply_and_wait(a, b, 1'b0, 2'b00);
            check_result(expected_out, "opb_nan_encoding");
        end
        
        // Test 12: both NaN
        begin
            logic [63:0] a, b;
            a = make_nan();
            b = make_nan();
            expected_out = make_nan();
            apply_and_wait(a, b, 1'b0, 2'b00);
            check_result(expected_out, "both_nan");
        end
        
        // Test 13: infinity with different rounding modes
        begin
            logic [63:0] a, b;
            a = make_inf(1'b0);
            b = make_normal(1'b0, 11'h3FE, 52'h8000000000000);
            expected_out = make_inf(1'b0);
            apply_and_wait(a, b, 1'b0, 2'b01); // round towards zero
            check_result(expected_out, "infinity rmode=01");
            apply_and_wait(a, b, 1'b0, 2'b10); // round towards +inf
            check_result(expected_out, "infinity rmode=10");
            apply_and_wait(a, b, 1'b0, 2'b11); // round towards -inf
            check_result(expected_out, "infinity rmode=11");
        end
        
        // Test 14: infinity with subtraction operation
        begin
            logic [63:0] a, b;
            a = make_inf(1'b0);
            b = make_normal(1'b0, 11'h3FE, 52'h8000000000000);
            expected_out = make_inf(1'b0);
            apply_and_wait(a, b, 1'b1, 2'b00);
            check_result(expected_out, "infinity subtraction");
        end
        
        // Test 15: negative infinity with subtraction
        begin
            logic [63:0] a, b;
            a = make_inf(1'b1);
            b = make_normal(1'b0, 11'h3FE, 52'h8000000000000);
            expected_out = make_inf(1'b1);
            apply_and_wait(a, b, 1'b1, 2'b00);
            check_result(expected_out, "negative infinity subtraction");
        end
        
        // Test 16: infinity - negative infinity (should be +inf)
        begin
            logic [63:0] a, b;
            a = make_inf(1'b0);
            b = make_inf(1'b1);
            expected_out = make_inf(1'b0);
            apply_and_wait(a, b, 1'b1, 2'b00);
            check_result(expected_out, "infinity minus negative infinity");
        end
        
        // Test 17: negative infinity - positive infinity (should be -inf)
        begin
            logic [63:0] a, b;
            a = make_inf(1'b1);
            b = make_inf(1'b0);
            expected_out = make_inf(1'b1);
            apply_and_wait(a, b, 1'b1, 2'b00);
            check_result(expected_out, "negative infinity minus infinity");
        end
        
        // Test 18: infinity with zero
        begin
            logic [63:0] a, b;
            a = make_inf(1'b0);
            b = 64'h0; // positive zero
            expected_out = make_inf(1'b0);
            apply_and_wait(a, b, 1'b0, 2'b00);
            check_result(expected_out, "infinity plus zero");
        end
        
        // Test 19: negative infinity with zero
        begin
            logic [63:0] a, b;
            a = make_inf(1'b1);
            b = 64'h0;
            expected_out = make_inf(1'b1);
            apply_and_wait(a, b, 1'b0, 2'b00);
            check_result(expected_out, "negative infinity plus zero");
        end
        
        // Test 20: infinity with subnormal number
        begin
            logic [63:0] a, b;
            a = make_inf(1'b0);
            b = 64'h0000000000000001; // smallest subnormal
            expected_out = make_inf(1'b0);
            apply_and_wait(a, b, 1'b0, 2'b00);
            check_result(expected_out, "infinity plus subnormal");
        end
        
        $display("PASS: [REQ_SPECIAL_CASE_INFINITY]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] Testbench timeout");
    end

endmodule
