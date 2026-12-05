`timescale 1ns/1ps

module tb_REQ_OPERAND_ALIGNMENT;
    // DUT interface
    logic clk, rst, enable, fpu_op;
    logic [1:0] rmode;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
    // Testbench control
    integer test_count = 0;
    integer errors = 0;
    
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
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Helper function to create double-precision floating point
    function [63:0] make_double;
        input sign;
        input [10:0] exponent;
        input [51:0] mantissa;
        begin
            make_double = {sign, exponent, mantissa};
        end
    endfunction
    
    // Helper function to extract exponent
    function [10:0] get_exponent;
        input [63:0] value;
        begin
            get_exponent = value[62:52];
        end
    endfunction
    
    // Helper function to extract mantissa
    function [51:0] get_mantissa;
        input [63:0] value;
        begin
            get_mantissa = value[51:0];
        end
    endfunction
    
    // Helper function to extract sign
    function get_sign;
        input [63:0] value;
        begin
            get_sign = value[63];
        end
    endfunction
    
    // Task to apply stimulus and wait for result
    task apply_and_wait;
        input [63:0] a;
        input [63:0] b;
        input op;
        input [1:0] rm;
        input [63:0] expected;
        input string test_name;
        begin
            // Apply stimulus
            @(negedge clk);
            enable <= 1;
            opa <= a;
            opb <= b;
            fpu_op <= op;
            rmode <= rm;
            
            // Wait for ready
            wait(ready === 1);
            @(negedge clk);
            
            // Check result
            if (out !== expected) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] %s: Expected %h, got %h", test_name, expected, out);
            end
            
            // Deassert enable
            enable <= 0;
            @(negedge clk);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 1: alignment_shift - different exponents, need alignment
    task test_alignment_shift;
        reg [63:0] a, b, expected;
        begin
            // 1.5 (0x3FF8000000000000) + 0.75 (0x3FE8000000000000) = 2.25 (0x4002000000000000)
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h3FE8000000000000; // 0.75
            expected = 64'h4002000000000000; // 2.25
            apply_and_wait(a, b, 0, 2'b00, expected, "alignment_shift basic");
            
            // 1.0 (0x3FF0000000000000) + 0.5 (0x3FE0000000000000) = 1.5 (0x3FF8000000000000)
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3FE0000000000000; // 0.5
            expected = 64'h3FF8000000000000; // 1.5
            apply_and_wait(a, b, 0, 2'b00, expected, "alignment_shift 1.0+0.5");
            
            // 2.0 (0x4000000000000000) + 0.25 (0x3FD0000000000000) = 2.25 (0x4002000000000000)
            a = 64'h4000000000000000; // 2.0
            b = 64'h3FD0000000000000; // 0.25
            expected = 64'h4002000000000000; // 2.25
            apply_and_wait(a, b, 0, 2'b00, expected, "alignment_shift 2.0+0.25");
        end
    endtask
    
    // Test 2: no_alignment_shift - same exponents, no shift needed
    task test_no_alignment_shift;
        reg [63:0] a, b, expected;
        begin
            // 1.5 (0x3FF8000000000000) + 1.5 (0x3FF8000000000000) = 3.0 (0x4008000000000000)
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h3FF8000000000000; // 1.5
            expected = 64'h4008000000000000; // 3.0
            apply_and_wait(a, b, 0, 2'b00, expected, "no_alignment_shift equal");
            
            // 1.0 (0x3FF0000000000000) + 1.0 (0x3FF0000000000000) = 2.0 (0x4000000000000000)
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3FF0000000000000; // 1.0
            expected = 64'h4000000000000000; // 2.0
            apply_and_wait(a, b, 0, 2'b00, expected, "no_alignment_shift 1.0+1.0");
            
            // 2.5 (0x4004000000000000) + 2.5 (0x4004000000000000) = 5.0 (0x4014000000000000)
            a = 64'h4004000000000000; // 2.5
            b = 64'h4004000000000000; // 2.5
            expected = 64'h4014000000000000; // 5.0
            apply_and_wait(a, b, 0, 2'b00, expected, "no_alignment_shift 2.5+2.5");
        end
    endtask
    
    // Test 3: bits_shifted_out - large exponent difference, bits lost
    task test_bits_shifted_out;
        reg [63:0] a, b, expected;
        begin
            // 1.0 (0x3FF0000000000000) + 1e-10 (0x3DDB7CDFD9D7BDBA) ≈ 1.0 (rounding)
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3DDB7CDFD9D7BDBA; // ~1e-10
            expected = 64'h3FF0000000000000; // 1.0 (rounds to 1.0)
            apply_and_wait(a, b, 0, 2'b00, expected, "bits_shifted_out small addition");
            
            // 1.0 (0x3FF0000000000000) + 1e-20 (0x3B90000000000000) = 1.0
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3B90000000000000; // ~1e-20
            expected = 64'h3FF0000000000000; // 1.0
            apply_and_wait(a, b, 0, 2'b00, expected, "bits_shifted_out very small");
            
            // 1.0 (0x3FF0000000000000) - 1e-10 (0x3DDB7CDFD9D7BDBA) ≈ 1.0
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3DDB7CDFD9D7BDBA; // ~1e-10
            expected = 64'h3FF0000000000000; // 1.0
            apply_and_wait(a, b, 1, 2'b00, expected, "bits_shifted_out subtraction");
        end
    endtask
    
    // Test 4: no_bits_shifted_out - small exponent difference, no bits lost
    task test_no_bits_shifted_out;
        reg [63:0] a, b, expected;
        begin
            // 1.5 (0x3FF8000000000000) + 1.25 (0x3FF4000000000000) = 2.75 (0x4006000000000000)
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h3FF4000000000000; // 1.25
            expected = 64'h4006000000000000; // 2.75
            apply_and_wait(a, b, 0, 2'b00, expected, "no_bits_shifted_out 1.5+1.25");
            
            // 1.0 (0x3FF0000000000000) + 0.75 (0x3FE8000000000000) = 1.75 (0x3FFC000000000000)
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3FE8000000000000; // 0.75
            expected = 64'h3FFC000000000000; // 1.75
            apply_and_wait(a, b, 0, 2'b00, expected, "no_bits_shifted_out 1.0+0.75");
            
            // 2.0 (0x4000000000000000) + 1.5 (0x3FF8000000000000) = 3.5 (0x400C000000000000)
            a = 64'h4000000000000000; // 2.0
            b = 64'h3FF8000000000000; // 1.5
            expected = 64'h400C000000000000; // 3.5
            apply_and_wait(a, b, 0, 2'b00, expected, "no_bits_shifted_out 2.0+1.5");
        end
    endtask
    
    // Test 5: small_operand_zero_exponent - one operand has zero exponent
    task test_small_operand_zero_exponent;
        reg [63:0] a, b, expected;
        begin
            // 1.0 (0x3FF0000000000000) + 0.0 (0x0000000000000000) = 1.0
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h0000000000000000; // 0.0
            expected = 64'h3FF0000000000000; // 1.0
            apply_and_wait(a, b, 0, 2'b00, expected, "small_operand_zero_exponent 1.0+0.0");
            
            // 0.0 (0x0000000000000000) + 1.0 (0x3FF0000000000000) = 1.0
            a = 64'h0000000000000000; // 0.0
            b = 64'h3FF0000000000000; // 1.0
            expected = 64'h3FF0000000000000; // 1.0
            apply_and_wait(a, b, 0, 2'b00, expected, "small_operand_zero_exponent 0.0+1.0");
            
            // 2.0 (0x4000000000000000) + 0.0 (0x0000000000000000) = 2.0
            a = 64'h4000000000000000; // 2.0
            b = 64'h0000000000000000; // 0.0
            expected = 64'h4000000000000000; // 2.0
            apply_and_wait(a, b, 0, 2'b00, expected, "small_operand_zero_exponent 2.0+0.0");
        end
    endtask
    
    // Test 6: small_operand_nonzero_exponent - both operands have nonzero exponents
    task test_small_operand_nonzero_exponent;
        reg [63:0] a, b, expected;
        begin
            // 1.5 (0x3FF8000000000000) + 0.5 (0x3FE0000000000000) = 2.0 (0x4000000000000000)
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h3FE0000000000000; // 0.5
            expected = 64'h4000000000000000; // 2.0
            apply_and_wait(a, b, 0, 2'b00, expected, "small_operand_nonzero_exponent 1.5+0.5");
            
            // 2.5 (0x4004000000000000) + 1.5 (0x3FF8000000000000) = 4.0 (0x4010000000000000)
            a = 64'h4004000000000000; // 2.5
            b = 64'h3FF8000000000000; // 1.5
            expected = 64'h4010000000000000; // 4.0
            apply_and_wait(a, b, 0, 2'b00, expected, "small_operand_nonzero_exponent 2.5+1.5");
            
            // 3.0 (0x4008000000000000) + 2.0 (0x4000000000000000) = 5.0 (0x4014000000000000)
            a = 64'h4008000000000000; // 3.0
            b = 64'h4000000000000000; // 2.0
            expected = 64'h4014000000000000; // 5.0
            apply_and_wait(a, b, 0, 2'b00, expected, "small_operand_nonzero_exponent 3.0+2.0");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        
        // Reset sequence
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Run all tests
        test_alignment_shift();
        test_no_alignment_shift();
        test_bits_shifted_out();
        test_no_bits_shifted_out();
        test_small_operand_zero_exponent();
        test_small_operand_nonzero_exponent();
        
        // All tests passed
        $display("PASS: [REQ_OPERAND_ALIGNMENT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Testbench timeout");
    end

endmodule
