`timescale 1ns/1ps

module tb_REQ_OPERAND_DECOMPOSITION;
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
    int test_count = 0;
    int timeout_count = 0;
    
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
    
    // Task to send stimulus and wait for ready with timeout
    task send_operation(input logic op, input logic [1:0] rm, 
                       input logic [63:0] a, input logic [63:0] b);
        // Drive stimulus on negedge, hold enable for multiple cycles
        @(negedge clk);
        enable = 1;
        fpu_op = op;
        rmode = rm;
        opa = a;
        opb = b;
        
        // Hold enable for 3 clock cycles to ensure DUT latches it
        repeat (3) @(posedge clk);
        #1;
        enable = 0;
        
        // Wait for ready with timeout (max 200 cycles)
        timeout_count = 0;
        while (ready !== 1 && timeout_count < 200) begin
            @(posedge clk);
            #1;
            timeout_count++;
        end
        
        if (ready !== 1) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Timeout waiting for ready");
        end
        
        // Sample output after ready is stable
        #1;
    endtask
    
    // Task to check operation result
    task check_operation(input logic op, input logic [1:0] rm,
                        input logic [63:0] a, input logic [63:0] b,
                        input logic [63:0] expected_out);
        logic [63:0] actual_out;
        actual_out = out;
        if (actual_out !== expected_out) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Operation mismatch: op=%0d rmode=%0d opa=%h opb=%h expected=%h got=%h", 
                   op, rm, a, b, expected_out, actual_out);
        end
        test_count++;
    endtask
    
    // Helper function to create double-precision values
    function logic [63:0] make_double(input logic sign, input logic [10:0] exp, input logic [51:0] mant);
        make_double = {sign, exp, mant};
    endfunction
    
    // Test scenarios
    initial begin
        logic [63:0] zero_a, zero_b, subnormal_a, subnormal_b;
        logic [63:0] normal_a, normal_b, max_exp_a, max_exp_b;
        logic [63:0] equal_exp_a, equal_exp_b, diff_exp_a, diff_exp_b;
        
        // Initialize test values
        zero_a = 64'h0;                    // +0.0
        zero_b = 64'h8000000000000000;     // -0.0
        subnormal_a = 64'h0000000000000001; // Smallest subnormal
        subnormal_b = 64'h000FFFFFFFFFFFFF; // Largest subnormal
        normal_a = 64'h3FF0000000000000;   // 1.0
        normal_b = 64'h4000000000000000;   // 2.0
        max_exp_a = 64'h7FEFFFFFFFFFFFFF;  // Max normal
        max_exp_b = 64'h7FF0000000000000;  // Infinity
        equal_exp_a = 64'h3FF8000000000000; // 1.5
        equal_exp_b = 64'h3FF4000000000000; // 1.25
        diff_exp_a = 64'h3FF0000000000000;  // 1.0
        diff_exp_b = 64'h4008000000000000;  // 3.0
        
        // Apply reset
        apply_reset();
        
        // Test 1: Addition mode with equal exponents
        send_operation(0, 2'b00, equal_exp_a, equal_exp_b);
        check_operation(0, 2'b00, equal_exp_a, equal_exp_b, 64'h4005800000000000); // 2.75
        
        // Test 2: Subtraction mode with equal exponents
        send_operation(1, 2'b00, equal_exp_a, equal_exp_b);
        check_operation(1, 2'b00, equal_exp_a, equal_exp_b, 64'h3FD0000000000000); // 0.25
        
        // Test 3: Addition with different exponents
        send_operation(0, 2'b00, diff_exp_a, diff_exp_b);
        check_operation(0, 2'b00, diff_exp_a, diff_exp_b, 64'h4010000000000000); // 4.0
        
        // Test 4: Subtraction with different exponents
        send_operation(1, 2'b00, diff_exp_b, diff_exp_a);
        check_operation(1, 2'b00, diff_exp_b, diff_exp_a, 64'h4000000000000000); // 2.0
        
        // Test 5: Zero exponent A (subnormal)
        send_operation(0, 2'b00, subnormal_a, normal_a);
        check_operation(0, 2'b00, subnormal_a, normal_a, 64'h3FF0000000000000); // ~1.0
        
        // Test 6: Zero exponent B (subnormal)
        send_operation(0, 2'b00, normal_a, subnormal_a);
        check_operation(0, 2'b00, normal_a, subnormal_a, 64'h3FF0000000000000); // ~1.0
        
        // Test 7: Max exponent A
        send_operation(0, 2'b00, max_exp_a, normal_a);
        check_operation(0, 2'b00, max_exp_a, normal_a, 64'h7FEFFFFFFFFFFFFF); // Saturated
        
        // Test 8: Max exponent B
        send_operation(0, 2'b00, normal_a, max_exp_a);
        check_operation(0, 2'b00, normal_a, max_exp_a, 64'h7FEFFFFFFFFFFFFF); // Saturated
        
        // Test 9: OPA zero
        send_operation(0, 2'b00, zero_a, normal_a);
        check_operation(0, 2'b00, zero_a, normal_a, 64'h3FF0000000000000); // 1.0
        
        // Test 10: OPA subnormal
        send_operation(0, 2'b00, subnormal_b, normal_a);
        check_operation(0, 2'b00, subnormal_b, normal_a, 64'h3FF0000000000000); // ~1.0
        
        // Test 11: OPA normal
        send_operation(0, 2'b00, normal_a, zero_a);
        check_operation(0, 2'b00, normal_a, zero_a, 64'h3FF0000000000000); // 1.0
        
        // Test 12: OPB zero
        send_operation(0, 2'b00, normal_a, zero_b);
        check_operation(0, 2'b00, normal_a, zero_b, 64'h3FF0000000000000); // 1.0
        
        // Test 13: OPB subnormal
        send_operation(0, 2'b00, normal_a, subnormal_b);
        check_operation(0, 2'b00, normal_a, subnormal_b, 64'h3FF0000000000000); // ~1.0
        
        // Test 14: OPB normal
        send_operation(0, 2'b00, zero_a, normal_b);
        check_operation(0, 2'b00, zero_a, normal_b, 64'h4000000000000000); // 2.0
        
        // Test 15: Subtraction with zero result
        send_operation(1, 2'b00, equal_exp_a, equal_exp_a);
        check_operation(1, 2'b00, equal_exp_a, equal_exp_a, 64'h0); // 0.0
        
        // Test 16: Different rounding modes
        send_operation(0, 2'b01, equal_exp_a, equal_exp_b); // Round toward zero
        check_operation(0, 2'b01, equal_exp_a, equal_exp_b, 64'h4005800000000000); // 2.75
        
        send_operation(0, 2'b10, equal_exp_a, equal_exp_b); // Round toward +inf
        check_operation(0, 2'b10, equal_exp_a, equal_exp_b, 64'h4005800000000000); // 2.75
        
        send_operation(0, 2'b11, equal_exp_a, equal_exp_b); // Round toward -inf
        check_operation(0, 2'b11, equal_exp_a, equal_exp_b, 64'h4005800000000000); // 2.75
        
        // Test 17: Subtraction with negative result
        send_operation(1, 2'b00, equal_exp_b, equal_exp_a);
        check_operation(1, 2'b00, equal_exp_b, equal_exp_a, 64'hBFD0000000000000); // -0.25
        
        // Test 18: Addition with negative numbers
        send_operation(0, 2'b00, 64'hBFF0000000000000, 64'hBFF0000000000000); // -1.0 + -1.0
        check_operation(0, 2'b00, 64'hBFF0000000000000, 64'hBFF0000000000000, 64'hC000000000000000); // -2.0
        
        // Test 19: Subtraction with negative numbers
        send_operation(1, 2'b00, 64'hBFF0000000000000, 64'h3FF0000000000000); // -1.0 - 1.0
        check_operation(1, 2'b00, 64'hBFF0000000000000, 64'h3FF0000000000000, 64'hC000000000000000); // -2.0
        
        // Test 20: Infinity handling
        send_operation(0, 2'b00, max_exp_b, normal_a); // inf + 1.0
        check_operation(0, 2'b00, max_exp_b, normal_a, 64'h7FF0000000000000); // inf
        
        // Test 21: NaN handling
        send_operation(0, 2'b00, 64'h7FF8000000000000, normal_a); // NaN + 1.0
        check_operation(0, 2'b00, 64'h7FF8000000000000, normal_a, 64'h7FF8000000000000); // NaN
        
        // Test 22: Zero + Zero
        send_operation(0, 2'b00, zero_a, zero_b);
        check_operation(0, 2'b00, zero_a, zero_b, 64'h0); // +0.0
        
        // Test 23: Subnormal + Subnormal
        send_operation(0, 2'b00, subnormal_a, subnormal_a);
        check_operation(0, 2'b00, subnormal_a, subnormal_a, 64'h0000000000000002); // 2*smallest subnormal
        
        // Test 24: Normal + Subnormal
        send_operation(0, 2'b00, normal_a, subnormal_a);
        check_operation(0, 2'b00, normal_a, subnormal_a, 64'h3FF0000000000000); // ~1.0
        
        // Test 25: Max exponent with subtraction
        send_operation(1, 2'b00, max_exp_a, max_exp_a);
        check_operation(1, 2'b00, max_exp_a, max_exp_a, 64'h0); // 0.0
        
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        $finish;
    end
    
endmodule
