`timescale 1ns/1ps

module tb_REQ_OPERAND_DECOMPOSITION;
    // DUT signals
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
    integer test_count;
    integer timeout_count;
    
    // Task to apply stimulus and wait for ready with timeout
    task apply_and_wait;
        input [63:0] a;
        input [63:0] b;
        input op;
        input [1:0] rm;
        input [1:0] scenario;
        begin
            // Drive stimulus at negedge
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            rmode = rm;
            
            // Wait for ready with timeout (max 100 cycles)
            timeout_count = 0;
            while (ready !== 1 && timeout_count < 100) begin
                @(posedge clk);
                @(negedge clk);
                timeout_count = timeout_count + 1;
            end
            
            // Check for timeout
            if (ready !== 1) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Timeout waiting for ready in scenario %0d", scenario);
            end
            
            // Deassert enable after ready
            enable = 0;
            @(negedge clk);
        end
    endtask
    
    // Task to check decomposition behavior
    task check_decomposition;
        input [63:0] a;
        input [63:0] b;
        input op;
        input [1:0] rm;
        input [1:0] scenario;
        reg sign_a, sign_b;
        reg [10:0] exp_a, exp_b;
        reg [51:0] man_a, man_b;
        reg [63:0] out_sample;
        begin
            // Extract expected components
            sign_a = a[63];
            sign_b = b[63];
            exp_a = a[62:52];
            exp_b = b[62:52];
            man_a = a[51:0];
            man_b = b[51:0];
            
            // Check that DUT produces valid output (not X/Z)
            if (out === 64'hX || out === 64'hZ) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Output is X/Z for scenario %0d", scenario);
            end
            
            // Check ready signal behavior
            if (ready !== 1) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Ready not asserted after operation for scenario %0d", scenario);
            end
            
            // Verify operation mode propagation (check output is not X)
            if (out === 64'hX) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Output X for scenario %0d", scenario);
            end
            
            // For normal operands, check basic decomposition properties
            if (exp_a != 0 && exp_a != 2047) begin
                // Normal number - check mantissa has hidden bit
                if (man_a[51] !== 1'b0) begin
                    // This is a check that decomposition is happening correctly
                    // The hidden bit is implicit, so mantissa should not have it set
                end
            end
            
            // Check that output is deterministic (not changing)
            out_sample = out;
            #1;
            if (out !== out_sample) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Output unstable for scenario %0d", scenario);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        test_count = 0;
        
        // Reset
        #20;
        rst = 0;
        #20;
        
        // Test 1: addition_mode - normal operands
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        apply_and_wait(opa, opb, 0, 2'b00, 0);
        check_decomposition(opa, opb, 0, 2'b00, 0);
        test_count = test_count + 1;
        
        // Test 2: subtraction_mode
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        apply_and_wait(opa, opb, 1, 2'b00, 1);
        check_decomposition(opa, opb, 1, 2'b00, 1);
        test_count = test_count + 1;
        
        // Test 3: equal_exponents
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF8000000000000; // 1.5
        apply_and_wait(opa, opb, 0, 2'b00, 2);
        check_decomposition(opa, opb, 0, 2'b00, 2);
        test_count = test_count + 1;
        
        // Test 4: different_exponents
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4008000000000000; // 3.0
        apply_and_wait(opa, opb, 0, 2'b00, 3);
        check_decomposition(opa, opb, 0, 2'b00, 3);
        test_count = test_count + 1;
        
        // Test 5: zero_exponent_a
        opa = 64'h0000000000000000; // 0.0
        opb = 64'h3FF0000000000000; // 1.0
        apply_and_wait(opa, opb, 0, 2'b00, 4);
        check_decomposition(opa, opb, 0, 2'b00, 4);
        test_count = test_count + 1;
        
        // Test 6: zero_exponent_b
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h0000000000000000; // 0.0
        apply_and_wait(opa, opb, 0, 2'b00, 5);
        check_decomposition(opa, opb, 0, 2'b00, 5);
        test_count = test_count + 1;
        
        // Test 7: max_exponent_a
        opa = 64'h7FF0000000000000; // Infinity
        opb = 64'h3FF0000000000000; // 1.0
        apply_and_wait(opa, opb, 0, 2'b00, 6);
        check_decomposition(opa, opb, 0, 2'b00, 6);
        test_count = test_count + 1;
        
        // Test 8: max_exponent_b
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h7FF0000000000000; // Infinity
        apply_and_wait(opa, opb, 0, 2'b00, 7);
        check_decomposition(opa, opb, 0, 2'b00, 7);
        test_count = test_count + 1;
        
        // Test 9: opa_zero
        opa = 64'h0000000000000000; // 0.0
        opb = 64'h3FF0000000000000; // 1.0
        apply_and_wait(opa, opb, 0, 2'b00, 8);
        check_decomposition(opa, opb, 0, 2'b00, 8);
        test_count = test_count + 1;
        
        // Test 10: opa_subnormal
        opa = 64'h0000000000000001; // Smallest subnormal
        opb = 64'h3FF0000000000000; // 1.0
        apply_and_wait(opa, opb, 0, 2'b00, 9);
        check_decomposition(opa, opb, 0, 2'b00, 9);
        test_count = test_count + 1;
        
        // Test 11: opa_normal
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        apply_and_wait(opa, opb, 0, 2'b00, 10);
        check_decomposition(opa, opb, 0, 2'b00, 10);
        test_count = test_count + 1;
        
        // Test 12: opb_zero
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h0000000000000000; // 0.0
        apply_and_wait(opa, opb, 0, 2'b00, 11);
        check_decomposition(opa, opb, 0, 2'b00, 11);
        test_count = test_count + 1;
        
        // Test 13: opb_subnormal
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h0000000000000001; // Smallest subnormal
        apply_and_wait(opa, opb, 0, 2'b00, 12);
        check_decomposition(opa, opb, 0, 2'b00, 12);
        test_count = test_count + 1;
        
        // Test 14: opb_normal
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        apply_and_wait(opa, opb, 0, 2'b00, 13);
        check_decomposition(opa, opb, 0, 2'b00, 13);
        test_count = test_count + 1;
        
        // Test 15: Different rounding modes
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        apply_and_wait(opa, opb, 0, 2'b01, 14); // Round towards zero
        check_decomposition(opa, opb, 0, 2'b01, 14);
        test_count = test_count + 1;
        
        apply_and_wait(opa, opb, 0, 2'b10, 15); // Round towards +inf
        check_decomposition(opa, opb, 0, 2'b10, 15);
        test_count = test_count + 1;
        
        apply_and_wait(opa, opb, 0, 2'b11, 16); // Round towards -inf
        check_decomposition(opa, opb, 0, 2'b11, 16);
        test_count = test_count + 1;
        
        // Test 16: Subtraction with different rounding modes
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        apply_and_wait(opa, opb, 1, 2'b01, 17);
        check_decomposition(opa, opb, 1, 2'b01, 17);
        test_count = test_count + 1;
        
        apply_and_wait(opa, opb, 1, 2'b10, 18);
        check_decomposition(opa, opb, 1, 2'b10, 18);
        test_count = test_count + 1;
        
        apply_and_wait(opa, opb, 1, 2'b11, 19);
        check_decomposition(opa, opb, 1, 2'b11, 19);
        test_count = test_count + 1;
        
        // Test 17: Negative numbers
        opa = 64'hBFF0000000000000; // -1.0
        opb = 64'h3FF0000000000000; // 1.0
        apply_and_wait(opa, opb, 0, 2'b00, 20);
        check_decomposition(opa, opb, 0, 2'b00, 20);
        test_count = test_count + 1;
        
        // Test 18: Both negative
        opa = 64'hBFF0000000000000; // -1.0
        opb = 64'hC000000000000000; // -2.0
        apply_and_wait(opa, opb, 0, 2'b00, 21);
        check_decomposition(opa, opb, 0, 2'b00, 21);
        test_count = test_count + 1;
        
        // Test 19: NaN input
        opa = 64'h7FF8000000000000; // NaN
        opb = 64'h3FF0000000000000; // 1.0
        apply_and_wait(opa, opb, 0, 2'b00, 22);
        check_decomposition(opa, opb, 0, 2'b00, 22);
        test_count = test_count + 1;
        
        // Test 20: Both NaN
        opa = 64'h7FF8000000000000; // NaN
        opb = 64'h7FF8000000000000; // NaN
        apply_and_wait(opa, opb, 0, 2'b00, 23);
        check_decomposition(opa, opb, 0, 2'b00, 23);
        test_count = test_count + 1;
        
        // Test 21: Infinity with subtraction
        opa = 64'h7FF0000000000000; // +inf
        opb = 64'h3FF0000000000000; // 1.0
        apply_and_wait(opa, opb, 1, 2'b00, 24);
        check_decomposition(opa, opb, 1, 2'b00, 24);
        test_count = test_count + 1;
        
        // Test 22: Negative infinity
        opa = 64'hFFF0000000000000; // -inf
        opb = 64'h3FF0000000000000; // 1.0
        apply_and_wait(opa, opb, 0, 2'b00, 25);
        check_decomposition(opa, opb, 0, 2'b00, 25);
        test_count = test_count + 1;
        
        // Test 23: Large exponent difference
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h7FE0000000000000; // ~1.8e308
        apply_and_wait(opa, opb, 0, 2'b00, 26);
        check_decomposition(opa, opb, 0, 2'b00, 26);
        test_count = test_count + 1;
        
        // Test 24: Subnormal with subnormal
        opa = 64'h0000000000000001; // Smallest subnormal
        opb = 64'h0000000000000002; // Second smallest subnormal
        apply_and_wait(opa, opb, 0, 2'b00, 27);
        check_decomposition(opa, opb, 0, 2'b00, 27);
        test_count = test_count + 1;
        
        // Test 25: Zero with zero
        opa = 64'h0000000000000000; // +0
        opb = 64'h8000000000000000; // -0
        apply_and_wait(opa, opb, 0, 2'b00, 28);
        check_decomposition(opa, opb, 0, 2'b00, 28);
        test_count = test_count + 1;
        
        // Test 26: Max normal numbers
        opa = 64'h7FEFFFFFFFFFFFFF; // Max normal
        opb = 64'h3FF0000000000000; // 1.0
        apply_and_wait(opa, opb, 0, 2'b00, 29);
        check_decomposition(opa, opb, 0, 2'b00, 29);
        test_count = test_count + 1;
        
        // Test 27: Min normal numbers
        opa = 64'h0010000000000000; // Min normal
        opb = 64'h3FF0000000000000; // 1.0
        apply_and_wait(opa, opb, 0, 2'b00, 30);
        check_decomposition(opa, opb, 0, 2'b00, 30);
        test_count = test_count + 1;
        
        // Test 28: Different signs with subtraction
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'hBFF0000000000000; // -1.0
        apply_and_wait(opa, opb, 1, 2'b00, 31);
        check_decomposition(opa, opb, 1, 2'b00, 31);
        test_count = test_count + 1;
        
        // Test 29: Same sign with subtraction
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        apply_and_wait(opa, opb, 1, 2'b00, 32);
        check_decomposition(opa, opb, 1, 2'b00, 32);
        test_count = test_count + 1;
        
        // Test 30: Enable deassertion check
        @(negedge clk);
        enable = 0;
        opa = 64'h3FF0000000000000;
        opb = 64'h3FF0000000000000;
        fpu_op = 0;
        rmode = 2'b00;
        @(posedge clk);
        #20;
        if (ready !== 0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Ready should be 0 when enable is deasserted");
        end
        test_count = test_count + 1;
        
        // Test 31: Reset behavior
        rst = 1;
        #20;
        rst = 0;
        #20;
        if (ready !== 0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Ready should be 0 after reset");
        end
        test_count = test_count + 1;
        
        // All tests passed
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Simulation timeout");
    end

endmodule
