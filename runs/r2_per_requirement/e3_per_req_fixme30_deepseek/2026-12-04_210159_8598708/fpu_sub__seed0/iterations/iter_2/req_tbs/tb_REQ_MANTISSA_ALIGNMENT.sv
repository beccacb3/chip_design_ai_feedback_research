module tb_REQ_MANTISSA_ALIGNMENT;
    // DUT interface signals
    logic clk, rst, enable;
    logic [63:0] opa, opb;
    logic [2:0] fpu_op;
    logic sign;
    logic [55:0] diff_2;
    logic [10:0] exponent_2;
    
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
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Task to apply stimulus and wait for result (longer pipeline wait)
    task apply_stimulus;
        input [63:0] a, b;
        input [2:0] op;
        begin
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            // Wait for pipeline to complete (assume 10 cycles for safety)
            repeat (10) @(posedge clk);
            @(negedge clk);
            enable = 0;
            #1; // Small delay for output settling
        end
    endtask
    
    // Task to check result
    task check_result;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input expected_sign;
        input string test_name;
        begin
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] %s: diff_2 mismatch. Expected %h, got %h", 
                       test_name, expected_diff, diff_2);
            end
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] %s: exponent_2 mismatch. Expected %h, got %h", 
                       test_name, expected_exp, exponent_2);
            end
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] %s: sign mismatch. Expected %b, got %b", 
                       test_name, expected_sign, sign);
            end
            test_count++;
        end
    endtask
    
    // Helper function to construct IEEE 754 double
    function [63:0] make_double;
        input sign_bit;
        input [10:0] exp;
        input [51:0] mantissa;
        begin
            make_double = {sign_bit, exp, mantissa};
        end
    endfunction
    
    // Test scenarios
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        opa = 0;
        opb = 0;
        fpu_op = 0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: both_normalized - simple subtraction with equal exponents
        // 1.5 - 0.5 = 1.0
        // opa = 1.5 = 0x3FF8000000000000
        // opb = 0.5 = 0x3FE0000000000000
        begin
            logic [63:0] a, b;
            a = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            b = make_double(0, 11'h3FE, 52'h8000000000000); // 0.5
            apply_stimulus(a, b, 3'b000);
            // Expected: 1.0 with exponent 0x3FF, mantissa 0x8000000000000
            // diff_2 is 56-bit: implicit 1 + 52-bit mantissa + 2 zeros = 0x80000000000000
            check_result(56'h80000000000000, 11'h3FF, 0, "both_normalized");
        end
        
        // Test 2: large_denormal - larger operand is denormalized
        // Denormalized: exponent=0, mantissa=0x0000000000001 (smallest denormal)
        // Normalized: 1.0 (exponent=0x3FF)
        // 1.0 - denormal ≈ 1.0
        begin
            logic [63:0] a, b;
            a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            b = make_double(0, 11'h000, 52'h0000000000001); // denormal
            apply_stimulus(a, b, 3'b000);
            // Expected: 1.0 with exponent 0x3FF, mantissa 0x8000000000000
            check_result(56'h80000000000000, 11'h3FF, 0, "large_denormal");
        end
        
        // Test 3: small_denormal - smaller operand is denormalized
        // 1.0 - denormal ≈ 1.0
        begin
            logic [63:0] a, b;
            a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            b = make_double(0, 11'h000, 52'h0000000000001); // denormal
            apply_stimulus(a, b, 3'b000);
            // Expected: 1.0 with exponent 0x3FF, mantissa 0x8000000000000
            check_result(56'h80000000000000, 11'h3FF, 0, "small_denormal");
        end
        
        // Test 4: shift_makes_subtrahend_zero
        // Large exponent difference causes subtrahend to shift to zero
        // 1.0 - 2^-100 (denormal) = 1.0
        begin
            logic [63:0] a, b;
            a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            b = make_double(0, 11'h000, 52'h0000000000001); // very small denormal
            apply_stimulus(a, b, 3'b000);
            // Expected: 1.0 with exponent 0x3FF, mantissa 0x8000000000000
            check_result(56'h80000000000000, 11'h3FF, 0, "shift_makes_subtrahend_zero");
        end
        
        // Test 5: shift_does_not_zero_subtrahend
        // Small exponent difference, subtrahend remains non-zero
        // 1.5 - 1.0 = 0.5
        begin
            logic [63:0] a, b;
            a = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            b = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            apply_stimulus(a, b, 3'b000);
            // Expected: 0.5 with exponent 0x3FE, mantissa 0x8000000000000
            check_result(56'h80000000000000, 11'h3FE, 0, "shift_does_not_zero_subtrahend");
        end
        
        // Additional edge case: negative result
        // 0.5 - 1.5 = -1.0
        begin
            logic [63:0] a, b;
            a = make_double(0, 11'h3FE, 52'h8000000000000); // 0.5
            b = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            apply_stimulus(a, b, 3'b000);
            // Expected: -1.0 with exponent 0x3FF, mantissa 0x8000000000000
            check_result(56'h80000000000000, 11'h3FF, 1, "negative_result");
        end
        
        // Test with fpu_op variations
        // Test with fpu_op = 1
        begin
            logic [63:0] a, b;
            a = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            b = make_double(0, 11'h3FE, 52'h8000000000000); // 0.5
            apply_stimulus(a, b, 3'b001);
            // Expected: 1.0 with exponent 0x3FF, mantissa 0x8000000000000
            check_result(56'h80000000000000, 11'h3FF, 0, "fpu_op_variation");
        end
        
        // Test with fpu_op = 7 (max value)
        begin
            logic [63:0] a, b;
            a = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            b = make_double(0, 11'h3FE, 52'h8000000000000); // 0.5
            apply_stimulus(a, b, 3'b111);
            // Expected: 1.0 with exponent 0x3FF, mantissa 0x8000000000000
            check_result(56'h80000000000000, 11'h3FF, 0, "fpu_op_max");
        end
        
        // Test reset behavior
        begin
            @(negedge clk);
            rst = 1;
            @(negedge clk);
            rst = 0;
            @(negedge clk);
            if (diff_2 !== 0 || exponent_2 !== 0 || sign !== 0) begin
                $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Reset values not cleared");
            end
            test_count++;
        end
        
        // Test enable=0 does not change outputs
        begin
            logic [63:0] a, b;
            logic [55:0] prev_diff;
            logic [10:0] prev_exp;
            logic prev_sign;
            
            a = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            b = make_double(0, 11'h3FE, 52'h8000000000000); // 0.5
            apply_stimulus(a, b, 3'b000);
            prev_diff = diff_2;
            prev_exp = exponent_2;
            prev_sign = sign;
            
            // Now disable and apply new inputs
            @(negedge clk);
            enable = 0;
            opa = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            opb = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            repeat (10) @(posedge clk);
            @(negedge clk);
            
            if (diff_2 !== prev_diff || exponent_2 !== prev_exp || sign !== prev_sign) begin
                $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Outputs changed when enable=0");
            end
            test_count++;
        end
        
        // All tests passed
        $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
        $finish;
    end
    
endmodule
