`timescale 1ns/1ps

module tb_REQ_OPERAND_ALIGNMENT;
    // DUT interface
    reg clk, rst, enable, fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa, opb;
    wire [63:0] out;
    wire ready;
    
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
    
    // Test control
    integer test_count = 0;
    
    // Task to apply stimulus and wait for result
    task apply_and_wait;
        input [63:0] a;
        input [63:0] b;
        input op;
        input [1:0] rm;
        output [63:0] result;
        integer wait_count;
        begin
            // Drive stimulus at negedge
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            rmode = rm;
            enable = 1;
            
            // Wait for ready with timeout
            wait_count = 0;
            while (ready !== 1) begin
                @(posedge clk);
                wait_count = wait_count + 1;
                if (wait_count > 100) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Timeout waiting for ready");
                end
            end
            
            // Sample result at next posedge after ready is stable
            @(posedge clk);
            @(negedge clk);
            result = out;
            
            // Deassert enable
            enable = 0;
            
            // Wait for ready to deassert
            wait_count = 0;
            while (ready !== 0) begin
                @(posedge clk);
                wait_count = wait_count + 1;
                if (wait_count > 100) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Timeout waiting for ready deassert");
                end
            end
        end
    endtask
    
    // Helper function to create double-precision floating point
    function [63:0] make_double;
        input sign;
        input [10:0] exponent;
        input [51:0] mantissa;
        begin
            make_double = {sign, exponent, mantissa};
        end
    endfunction
    
    // Test 1: alignment_shift - different exponents, smaller mantissa shifted
    task test_alignment_shift;
        reg [63:0] a, b, result;
        begin
            // 1.5 (0x3FF8000000000000) + 1.0 (0x3FF0000000000000)
            // Exponents: 1023 and 1022, diff = 1
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h3FF0000000000000; // 1.0
            apply_and_wait(a, b, 0, 2'b00, result);
            
            // Expected: 2.5 = 0x4004000000000000
            if (result !== 64'h4004000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] alignment_shift test failed: expected 0x4004000000000000, got 0x%h", result);
            end
            test_count = test_count + 1;
            
            // Test with larger exponent difference
            // 1.0 + 0.5 = 1.5
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3FE0000000000000; // 0.5
            apply_and_wait(a, b, 0, 2'b00, result);
            
            if (result !== 64'h3FF8000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] alignment_shift test failed: expected 0x3FF8000000000000, got 0x%h", result);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: no_alignment_shift - equal exponents
    task test_no_alignment_shift;
        reg [63:0] a, b, result;
        begin
            // 1.5 + 1.5 = 3.0
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h3FF8000000000000; // 1.5
            apply_and_wait(a, b, 0, 2'b00, result);
            
            if (result !== 64'h4008000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] no_alignment_shift test failed: expected 0x4008000000000000, got 0x%h", result);
            end
            test_count = test_count + 1;
            
            // 1.0 + 1.0 = 2.0
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3FF0000000000000; // 1.0
            apply_and_wait(a, b, 0, 2'b00, result);
            
            if (result !== 64'h4000000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] no_alignment_shift test failed: expected 0x4000000000000000, got 0x%h", result);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: bits_shifted_out - mantissa bits lost during alignment
    task test_bits_shifted_out;
        reg [63:0] a, b, result;
        begin
            // 1.0 + 1.0e-10 (small number with many bits shifted out)
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3DDB7CDFD9D7BDBA; // ~1e-10
            apply_and_wait(a, b, 0, 2'b00, result);
            
            // Expected result should be close to 1.0
            // Check that result is 1.0 (rounding may cause slight difference)
            if (result !== 64'h3FF0000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] bits_shifted_out test failed: expected 0x3FF0000000000000, got 0x%h", result);
            end
            test_count = test_count + 1;
            
            // Test with subtraction where bits shifted out matter
            // 1.0 - 1.0e-10
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3DDB7CDFD9D7BDBA; // ~1e-10
            apply_and_wait(a, b, 1, 2'b00, result);
            
            // Expected result should be close to 1.0
            if (result !== 64'h3FEFFFFFFFFFFFFF) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] bits_shifted_out test failed: expected 0x3FEFFFFFFFFFFFFF, got 0x%h", result);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: no_bits_shifted_out - exact alignment
    task test_no_bits_shifted_out;
        reg [63:0] a, b, result;
        begin
            // 1.0 + 0.5 = 1.5 (exact alignment, no bits lost)
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3FE0000000000000; // 0.5
            apply_and_wait(a, b, 0, 2'b00, result);
            
            if (result !== 64'h3FF8000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] no_bits_shifted_out test failed: expected 0x3FF8000000000000, got 0x%h", result);
            end
            test_count = test_count + 1;
            
            // 2.0 + 1.0 = 3.0
            a = 64'h4000000000000000; // 2.0
            b = 64'h3FF0000000000000; // 1.0
            apply_and_wait(a, b, 0, 2'b00, result);
            
            if (result !== 64'h4008000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] no_bits_shifted_out test failed: expected 0x4008000000000000, got 0x%h", result);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: small_operand_zero_exponent - one operand has zero exponent
    task test_small_operand_zero_exponent;
        reg [63:0] a, b, result;
        begin
            // 1.0 + 0.0 = 1.0
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h0000000000000000; // 0.0
            apply_and_wait(a, b, 0, 2'b00, result);
            
            if (result !== 64'h3FF0000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] small_operand_zero_exponent test failed: expected 0x3FF0000000000000, got 0x%h", result);
            end
            test_count = test_count + 1;
            
            // 0.0 + 1.0 = 1.0
            a = 64'h0000000000000000; // 0.0
            b = 64'h3FF0000000000000; // 1.0
            apply_and_wait(a, b, 0, 2'b00, result);
            
            if (result !== 64'h3FF0000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] small_operand_zero_exponent test failed: expected 0x3FF0000000000000, got 0x%h", result);
            end
            test_count = test_count + 1;
            
            // 1.0 - 0.0 = 1.0
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h0000000000000000; // 0.0
            apply_and_wait(a, b, 1, 2'b00, result);
            
            if (result !== 64'h3FF0000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] small_operand_zero_exponent test failed: expected 0x3FF0000000000000, got 0x%h", result);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: small_operand_nonzero_exponent - both operands have nonzero exponents
    task test_small_operand_nonzero_exponent;
        reg [63:0] a, b, result;
        begin
            // 1.5 + 1.25 = 2.75
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h3FF4000000000000; // 1.25
            apply_and_wait(a, b, 0, 2'b00, result);
            
            if (result !== 64'h4006000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] small_operand_nonzero_exponent test failed: expected 0x4006000000000000, got 0x%h", result);
            end
            test_count = test_count + 1;
            
            // 1.0 - 0.5 = 0.5
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3FE0000000000000; // 0.5
            apply_and_wait(a, b, 1, 2'b00, result);
            
            if (result !== 64'h3FE0000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] small_operand_nonzero_exponent test failed: expected 0x3FE0000000000000, got 0x%h", result);
            end
            test_count = test_count + 1;
            
            // 2.0 + 0.25 = 2.25
            a = 64'h4000000000000000; // 2.0
            b = 64'h3FD0000000000000; // 0.25
            apply_and_wait(a, b, 0, 2'b00, result);
            
            if (result !== 64'h4002000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] small_operand_nonzero_exponent test failed: expected 0x4002000000000000, got 0x%h", result);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        
        // Reset sequence
        @(negedge clk);
        @(posedge clk);
        @(negedge clk);
        rst = 0;
        @(posedge clk);
        @(negedge clk);
        
        // Run all tests
        test_alignment_shift;
        test_no_alignment_shift;
        test_bits_shifted_out;
        test_no_bits_shifted_out;
        test_small_operand_zero_exponent;
        test_small_operand_nonzero_exponent;
        
        // Report results
        $display("PASS: [REQ_OPERAND_ALIGNMENT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Testbench timeout");
    end

endmodule
