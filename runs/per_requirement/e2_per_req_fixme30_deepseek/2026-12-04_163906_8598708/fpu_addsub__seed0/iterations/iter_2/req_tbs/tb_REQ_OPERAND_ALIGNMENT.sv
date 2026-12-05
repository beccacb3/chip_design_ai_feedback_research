`timescale 1ns/1ps

module tb_REQ_OPERAND_ALIGNMENT;
    // DUT interface signals
    logic clk = 0;
    logic rst = 0;
    logic enable = 0;
    logic fpu_op = 0;
    logic [1:0] rmode = 2'b00;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
    // Testbench control
    integer test_count = 0;
    
    // Clock generation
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
    
    // Task to apply stimulus and wait for result
    task apply_and_wait;
        input [63:0] a;
        input [63:0] b;
        input op;
        input [1:0] rm;
        integer wait_count;
        begin
            // Drive stimulus on negedge
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            rmode = rm;
            enable = 1;
            
            // Wait for ready while keeping enable asserted
            wait_count = 0;
            while (ready !== 1) begin
                @(posedge clk);
                wait_count++;
                if (wait_count > 100) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Timeout waiting for ready");
                end
            end
            
            // Sample output on negedge after ready
            @(negedge clk);
            
            // Deassert enable and wait for pipeline to drain
            enable = 0;
            
            // Wait for ready to deassert with more tolerance
            wait_count = 0;
            while (ready !== 0) begin
                @(posedge clk);
                wait_count++;
                if (wait_count > 20) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Ready did not deassert");
                end
            end
            
            // Wait for pipeline to fully settle
            @(negedge clk);
            @(negedge clk);
        end
    endtask
    
    // Test 1: alignment_shift - different exponents, need alignment
    task test_alignment_shift;
        begin
            $display("Test: alignment_shift");
            // 1.5 (0x3FF8000000000000) + 0.75 (0x3FE8000000000000)
            // Exponents differ by 1, smaller mantissa needs shift
            apply_and_wait(64'h3FF8000000000000, 64'h3FE8000000000000, 0, 2'b00);
            // Expected: 2.25 (0x4002000000000000)
            if (out !== 64'h4002000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] alignment_shift: expected 0x4002000000000000, got 0x%h", out);
            end
            test_count++;
        end
    endtask
    
    // Test 2: no_alignment_shift - equal exponents
    task test_no_alignment_shift;
        begin
            $display("Test: no_alignment_shift");
            // 1.5 (0x3FF8000000000000) + 1.5 (0x3FF8000000000000)
            // Equal exponents, no shift needed
            apply_and_wait(64'h3FF8000000000000, 64'h3FF8000000000000, 0, 2'b00);
            // Expected: 3.0 (0x4008000000000000)
            if (out !== 64'h4008000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] no_alignment_shift: expected 0x4008000000000000, got 0x%h", out);
            end
            test_count++;
        end
    endtask
    
    // Test 3: bits_shifted_out - large exponent difference
    task test_bits_shifted_out;
        begin
            $display("Test: bits_shifted_out");
            // 1.0 (0x3FF0000000000000) + 1.0e-10 (0x3DDB7CDFD9D7BDBB)
            // Large exponent difference, many bits shifted out
            apply_and_wait(64'h3FF0000000000000, 64'h3DDB7CDFD9D7BDBB, 0, 2'b00);
            // Expected: 1.0 (0x3FF0000000000000) - small operand effectively zero
            if (out !== 64'h3FF0000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] bits_shifted_out: expected 0x3FF0000000000000, got 0x%h", out);
            end
            test_count++;
        end
    endtask
    
    // Test 4: no_bits_shifted_out - small exponent difference
    task test_no_bits_shifted_out;
        begin
            $display("Test: no_bits_shifted_out");
            // 1.5 (0x3FF8000000000000) + 1.25 (0x3FF4000000000000)
            // Small exponent difference, no bits lost
            apply_and_wait(64'h3FF8000000000000, 64'h3FF4000000000000, 0, 2'b00);
            // Expected: 2.75 (0x4006000000000000)
            if (out !== 64'h4006000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] no_bits_shifted_out: expected 0x4006000000000000, got 0x%h", out);
            end
            test_count++;
        end
    endtask
    
    // Test 5: small_operand_zero_exponent - one operand has zero exponent
    task test_small_operand_zero_exponent;
        begin
            $display("Test: small_operand_zero_exponent");
            // 1.0 (0x3FF0000000000000) + 0.0 (0x0000000000000000)
            // Zero exponent operand, no alignment needed
            apply_and_wait(64'h3FF0000000000000, 64'h0000000000000000, 0, 2'b00);
            // Expected: 1.0 (0x3FF0000000000000)
            if (out !== 64'h3FF0000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] small_operand_zero_exponent: expected 0x3FF0000000000000, got 0x%h", out);
            end
            test_count++;
        end
    endtask
    
    // Test 6: small_operand_nonzero_exponent - both operands have nonzero exponents
    task test_small_operand_nonzero_exponent;
        begin
            $display("Test: small_operand_nonzero_exponent");
            // 2.0 (0x4000000000000000) + 1.0 (0x3FF0000000000000)
            // Both nonzero exponents, need alignment
            apply_and_wait(64'h4000000000000000, 64'h3FF0000000000000, 0, 2'b00);
            // Expected: 3.0 (0x4008000000000000)
            if (out !== 64'h4008000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] small_operand_nonzero_exponent: expected 0x4008000000000000, got 0x%h", out);
            end
            test_count++;
        end
    endtask
    
    // Additional edge case: subtraction with alignment
    task test_subtraction_alignment;
        begin
            $display("Test: subtraction_alignment");
            // 2.0 (0x4000000000000000) - 1.0 (0x3FF0000000000000)
            apply_and_wait(64'h4000000000000000, 64'h3FF0000000000000, 1, 2'b00);
            // Expected: 1.0 (0x3FF0000000000000)
            if (out !== 64'h3FF0000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] subtraction_alignment: expected 0x3FF0000000000000, got 0x%h", out);
            end
            test_count++;
        end
    endtask
    
    // Additional edge case: large exponent difference with subtraction
    task test_large_diff_subtraction;
        begin
            $display("Test: large_diff_subtraction");
            // 1.0 (0x3FF0000000000000) - 1.0e-10 (0x3DDB7CDFD9D7BDBB)
            apply_and_wait(64'h3FF0000000000000, 64'h3DDB7CDFD9D7BDBB, 1, 2'b00);
            // Expected: 1.0 (0x3FF0000000000000)
            if (out !== 64'h3FF0000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] large_diff_subtraction: expected 0x3FF0000000000000, got 0x%h", out);
            end
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 0;
        rmode = 2'b00;
        
        // Reset sequence
        repeat (2) @(negedge clk);
        rst = 0;
        repeat (2) @(negedge clk);
        
        // Run all tests
        test_alignment_shift();
        test_no_alignment_shift();
        test_bits_shifted_out();
        test_no_bits_shifted_out();
        test_small_operand_zero_exponent();
        test_small_operand_nonzero_exponent();
        test_subtraction_alignment();
        test_large_diff_subtraction();
        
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
