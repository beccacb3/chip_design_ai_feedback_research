`timescale 1ns/1ps

module tb_REQ_ROUNDING_MODES;
    // DUT signals
    logic clk, rst, enable, fpu_op;
    logic [1:0] rmode;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
    // Testbench control
    integer test_count = 0;
    integer error_count = 0;
    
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
    
    // Helper function to extract sign, exponent, mantissa
    function automatic logic get_sign(input logic [63:0] val);
        return val[63];
    endfunction
    
    function automatic logic [10:0] get_exponent(input logic [63:0] val);
        return val[62:52];
    endfunction
    
    function automatic logic [51:0] get_mantissa(input logic [63:0] val);
        return val[51:0];
    endfunction
    
    // Helper function to check if value is NaN
    function automatic logic is_nan(input logic [63:0] val);
        return (get_exponent(val) == 11'h7FF) && (get_mantissa(val) != 0);
    endfunction
    
    // Helper function to check if value is infinity
    function automatic logic is_inf(input logic [63:0] val);
        return (get_exponent(val) == 11'h7FF) && (get_mantissa(val) == 0);
    endfunction
    
    // Helper function to check if value is zero
    function automatic logic is_zero(input logic [63:0] val);
        return (get_exponent(val) == 0) && (get_mantissa(val) == 0);
    endfunction
    
    // Task to apply reset
    task automatic apply_reset();
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    endtask
    
    // Task to wait for ready
    task automatic wait_for_ready();
        integer wait_count;
        wait_count = 0;
        while (!ready && wait_count < 100) begin
            @(posedge clk);
            wait_count++;
        end
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Timeout waiting for ready signal");
        end
    endtask
    
    // Task to perform operation and check result
    task automatic check_operation(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic op,
        input logic [1:0] mode,
        input logic [63:0] expected
    );
        begin
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            rmode = mode;
            enable = 1;
            @(negedge clk);
            enable = 0;
            wait_for_ready();
            @(negedge clk);
            if (out !== expected) begin
                $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Operation mismatch: opa=%h opb=%h op=%b mode=%b expected=%h got=%h", 
                       a, b, op, mode, expected, out);
            end
            test_count++;
        end
    endtask
    
    // Task to test rounding modes with specific values
    task automatic test_rounding_modes();
        logic [63:0] a, b, expected;
        
        // Test 1: Round to nearest even - 1.5 + 1.5 = 3.0 (exact)
        a = 64'h3FF8000000000000; // 1.5
        b = 64'h3FF8000000000000; // 1.5
        expected = 64'h4008000000000000; // 3.0
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 2: Round to nearest even - 1.0 + 2.0 = 3.0 (exact)
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h4000000000000000; // 2.0
        expected = 64'h4008000000000000; // 3.0
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 3: Round toward zero - 1.0 + 0.1 = 1.1 (rounds down)
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FB999999999999A; // 0.1
        expected = 64'h3FF199999999999A; // 1.1
        check_operation(a, b, 0, 2'b01, expected);
        
        // Test 4: Round toward positive infinity - 1.0 + 0.1 = 1.1 (rounds up)
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FB999999999999A; // 0.1
        expected = 64'h3FF199999999999A; // 1.1
        check_operation(a, b, 0, 2'b10, expected);
        
        // Test 5: Round toward negative infinity - 1.0 + 0.1 = 1.1 (rounds down)
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FB999999999999A; // 0.1
        expected = 64'h3FF199999999999A; // 1.1
        check_operation(a, b, 0, 2'b11, expected);
        
        // Test 6: Round to nearest even - 2.5 + 2.5 = 5.0 (exact)
        a = 64'h4004000000000000; // 2.5
        b = 64'h4004000000000000; // 2.5
        expected = 64'h4014000000000000; // 5.0
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 7: Round to nearest even - 0.1 + 0.2 = 0.3 (rounding needed)
        a = 64'h3FB999999999999A; // 0.1
        b = 64'h3FC999999999999A; // 0.2
        expected = 64'h3FD3333333333333; // 0.3
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 8: Round toward zero - 0.1 + 0.2 = 0.3 (rounds down)
        a = 64'h3FB999999999999A; // 0.1
        b = 64'h3FC999999999999A; // 0.2
        expected = 64'h3FD3333333333333; // 0.3
        check_operation(a, b, 0, 2'b01, expected);
        
        // Test 9: Round toward positive infinity - 0.1 + 0.2 = 0.3 (rounds up)
        a = 64'h3FB999999999999A; // 0.1
        b = 64'h3FC999999999999A; // 0.2
        expected = 64'h3FD3333333333334; // 0.3 (rounded up)
        check_operation(a, b, 0, 2'b10, expected);
        
        // Test 10: Round toward negative infinity - 0.1 + 0.2 = 0.3 (rounds down)
        a = 64'h3FB999999999999A; // 0.1
        b = 64'h3FC999999999999A; // 0.2
        expected = 64'h3FD3333333333333; // 0.3
        check_operation(a, b, 0, 2'b11, expected);
        
        // Test 11: Subtraction with rounding - 1.0 - 0.1 = 0.9
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FB999999999999A; // 0.1
        expected = 64'h3FECCCCCCCCCCCCD; // 0.9
        check_operation(a, b, 1, 2'b00, expected);
        
        // Test 12: Subtraction with rounding toward zero
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FB999999999999A; // 0.1
        expected = 64'h3FECCCCCCCCCCCCC; // 0.9 (rounded down)
        check_operation(a, b, 1, 2'b01, expected);
        
        // Test 13: Subtraction with rounding toward positive infinity
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FB999999999999A; // 0.1
        expected = 64'h3FECCCCCCCCCCCCD; // 0.9 (rounded up)
        check_operation(a, b, 1, 2'b10, expected);
        
        // Test 14: Subtraction with rounding toward negative infinity
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FB999999999999A; // 0.1
        expected = 64'h3FECCCCCCCCCCCCC; // 0.9 (rounded down)
        check_operation(a, b, 1, 2'b11, expected);
        
        // Test 15: Large numbers requiring rounding
        a = 64'h7FEFFFFFFFFFFFFF; // Max finite double
        b = 64'h3FF0000000000000; // 1.0
        expected = 64'h7FEFFFFFFFFFFFFF; // Overflow to max finite
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 16: Small numbers requiring rounding
        a = 64'h0000000000000001; // Min subnormal
        b = 64'h0000000000000001; // Min subnormal
        expected = 64'h0000000000000002; // 2 * min subnormal
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 17: Round to nearest even with tie
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FE0000000000000; // 0.5
        expected = 64'h3FF8000000000000; // 1.5
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 18: Round to nearest even with exact tie
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FE0000000000000; // 0.5
        expected = 64'h3FF8000000000000; // 1.5
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 19: Rounding disabled (exact result)
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FF0000000000000; // 1.0
        expected = 64'h4000000000000000; // 2.0
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 20: Rounding with negative numbers
        a = 64'hBFF0000000000000; // -1.0
        b = 64'h3FB999999999999A; // 0.1
        expected = 64'hBFE999999999999A; // -0.9
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 21: Rounding with negative numbers toward zero
        a = 64'hBFF0000000000000; // -1.0
        b = 64'h3FB999999999999A; // 0.1
        expected = 64'hBFE9999999999999; // -0.9 (rounded toward zero)
        check_operation(a, b, 0, 2'b01, expected);
        
        // Test 22: Rounding with negative numbers toward positive infinity
        a = 64'hBFF0000000000000; // -1.0
        b = 64'h3FB999999999999A; // 0.1
        expected = 64'hBFE9999999999999; // -0.9 (rounded up)
        check_operation(a, b, 0, 2'b10, expected);
        
        // Test 23: Rounding with negative numbers toward negative infinity
        a = 64'hBFF0000000000000; // -1.0
        b = 64'h3FB999999999999A; // 0.1
        expected = 64'hBFE999999999999A; // -0.9 (rounded down)
        check_operation(a, b, 0, 2'b11, expected);
        
        // Test 24: Rounding trigger with exact half
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FE0000000000000; // 0.5
        expected = 64'h3FF8000000000000; // 1.5
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 25: Rounding trigger with more than half
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FE0000000000001; // 0.5000000000000001
        expected = 64'h3FF8000000000000; // 1.5 (rounded up)
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 26: Rounding trigger with less than half
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FDFFFFFFFFFFFFF; // 0.4999999999999999
        expected = 64'h3FF7FFFFFFFFFFFF; // 1.4999999999999998
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 27: Rounding disabled with exact result
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FF0000000000000; // 1.0
        expected = 64'h4000000000000000; // 2.0
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 28: Rounding with subnormal numbers
        a = 64'h0000000000000001; // Min subnormal
        b = 64'h0000000000000001; // Min subnormal
        expected = 64'h0000000000000002; // 2 * min subnormal
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 29: Rounding with infinity
        a = 64'h7FF0000000000000; // +inf
        b = 64'h3FF0000000000000; // 1.0
        expected = 64'h7FF0000000000000; // +inf
        check_operation(a, b, 0, 2'b00, expected);
        
        // Test 30: Rounding with NaN
        a = 64'h7FF8000000000000; // NaN
        b = 64'h3FF0000000000000; // 1.0
        expected = 64'h7FF8000000000000; // NaN
        check_operation(a, b, 0, 2'b00, expected);
    endtask
    
    // Main test sequence
    initial begin
        apply_reset();
        test_rounding_modes();
        
        if (error_count == 0) begin
            $display("PASS: [REQ_ROUNDING_MODES]");
            $finish;
        end else begin
            $fatal(1, "FAIL: [REQ_ROUNDING_MODES] %0d tests failed", error_count);
        end
    end
    
endmodule
