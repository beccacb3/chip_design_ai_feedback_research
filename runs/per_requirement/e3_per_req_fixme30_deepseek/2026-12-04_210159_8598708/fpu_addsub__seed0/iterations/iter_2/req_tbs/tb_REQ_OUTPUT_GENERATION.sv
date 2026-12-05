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
    
    // Task to wait for ready (enable stays asserted)
    task wait_for_ready();
        int wait_count = 0;
        while (!ready && wait_count < 200) begin
            @(posedge clk);
            #1;
            wait_count++;
        end
        if (wait_count >= 200) begin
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
    
    // Task to run a single operation with enable held high
    task run_operation(input logic op, input logic [1:0] rm, 
                       input logic [63:0] a, input logic [63:0] b,
                       input logic [63:0] expected, input string test_name);
        apply_reset();
        enable = 1;
        fpu_op = op;
        rmode = rm;
        opa = a;
        opb = b;
        @(posedge clk);
        #1;
        // Keep enable asserted until ready
        wait_for_ready();
        check_output(expected, test_name);
        enable = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Test 1: output_ready - Normal operation with ready asserted
    task test_output_ready();
        $display("Testing output_ready scenario...");
        // Test simple addition: 1.0 + 2.0 = 3.0
        run_operation(0, 2'b00, 
                     64'h3FF0000000000000, 64'h4000000000000000,
                     64'h4008000000000000, "output_ready normal addition");
        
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
        
        // Check ready is low immediately after enable (before pipeline completes)
        if (ready !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_not_ready: ready should be low during processing");
        end
        
        // Wait for ready to go high (enable stays asserted)
        wait_for_ready();
        enable = 0;
        
        test_count++;
        $display("PASS: output_not_ready scenario");
    endtask
    
    // Test 3: infinity_output - Check infinity handling
    task test_infinity_output();
        $display("Testing infinity_output scenario...");
        
        // Test addition with infinity: inf + 1.0 = inf
        run_operation(0, 2'b00,
                     64'h7FF0000000000000, 64'h3FF0000000000000,
                     64'h7FF0000000000000, "infinity_output positive infinity");
        
        // Test negative infinity: -inf + 1.0 = -inf
        run_operation(0, 2'b00,
                     64'hFFF0000000000000, 64'h3FF0000000000000,
                     64'hFFF0000000000000, "infinity_output negative infinity");
        
        // Test infinity subtraction: inf - 1.0 = inf
        run_operation(1, 2'b00,
                     64'h7FF0000000000000, 64'h3FF0000000000000,
                     64'h7FF0000000000000, "infinity_output infinity subtraction");
        
        test_count++;
        $display("PASS: infinity_output scenario");
    endtask
    
    // Test 4: normal_output - Check normal (non-infinity) outputs
    task test_normal_output();
        $display("Testing normal_output scenario...");
        
        // Test 1: 1.0 + 1.0 = 2.0
        run_operation(0, 2'b00,
                     64'h3FF0000000000000, 64'h3FF0000000000000,
                     64'h4000000000000000, "normal_output 1.0+1.0");
        
        // Test 2: 1.5 - 0.5 = 1.0
        run_operation(1, 2'b00,
                     64'h3FF8000000000000, 64'h3FE0000000000000,
                     64'h3FF0000000000000, "normal_output 1.5-0.5");
        
        // Test 3: 0.1 + 0.2 (correct IEEE 754 result is 0x3FD3333333333334)
        run_operation(0, 2'b00,
                     64'h3FB999999999999A, 64'h3FC999999999999A,
                     64'h3FD3333333333334, "normal_output 0.1+0.2");
        
        // Test 4: Different rounding modes
        // 1.0 + 2.0 = 3.0 with round towards zero
        run_operation(0, 2'b01,
                     64'h3FF0000000000000, 64'h4000000000000000,
                     64'h4008000000000000, "normal_output round towards zero");
        
        // Test 5: 1.0 + 2.0 = 3.0 with round towards +inf
        run_operation(0, 2'b10,
                     64'h3FF0000000000000, 64'h4000000000000000,
                     64'h4008000000000000, "normal_output round towards +inf");
        
        // Test 6: 1.0 + 2.0 = 3.0 with round towards -inf
        run_operation(0, 2'b11,
                     64'h3FF0000000000000, 64'h4000000000000000,
                     64'h4008000000000000, "normal_output round towards -inf");
        
        test_count++;
        $display("PASS: normal_output scenario");
    endtask
    
    // Test 5: Edge cases for output generation
    task test_edge_cases();
        $display("Testing edge cases...");
        
        // Test zero + zero = zero
        run_operation(0, 2'b00,
                     64'h0, 64'h0,
                     64'h0, "edge case 0+0");
        
        // Test NaN handling (should not be infinity)
        apply_reset();
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h7FF8000000000000; // NaN
        opb = 64'h3FF0000000000000; // 1.0
        
        @(posedge clk);
        #1;
        wait_for_ready();
        enable = 0;
        
        // NaN result should not be infinity
        if (out[62:52] == 11'h7FF && out[51:0] == 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] edge case: NaN result incorrectly became infinity");
        end
        
        // Test large numbers (overflow to infinity)
        run_operation(0, 2'b00,
                     64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF,
                     64'h7FF0000000000000, "edge case overflow to infinity");
        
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
        #200000;
        $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Testbench timeout");
    end

endmodule
