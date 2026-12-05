`timescale 1ns/1ps

module tb_REQ_OUTPUT_GENERATION;
    // DUT interface signals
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
    int error_count = 0;
    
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
    
    // Task to wait for ready
    task wait_for_ready();
        int wait_count = 0;
        while (!ready && wait_count < 100) begin
            @(posedge clk);
            #1;
            wait_count++;
        end
        if (wait_count >= 100) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Timeout waiting for ready signal");
        end
    endtask
    
    // Task to check output
    task check_output(input logic [63:0] expected_out, input string test_name);
        if (out !== expected_out) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] %s: Expected out=0x%h, got 0x%h", 
                   test_name, expected_out, out);
        end
    endtask
    
    // Test 1: output_ready - Normal operation with ready asserted
    task test_output_ready();
        logic [63:0] expected;
        
        $display("Testing output_ready scenario...");
        apply_reset();
        
        // Test simple addition: 1.0 + 2.0 = 3.0
        // 1.0 = 0x3FF0000000000000
        // 2.0 = 0x4000000000000000
        // 3.0 = 0x4008000000000000
        enable = 1;
        fpu_op = 0; // addition
        rmode = 2'b00; // round to nearest even
        opa = 64'h3FF0000000000000;
        opb = 64'h4000000000000000;
        
        @(posedge clk);
        #1;
        enable = 0;
        
        wait_for_ready();
        expected = 64'h4008000000000000;
        check_output(expected, "output_ready normal addition");
        
        // Check ready is high when output is valid
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_ready: ready should be high when output is valid");
        end
        
        test_count++;
        $display("PASS: output_ready scenario");
    endtask
    
    // Test 2: output_not_ready - Check ready is low before completion
    task test_output_not_ready();
        $display("Testing output_not_ready scenario...");
        apply_reset();
        
        // Check ready is low after reset
        if (ready !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_not_ready: ready should be low after reset");
        end
        
        // Start operation and check ready is low during processing
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        @(posedge clk);
        #1;
        enable = 0;
        
        // Check ready is low immediately after enable
        if (ready !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_not_ready: ready should be low during processing");
        end
        
        // Wait for ready to go high
        wait_for_ready();
        
        test_count++;
        $display("PASS: output_not_ready scenario");
    endtask
    
    // Test 3: infinity_output - Check infinity handling
    task test_infinity_output();
        logic [63:0] expected;
        
        $display("Testing infinity_output scenario...");
        apply_reset();
        
        // Test addition with infinity: inf + 1.0 = inf
        // Positive infinity = 0x7FF0000000000000
        // 1.0 = 0x3FF0000000000000
        enable = 1;
        fpu_op = 0; // addition
        rmode = 2'b00;
        opa = 64'h7FF0000000000000; // +inf
        opb = 64'h3FF0000000000000; // 1.0
        
        @(posedge clk);
        #1;
        enable = 0;
        
        wait_for_ready();
        expected = 64'h7FF0000000000000; // +inf
        check_output(expected, "infinity_output positive infinity");
        
        // Test negative infinity: -inf + 1.0 = -inf
        apply_reset();
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'hFFF0000000000000; // -inf
        opb = 64'h3FF0000000000000; // 1.0
        
        @(posedge clk);
        #1;
        enable = 0;
        
        wait_for_ready();
        expected = 64'hFFF0000000000000; // -inf
        check_output(expected, "infinity_output negative infinity");
        
        // Test infinity subtraction: inf - 1.0 = inf
        apply_reset();
        enable = 1;
        fpu_op = 1; // subtraction
        rmode = 2'b00;
        opa = 64'h7FF0000000000000; // +inf
        opb = 64'h3FF0000000000000; // 1.0
        
        @(posedge clk);
        #1;
        enable = 0;
        
        wait_for_ready();
        expected = 64'h7FF0000000000000; // +inf
        check_output(expected, "infinity_output infinity subtraction");
        
        test_count++;
        $display("PASS: infinity_output scenario");
    endtask
    
    // Test 4: normal_output - Check normal (non-infinity) outputs
    task test_normal_output();
        logic [63:0] expected;
        
        $display("Testing normal_output scenario...");
        apply_reset();
        
        // Test 1: 1.0 + 1.0 = 2.0
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        
        @(posedge clk);
        #1;
        enable = 0;
        
        wait_for_ready();
        expected = 64'h4000000000000000; // 2.0
        check_output(expected, "normal_output 1.0+1.0");
        
        // Test 2: 1.5 - 0.5 = 1.0
        apply_reset();
        enable = 1;
        fpu_op = 1; // subtraction
        rmode = 2'b00;
        opa = 64'h3FF8000000000000; // 1.5
        opb = 64'h3FE0000000000000; // 0.5
        
        @(posedge clk);
        #1;
        enable = 0;
        
        wait_for_ready();
        expected = 64'h3FF0000000000000; // 1.0
        check_output(expected, "normal_output 1.5-0.5");
        
        // Test 3: 0.1 + 0.2 (approximate check)
        apply_reset();
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FB999999999999A; // 0.1
        opb = 64'h3FC999999999999A; // 0.2
        
        @(posedge clk);
        #1;
        enable = 0;
        
        wait_for_ready();
        // Expected 0.3 = 0x3FD3333333333333 (approximately)
        expected = 64'h3FD3333333333333;
        check_output(expected, "normal_output 0.1+0.2");
        
        // Test 4: Different rounding modes
        // 1.0 + 2.0 = 3.0 with round towards zero
        apply_reset();
        enable = 1;
        fpu_op = 0;
        rmode = 2'b01; // round towards zero
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        @(posedge clk);
        #1;
        enable = 0;
        
        wait_for_ready();
        expected = 64'h4008000000000000; // 3.0
        check_output(expected, "normal_output round towards zero");
        
        // Test 5: 1.0 + 2.0 = 3.0 with round towards +inf
        apply_reset();
        enable = 1;
        fpu_op = 0;
        rmode = 2'b10; // round towards +inf
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        @(posedge clk);
        #1;
        enable = 0;
        
        wait_for_ready();
        expected = 64'h4008000000000000; // 3.0
        check_output(expected, "normal_output round towards +inf");
        
        // Test 6: 1.0 + 2.0 = 3.0 with round towards -inf
        apply_reset();
        enable = 1;
        fpu_op = 0;
        rmode = 2'b11; // round towards -inf
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        @(posedge clk);
        #1;
        enable = 0;
        
        wait_for_ready();
        expected = 64'h4008000000000000; // 3.0
        check_output(expected, "normal_output round towards -inf");
        
        test_count++;
        $display("PASS: normal_output scenario");
    endtask
    
    // Test 5: Edge cases for output generation
    task test_edge_cases();
        logic [63:0] expected;
        
        $display("Testing edge cases...");
        apply_reset();
        
        // Test zero + zero = zero
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        
        @(posedge clk);
        #1;
        enable = 0;
        
        wait_for_ready();
        expected = 64'h0;
        check_output(expected, "edge case 0+0");
        
        // Test NaN handling (should not be infinity)
        apply_reset();
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h7FF8000000000000; // NaN
        opb = 64'h3FF0000000000000; // 1.0
        
        @(posedge clk);
        #1;
        enable = 0;
        
        wait_for_ready();
        // NaN result should not be infinity
        if (out[62:52] == 11'h7FF && out[51:0] == 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] edge case: NaN result incorrectly became infinity");
        end
        
        // Test large numbers
        apply_reset();
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h7FEFFFFFFFFFFFFF; // max finite double
        opb = 64'h7FEFFFFFFFFFFFFF; // max finite double
        
        @(posedge clk);
        #1;
        enable = 0;
        
        wait_for_ready();
        // Should overflow to infinity
        expected = 64'h7FF0000000000000; // +inf
        check_output(expected, "edge case overflow to infinity");
        
        test_count++;
        $display("PASS: edge cases scenario");
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_OUTPUT_GENERATION tests...");
        
        // Run all test scenarios
        test_output_ready();
        test_output_not_ready();
        test_infinity_output();
        test_normal_output();
        test_edge_cases();
        
        // All tests passed
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Testbench timeout");
    end

endmodule
