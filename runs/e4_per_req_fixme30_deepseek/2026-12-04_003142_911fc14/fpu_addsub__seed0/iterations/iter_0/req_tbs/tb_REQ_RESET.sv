`timescale 1ns/1ps

module tb_REQ_RESET;
    // DUT signals
    logic clk;
    logic rst;
    logic enable;
    logic fpu_op;
    logic [1:0] rmode;
    logic [63:0] opa;
    logic [63:0] opb;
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
    
    // Test task to check reset state
    task check_reset_state(input string scenario);
        // Check output is zero
        if (out !== 64'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] %s - out = %h, expected 0", scenario, out);
        end
        // Check ready is zero
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] %s - ready = %b, expected 0", scenario, ready);
        end
    endtask
    
    // Test 1: reset_asserted - basic reset with no enable
    task test_reset_asserted();
        // Initialize inputs
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        // Apply reset
        rst = 1;
        @(posedge clk);
        #1; // Sample after clock edge
        
        check_reset_state("reset_asserted");
        
        // Keep reset asserted for multiple cycles
        repeat (3) @(posedge clk);
        #1;
        check_reset_state("reset_asserted_multiple_cycles");
        
        // Release reset
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Test 2: reset_with_enable - reset asserted while enable is high
    task test_reset_with_enable();
        // Set enable high
        enable = 1;
        fpu_op = 1;
        rmode = 2'b10;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        // Apply reset
        rst = 1;
        @(posedge clk);
        #1;
        
        check_reset_state("reset_with_enable");
        
        // Keep reset asserted for multiple cycles
        repeat (3) @(posedge clk);
        #1;
        check_reset_state("reset_with_enable_multiple_cycles");
        
        // Release reset
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Test 3: reset_without_enable - reset asserted with enable low
    task test_reset_without_enable();
        // Set enable low
        enable = 0;
        fpu_op = 0;
        rmode = 2'b01;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        // Apply reset
        rst = 1;
        @(posedge clk);
        #1;
        
        check_reset_state("reset_without_enable");
        
        // Keep reset asserted for multiple cycles
        repeat (3) @(posedge clk);
        #1;
        check_reset_state("reset_without_enable_multiple_cycles");
        
        // Release reset
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Test 4: reset after operation - verify clean state after reset
    task test_reset_after_operation();
        // First perform a normal operation
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        // Wait for operation to complete
        @(posedge clk);
        #1;
        
        // Now apply reset
        rst = 1;
        enable = 0;
        @(posedge clk);
        #1;
        
        check_reset_state("reset_after_operation");
        
        // Release reset
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Test 5: reset with different input combinations
    task test_reset_different_inputs();
        // Test with NaN input
        enable = 1;
        fpu_op = 1;
        rmode = 2'b11;
        opa = 64'h7FF8000000000000; // NaN
        opb = 64'h7FF0000000000000; // Infinity
        
        rst = 1;
        @(posedge clk);
        #1;
        check_reset_state("reset_with_nan_infinity");
        
        // Test with negative numbers
        opa = 64'hBFF0000000000000; // -1.0
        opb = 64'hC000000000000000; // -2.0
        
        @(posedge clk);
        #1;
        check_reset_state("reset_with_negative_numbers");
        
        // Test with denormal numbers
        opa = 64'h0000000000000001; // smallest denormal
        opb = 64'h000FFFFFFFFFFFFF; // largest denormal
        
        @(posedge clk);
        #1;
        check_reset_state("reset_with_denormal_numbers");
        
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Test 6: reset timing - check reset takes effect immediately
    task test_reset_timing();
        // Start with normal operation
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        // Wait a few cycles
        repeat (2) @(posedge clk);
        #1;
        
        // Assert reset
        rst = 1;
        #1; // Check immediately after asserting reset
        check_reset_state("reset_immediate");
        
        // Check at next clock edge
        @(posedge clk);
        #1;
        check_reset_state("reset_at_clock_edge");
        
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all signals
        rst = 0;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        
        // Wait for initial reset
        #10;
        
        // Run all reset tests
        test_reset_asserted();
        test_reset_with_enable();
        test_reset_without_enable();
        test_reset_after_operation();
        test_reset_different_inputs();
        test_reset_timing();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_RESET] Testbench timeout");
    end
    
endmodule
