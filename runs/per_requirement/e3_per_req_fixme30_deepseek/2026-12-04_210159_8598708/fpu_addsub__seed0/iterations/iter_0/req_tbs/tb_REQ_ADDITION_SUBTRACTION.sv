`timescale 1ns/1ps

module tb_REQ_ADDITION_SUBTRACTION;
    // DUT interface signals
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
    
    // Task to apply stimulus and wait for result
    task automatic apply_and_wait(
        input logic op,
        input logic [1:0] rm,
        input logic [63:0] a,
        input logic [63:0] b,
        input string scenario
    );
        begin
            @(negedge clk);
            enable <= 1;
            fpu_op <= op;
            rmode <= rm;
            opa <= a;
            opb <= b;
            
            // Wait for ready
            wait(ready === 1);
            @(negedge clk);
            enable <= 0;
            
            // Store result for checking
            test_count++;
        end
    endtask
    
    // Helper function to create double-precision values
    function automatic [63:0] make_double(
        input logic sign,
        input logic [10:0] exponent,
        input logic [51:0] mantissa
    );
        make_double = {sign, exponent, mantissa};
    endfunction
    
    // Helper to extract sign from double
    function automatic logic get_sign(input logic [63:0] val);
        get_sign = val[63];
    endfunction
    
    // Helper to extract exponent from double
    function automatic logic [10:0] get_exponent(input logic [63:0] val);
        get_exponent = val[62:52];
    endfunction
    
    // Helper to extract mantissa from double
    function automatic logic [51:0] get_mantissa(input logic [63:0] val);
        get_mantissa = val[51:0];
    endfunction
    
    // Check addition operation
    task automatic check_addition_operation();
        logic [63:0] a, b;
        logic [63:0] expected;
        
        // Test 1: Simple addition 1.0 + 2.0 = 3.0
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h400, 52'h0000000000000); // 2.0
        apply_and_wait(0, 2'b00, a, b, "addition_operation");
        
        // Expected: 3.0 = 0x4008000000000000
        expected = 64'h4008000000000000;
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] addition_operation: expected %h, got %h", expected, out);
        end
        
        // Test 2: Addition with different signs (effectively subtraction)
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(1, 11'h3FF, 52'h0000000000000); // -1.0
        apply_and_wait(0, 2'b00, a, b, "addition_operation");
        
        // Expected: 0.0
        expected = 64'h0000000000000000;
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] addition_operation: expected %h, got %h", expected, out);
        end
    endtask
    
    // Check subtraction operation
    task automatic check_subtraction_operation();
        logic [63:0] a, b;
        logic [63:0] expected;
        
        // Test 1: Simple subtraction 3.0 - 1.0 = 2.0
        a = make_double(0, 11'h400, 52'h8000000000000); // 3.0
        b = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        apply_and_wait(1, 2'b00, a, b, "subtraction_operation");
        
        // Expected: 2.0 = 0x4000000000000000
        expected = 64'h4000000000000000;
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] subtraction_operation: expected %h, got %h", expected, out);
        end
        
        // Test 2: Subtraction with negative result
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h400, 52'h0000000000000); // 2.0
        apply_and_wait(1, 2'b00, a, b, "subtraction_operation");
        
        // Expected: -1.0 = 0xBFF0000000000000
        expected = 64'hBFF0000000000000;
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] subtraction_operation: expected %h, got %h", expected, out);
        end
    endtask
    
    // Check sum overflow scenario
    task automatic check_sum_overflow();
        logic [63:0] a, b;
        logic [63:0] expected;
        
        // Test: Large numbers that overflow mantissa
        a = make_double(0, 11'h3FE, 52'hFFFFFFFFFFFFF); // ~0.9999999999999999
        b = make_double(0, 11'h3FE, 52'hFFFFFFFFFFFFF); // ~0.9999999999999999
        apply_and_wait(0, 2'b00, a, b, "sum_overflow");
        
        // Expected: ~1.9999999999999998 = 0x3FFFFFFFFFFFFFFF
        expected = 64'h3FFFFFFFFFFFFFFF;
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] sum_overflow: expected %h, got %h", expected, out);
        end
    endtask
    
    // Check no sum overflow scenario
    task automatic check_no_sum_overflow();
        logic [63:0] a, b;
        logic [63:0] expected;
        
        // Test: Small numbers that don't overflow
        a = make_double(0, 11'h3FE, 52'h0000000000000); // 0.5
        b = make_double(0, 11'h3FE, 52'h0000000000000); // 0.5
        apply_and_wait(0, 2'b00, a, b, "no_sum_overflow");
        
        // Expected: 1.0 = 0x3FF0000000000000
        expected = 64'h3FF0000000000000;
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] no_sum_overflow: expected %h, got %h", expected, out);
        end
    endtask
    
    // Check diff_shift_gt_exponent scenario
    task automatic check_diff_shift_gt_exponent();
        logic [63:0] a, b;
        logic [63:0] expected;
        
        // Test: Large exponent difference
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h3F0, 52'h0000000000000); // ~0.0009765625
        apply_and_wait(0, 2'b00, a, b, "diff_shift_gt_exponent");
        
        // Expected: ~1.0009765625 = 0x3FF0040000000000
        expected = 64'h3FF0040000000000;
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] diff_shift_gt_exponent: expected %h, got %h", expected, out);
        end
    endtask
    
    // Check diff_shift_et_55 scenario
    task automatic check_diff_shift_et_55();
        logic [63:0] a, b;
        logic [63:0] expected;
        
        // Test: Exponent difference exactly 55
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h3C8, 52'h0000000000000); // ~2.7755575615628914e-17
        apply_and_wait(0, 2'b00, a, b, "diff_shift_et_55");
        
        // Expected: 1.0 (b is too small to affect result)
        expected = 64'h3FF0000000000000;
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] diff_shift_et_55: expected %h, got %h", expected, out);
        end
    endtask
    
    // Check a_magnitude_ge_b scenario
    task automatic check_a_magnitude_ge_b();
        logic [63:0] a, b;
        logic [63:0] expected;
        
        // Test: |a| >= |b| for subtraction
        a = make_double(0, 11'h400, 52'h0000000000000); // 2.0
        b = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        apply_and_wait(1, 2'b00, a, b, "a_magnitude_ge_b");
        
        // Expected: 1.0 = 0x3FF0000000000000
        expected = 64'h3FF0000000000000;
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] a_magnitude_ge_b: expected %h, got %h", expected, out);
        end
        
        // Test: Equal magnitudes
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        apply_and_wait(1, 2'b00, a, b, "a_magnitude_ge_b");
        
        // Expected: 0.0
        expected = 64'h0000000000000000;
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] a_magnitude_ge_b: expected %h, got %h", expected, out);
        end
    endtask
    
    // Check b_magnitude_gt_a scenario
    task automatic check_b_magnitude_gt_a();
        logic [63:0] a, b;
        logic [63:0] expected;
        
        // Test: |b| > |a| for subtraction
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h400, 52'h0000000000000); // 2.0
        apply_and_wait(1, 2'b00, a, b, "b_magnitude_gt_a");
        
        // Expected: -1.0 = 0xBFF0000000000000
        expected = 64'hBFF0000000000000;
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] b_magnitude_gt_a: expected %h, got %h", expected, out);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0000000000000000;
        opb = 64'h0000000000000000;
        
        // Reset sequence
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Run all test scenarios
        check_addition_operation();
        check_subtraction_operation();
        check_sum_overflow();
        check_no_sum_overflow();
        check_diff_shift_gt_exponent();
        check_diff_shift_et_55();
        check_a_magnitude_ge_b();
        check_b_magnitude_gt_a();
        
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
