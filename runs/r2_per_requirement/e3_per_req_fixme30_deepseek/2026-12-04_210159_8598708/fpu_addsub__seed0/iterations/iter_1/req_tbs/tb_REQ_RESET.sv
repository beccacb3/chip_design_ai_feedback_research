`timescale 1ns/1ps

module tb_REQ_RESET;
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
    
    // Test task to check reset state
    task check_reset_state(input string scenario);
        // Sample after clock edge to avoid races
        @(negedge clk);
        if (out !== 64'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] %s - out not zero after reset, got %h", scenario, out);
        end
        if (ready !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] %s - ready not zero after reset, got %b", scenario, ready);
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
        
        // Assert reset
        rst = 1;
        @(negedge clk);
        @(negedge clk);
        
        // Check reset state
        check_reset_state("reset_asserted");
        
        // Deassert reset
        rst = 0;
        @(negedge clk);
    endtask
    
    // Test 2: reset_with_enable - reset asserted while enable is high
    task test_reset_with_enable();
        // Set enable high
        enable = 1;
        fpu_op = 1;
        rmode = 2'b10;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        // Assert reset
        rst = 1;
        @(negedge clk);
        @(negedge clk);
        
        // Check reset state
        check_reset_state("reset_with_enable");
        
        // Deassert reset
        rst = 0;
        enable = 0;
        @(negedge clk);
    endtask
    
    // Test 3: reset_without_enable - reset asserted while enable is low
    task test_reset_without_enable();
        // Set enable low
        enable = 0;
        fpu_op = 0;
        rmode = 2'b01;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        // Assert reset
        rst = 1;
        @(negedge clk);
        @(negedge clk);
        
        // Check reset state
        check_reset_state("reset_without_enable");
        
        // Deassert reset
        rst = 0;
        @(negedge clk);
    endtask
    
    // Test 4: Verify reset clears pipeline after operation
    task test_reset_clears_pipeline();
        // Start an operation
        rst = 0;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        
        // Wait a few cycles for pipeline to start
        repeat(3) @(negedge clk);
        
        // Assert reset mid-operation
        rst = 1;
        @(negedge clk);
        @(negedge clk);
        
        // Check reset state
        check_reset_state("reset_clears_pipeline");
        
        // Deassert reset
        rst = 0;
        enable = 0;
        @(negedge clk);
    endtask
    
    // Test 5: Verify reset with different input combinations
    task test_reset_different_inputs();
        // Test with NaN input
        enable = 1;
        fpu_op = 1;
        rmode = 2'b11;
        opa = 64'h7FF8000000000000; // NaN
        opb = 64'h7FF0000000000000; // Infinity
        
        rst = 1;
        @(negedge clk);
        @(negedge clk);
        
        check_reset_state("reset_different_inputs_NaN");
        
        rst = 0;
        enable = 0;
        @(negedge clk);
        
        // Test with zero inputs
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0000000000000000; // +0
        opb = 64'h8000000000000000; // -0
        
        rst = 1;
        @(negedge clk);
        @(negedge clk);
        
        check_reset_state("reset_different_inputs_zero");
        
        rst = 0;
        enable = 0;
        @(negedge clk);
    endtask
    
    // Test 6: Verify reset state persists
    task test_reset_persists();
        // Assert reset
        rst = 1;
        enable = 1;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h3FF0000000000000;
        opb = 64'h4000000000000000;
        
        // Check reset state over multiple cycles
        repeat(5) begin
            @(negedge clk);
            check_reset_state("reset_persists");
        end
        
        rst = 0;
        enable = 0;
        @(negedge clk);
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
        
        // Wait for initial stabilization
        @(negedge clk);
        
        // Run all reset tests
        test_reset_asserted();
        test_reset_with_enable();
        test_reset_without_enable();
        test_reset_clears_pipeline();
        test_reset_different_inputs();
        test_reset_persists();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_RESET] Testbench timeout");
    end

endmodule
