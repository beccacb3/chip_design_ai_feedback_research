module tb_REQ_ADDITION_SUBTRACTION;
    // DUT interface signals
    logic clk;
    logic rst;
    logic enable;
    logic fpu_op;
    logic [1:0] rmode;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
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
    
    // Testbench helper variables
    logic [63:0] expected_out;
    int test_count;
    int timeout_count;
    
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
    
    // Task to send a transaction and wait for ready with timeout
    task send_transaction(input logic op, input logic [1:0] rm, 
                         input logic [63:0] a, input logic [63:0] b,
                         input logic [63:0] exp_out);
        // Drive stimulus
        enable = 1;
        fpu_op = op;
        rmode = rm;
        opa = a;
        opb = b;
        @(posedge clk);
        #1;
        enable = 0;
        
        // Wait for ready with timeout
        timeout_count = 0;
        while (ready !== 1) begin
            @(posedge clk);
            #1;
            timeout_count++;
            if (timeout_count > 100) begin
                $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Timeout waiting for ready");
            end
        end
        
        // Sample output after ready
        #1;
        
        // Check output
        if (out !== exp_out) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Output mismatch: expected %h, got %h", exp_out, out);
        end
        
        // Wait for ready to deassert before next transaction
        timeout_count = 0;
        while (ready === 1) begin
            @(posedge clk);
            #1;
            timeout_count++;
            if (timeout_count > 100) begin
                $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Ready stuck high");
            end
        end
    endtask
    
    // Helper function to create double-precision floating point
    function logic [63:0] make_double(input logic sign, input logic [10:0] exp, input logic [51:0] mant);
        make_double = {sign, exp, mant};
    endfunction
    
    // Test addition operation
    task test_addition_operation();
        logic [63:0] a, b, expected;
        
        // Test 1: Simple addition 1.0 + 2.0 = 3.0
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h400, 52'h0000000000000); // 2.0
        expected = make_double(0, 11'h400, 52'h8000000000000); // 3.0
        send_transaction(0, 2'b00, a, b, expected);
        
        // Test 2: Addition with different exponents
        a = make_double(0, 11'h3FE, 52'h0000000000000); // 0.5
        b = make_double(0, 11'h401, 52'h0000000000000); // 4.0
        expected = make_double(0, 11'h401, 52'h2000000000000); // 4.5
        send_transaction(0, 2'b00, a, b, expected);
        
        $display("addition_operation test passed");
    endtask
    
    // Test subtraction operation
    task test_subtraction_operation();
        logic [63:0] a, b, expected;
        
        // Test 1: Simple subtraction 3.0 - 1.0 = 2.0
        a = make_double(0, 11'h400, 52'h8000000000000); // 3.0
        b = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        expected = make_double(0, 11'h400, 52'h0000000000000); // 2.0
        send_transaction(1, 2'b00, a, b, expected);
        
        // Test 2: Subtraction with different exponents
        a = make_double(0, 11'h401, 52'h2000000000000); // 4.5
        b = make_double(0, 11'h3FE, 52'h0000000000000); // 0.5
        expected = make_double(0, 11'h400, 52'h0000000000000); // 4.0
        send_transaction(1, 2'b00, a, b, expected);
        
        $display("subtraction_operation test passed");
    endtask
    
    // Test sum overflow
    task test_sum_overflow();
        logic [63:0] a, b, expected;
        
        // Test: 1.5 + 1.5 = 3.0 (mantissa overflow)
        a = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
        b = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
        expected = make_double(0, 11'h400, 52'h8000000000000); // 3.0
        send_transaction(0, 2'b00, a, b, expected);
        
        $display("sum_overflow test passed");
    endtask
    
    // Test no sum overflow
    task test_no_sum_overflow();
        logic [63:0] a, b, expected;
        
        // Test: 1.0 + 1.0 = 2.0 (no mantissa overflow)
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        expected = make_double(0, 11'h400, 52'h0000000000000); // 2.0
        send_transaction(0, 2'b00, a, b, expected);
        
        $display("no_sum_overflow test passed");
    endtask
    
    // Test diff shift greater than exponent
    task test_diff_shift_gt_exponent();
        logic [63:0] a, b, expected;
        
        // Test: 1.0 - 0.5 = 0.5 (exponent diff = 1)
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h3FE, 52'h0000000000000); // 0.5
        expected = make_double(0, 11'h3FE, 52'h0000000000000); // 0.5
        send_transaction(1, 2'b00, a, b, expected);
        
        $display("diff_shift_gt_exponent test passed");
    endtask
    
    // Test diff shift equal to 55
    task test_diff_shift_et_55();
        logic [63:0] a, b, expected;
        
        // Test: 1.0 - very small number (exponent diff = 55)
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h3C8, 52'h0000000000000); // 2^-55
        expected = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0 (b is too small)
        send_transaction(1, 2'b00, a, b, expected);
        
        $display("diff_shift_et_55 test passed");
    endtask
    
    // Test a magnitude >= b
    task test_a_magnitude_ge_b();
        logic [63:0] a, b, expected;
        
        // Test: 2.0 - 1.0 = 1.0 (a > b)
        a = make_double(0, 11'h400, 52'h0000000000000); // 2.0
        b = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        expected = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        send_transaction(1, 2'b00, a, b, expected);
        
        // Test: 1.0 - 1.0 = 0.0 (a == b)
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        expected = 64'h0; // 0.0
        send_transaction(1, 2'b00, a, b, expected);
        
        $display("a_magnitude_ge_b test passed");
    endtask
    
    // Test b magnitude > a
    task test_b_magnitude_gt_a();
        logic [63:0] a, b, expected;
        
        // Test: 1.0 - 2.0 = -1.0 (b > a)
        a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
        b = make_double(0, 11'h400, 52'h0000000000000); // 2.0
        expected = make_double(1, 11'h3FF, 52'h0000000000000); // -1.0
        send_transaction(1, 2'b00, a, b, expected);
        
        $display("b_magnitude_gt_a test passed");
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Apply reset
        apply_reset();
        
        // Run all tests
        test_addition_operation();
        test_count++;
        
        test_subtraction_operation();
        test_count++;
        
        test_sum_overflow();
        test_count++;
        
        test_no_sum_overflow();
        test_count++;
        
        test_diff_shift_gt_exponent();
        test_count++;
        
        test_diff_shift_et_55();
        test_count++;
        
        test_a_magnitude_ge_b();
        test_count++;
        
        test_b_magnitude_gt_a();
        test_count++;
        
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
