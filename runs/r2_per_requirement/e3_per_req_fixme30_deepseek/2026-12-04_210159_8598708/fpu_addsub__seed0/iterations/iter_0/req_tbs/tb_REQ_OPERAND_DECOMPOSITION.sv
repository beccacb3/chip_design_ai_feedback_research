`timescale 1ns/1ps

module tb_REQ_OPERAND_DECOMPOSITION;
    // DUT signals
    logic clk = 0;
    logic rst = 0;
    logic enable = 0;
    logic fpu_op = 0;
    logic [1:0] rmode = 2'b00;
    logic [63:0] opa = 64'h0;
    logic [63:0] opb = 64'h0;
    logic [63:0] out;
    logic ready;
    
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
    
    // Testbench local variables
    int test_count = 0;
    
    // Task to apply reset
    task apply_reset();
        rst = 1;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to drive inputs and wait for ready
    task drive_and_wait(input logic op, input logic [1:0] rm, 
                        input logic [63:0] a, input logic [63:0] b);
        fpu_op = op;
        rmode = rm;
        opa = a;
        opb = b;
        enable = 1;
        @(posedge clk);
        #1;
        enable = 0;
        // Wait for ready signal
        wait(ready === 1);
        #1;
    endtask
    
    // Task to check operand decomposition via output
    // Since we can't directly observe internal signals, we verify through
    // the functional behavior that depends on correct decomposition
    task check_operation(input logic op, input logic [1:0] rm,
                        input logic [63:0] a, input logic [63:0] b,
                        input logic [63:0] expected_out);
        logic [63:0] actual_out;
        actual_out = out;
        if (actual_out !== expected_out) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Operation mismatch: op=%0d rm=%0d opa=%h opb=%h expected=%h got=%h", 
                   op, rm, a, b, expected_out, actual_out);
        end
        test_count++;
    endtask
    
    // Helper function to create double-precision values
    function [63:0] make_double(input logic sign, input logic [10:0] exp, input logic [51:0] mant);
        return {sign, exp, mant};
    endfunction
    
    // Test scenarios
    initial begin
        // Initialize
        apply_reset();
        
        // Test 1: addition_mode with normal operands
        // 1.0 + 2.0 = 3.0
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        drive_and_wait(0, 2'b00, opa, opb);
        check_operation(0, 2'b00, opa, opb, 64'h4008000000000000); // 3.0
        
        // Test 2: subtraction_mode with normal operands
        // 3.0 - 1.0 = 2.0
        opa = 64'h4008000000000000; // 3.0
        opb = 64'h3FF0000000000000; // 1.0
        drive_and_wait(1, 2'b00, opa, opb);
        check_operation(1, 2'b00, opa, opb, 64'h4000000000000000); // 2.0
        
        // Test 3: equal_exponents
        // 1.0 + 1.0 = 2.0
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        drive_and_wait(0, 2'b00, opa, opb);
        check_operation(0, 2'b00, opa, opb, 64'h4000000000000000); // 2.0
        
        // Test 4: different_exponents
        // 1.0 + 0.5 = 1.5
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FE0000000000000; // 0.5
        drive_and_wait(0, 2'b00, opa, opb);
        check_operation(0, 2'b00, opa, opb, 64'h3FF8000000000000); // 1.5
        
        // Test 5: zero_exponent_a (subnormal)
        // subnormal + 1.0 = 1.0 (approximately)
        opa = 64'h0000000000000001; // smallest subnormal
        opb = 64'h3FF0000000000000; // 1.0
        drive_and_wait(0, 2'b00, opa, opb);
        check_operation(0, 2'b00, opa, opb, 64'h3FF0000000000000); // 1.0
        
        // Test 6: zero_exponent_b (subnormal)
        // 1.0 + subnormal = 1.0 (approximately)
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h0000000000000001; // smallest subnormal
        drive_and_wait(0, 2'b00, opa, opb);
        check_operation(0, 2'b00, opa, opb, 64'h3FF0000000000000); // 1.0
        
        // Test 7: max_exponent_a (infinity)
        // inf + 1.0 = inf
        opa = 64'h7FF0000000000000; // +inf
        opb = 64'h3FF0000000000000; // 1.0
        drive_and_wait(0, 2'b00, opa, opb);
        check_operation(0, 2'b00, opa, opb, 64'h7FF0000000000000); // +inf
        
        // Test 8: max_exponent_b (infinity)
        // 1.0 + inf = inf
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h7FF0000000000000; // +inf
        drive_and_wait(0, 2'b00, opa, opb);
        check_operation(0, 2'b00, opa, opb, 64'h7FF0000000000000); // +inf
        
        // Test 9: opa_zero
        // 0.0 + 1.0 = 1.0
        opa = 64'h0000000000000000; // 0.0
        opb = 64'h3FF0000000000000; // 1.0
        drive_and_wait(0, 2'b00, opa, opb);
        check_operation(0, 2'b00, opa, opb, 64'h3FF0000000000000); // 1.0
        
        // Test 10: opa_subnormal
        // subnormal + 0.0 = subnormal
        opa = 64'h0000000000000001; // smallest subnormal
        opb = 64'h0000000000000000; // 0.0
        drive_and_wait(0, 2'b00, opa, opb);
        check_operation(0, 2'b00, opa, opb, 64'h0000000000000001); // subnormal
        
        // Test 11: opa_normal
        // 1.0 + 0.0 = 1.0
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h0000000000000000; // 0.0
        drive_and_wait(0, 2'b00, opa, opb);
        check_operation(0, 2'b00, opa, opb, 64'h3FF0000000000000); // 1.0
        
        // Test 12: opb_zero
        // 1.0 + 0.0 = 1.0
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h0000000000000000; // 0.0
        drive_and_wait(0, 2'b00, opa, opb);
        check_operation(0, 2'b00, opa, opb, 64'h3FF0000000000000); // 1.0
        
        // Test 13: opb_subnormal
        // 0.0 + subnormal = subnormal
        opa = 64'h0000000000000000; // 0.0
        opb = 64'h0000000000000001; // smallest subnormal
        drive_and_wait(0, 2'b00, opa, opb);
        check_operation(0, 2'b00, opa, opb, 64'h0000000000000001); // subnormal
        
        // Test 14: opb_normal
        // 0.0 + 1.0 = 1.0
        opa = 64'h0000000000000000; // 0.0
        opb = 64'h3FF0000000000000; // 1.0
        drive_and_wait(0, 2'b00, opa, opb);
        check_operation(0, 2'b00, opa, opb, 64'h3FF0000000000000); // 1.0
        
        // Test 15: subtraction with different exponents
        // 2.0 - 0.5 = 1.5
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FE0000000000000; // 0.5
        drive_and_wait(1, 2'b00, opa, opb);
        check_operation(1, 2'b00, opa, opb, 64'h3FF8000000000000); // 1.5
        
        // Test 16: subtraction with equal exponents
        // 2.0 - 2.0 = 0.0
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0
        drive_and_wait(1, 2'b00, opa, opb);
        check_operation(1, 2'b00, opa, opb, 64'h0000000000000000); // 0.0
        
        // Test 17: rounding mode propagation (round towards zero)
        // 1.0 + 0.1 = 1.1 (rounds to 1.0 with RZ)
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FB999999999999A; // ~0.1
        drive_and_wait(0, 2'b11, opa, opb);
        check_operation(0, 2'b11, opa, opb, 64'h3FF0000000000000); // 1.0
        
        // Test 18: rounding mode propagation (round to nearest)
        // 1.0 + 0.1 = 1.1 (rounds to 1.1 with RN)
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FB999999999999A; // ~0.1
        drive_and_wait(0, 2'b00, opa, opb);
        check_operation(0, 2'b00, opa, opb, 64'h3FF199999999999A); // ~1.1
        
        // Test 19: subtraction with subnormal
        // 1.0 - subnormal = 1.0 (approximately)
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h0000000000000001; // smallest subnormal
        drive_and_wait(1, 2'b00, opa, opb);
        check_operation(1, 2'b00, opa, opb, 64'h3FF0000000000000); // 1.0
        
        // Test 20: addition with infinity and subnormal
        // inf + subnormal = inf
        opa = 64'h7FF0000000000000; // +inf
        opb = 64'h0000000000000001; // smallest subnormal
        drive_and_wait(0, 2'b00, opa, opb);
        check_operation(0, 2'b00, opa, opb, 64'h7FF0000000000000); // +inf
        
        // All tests passed
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        $finish;
    end

endmodule
