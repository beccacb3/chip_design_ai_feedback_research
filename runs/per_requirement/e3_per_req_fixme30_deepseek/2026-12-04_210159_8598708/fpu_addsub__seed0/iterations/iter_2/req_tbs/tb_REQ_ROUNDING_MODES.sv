`timescale 1ns/1ps

module tb_REQ_ROUNDING_MODES;
    // DUT interface signals
    logic clk, rst, enable, fpu_op;
    logic [1:0] rmode;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
    // Testbench control
    int test_count = 0;
    
    // Clock period
    localparam int CLK_PERIOD = 10;
    localparam int MAX_TIMEOUT = 5000;
    localparam int RESET_CYCLES = 20;
    localparam int ENABLE_CYCLES = 3;
    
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
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    // Reset task with extended reset duration
    task reset_dut();
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0000000000000000;
        opb = 64'h0000000000000000;
        repeat (RESET_CYCLES) @(negedge clk);
        rst = 0;
        // Wait for pipeline to fully settle after reset deassertion
        repeat (5) @(negedge clk);
    endtask
    
    // Wait for ready with extended timeout
    task wait_ready();
        int timeout_count = 0;
        while (!ready && timeout_count < MAX_TIMEOUT) begin
            @(posedge clk);
            timeout_count++;
        end
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Timeout waiting for ready");
        end
    endtask
    
    // Wait for ready to deassert (pipeline drain)
    task wait_ready_low();
        int timeout_count = 0;
        while (ready && timeout_count < MAX_TIMEOUT) begin
            @(posedge clk);
            timeout_count++;
        end
        if (ready) begin
            $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Timeout waiting for ready low");
        end
    endtask
    
    // Check result task
    task check_result(input [63:0] expected, input string test_name);
        wait_ready();
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_ROUNDING_MODES] %s: Expected %h, got %h", test_name, expected, out);
        end
        test_count++;
        wait_ready_low();
    endtask
    
    // Helper function to create double from components
    function [63:0] make_double(input logic sign, input logic [10:0] exp, input logic [51:0] mant);
        return {sign, exp, mant};
    endfunction
    
    // Task to apply stimulus and wait for result
    task apply_and_check(input logic op, input logic [1:0] rm, 
                        input logic [63:0] a, input logic [63:0] b,
                        input logic [63:0] expected, input string test_name);
        // Reset DUT before each test
        reset_dut();
        
        // Apply stimulus with enable held for multiple cycles
        @(negedge clk);
        enable = 1;
        fpu_op = op;
        rmode = rm;
        opa = a;
        opb = b;
        
        // Hold enable for multiple clock cycles to ensure proper latching
        repeat (ENABLE_CYCLES) @(negedge clk);
        enable = 0;
        
        // Wait for pipeline to process and check result
        check_result(expected, test_name);
        
        // Allow pipeline to fully drain before next test
        repeat (5) @(negedge clk);
    endtask
    
    // Test round-to-nearest-even (rmode=00)
    task test_round_nearest();
        // Test 1: 1.0 + 1.0 = 2.0 (exact)
        apply_and_check(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000, 
                       64'h4000000000000000, "RNE: 1.0+1.0");
        
        // Test 2: 1.0 + 2^-52 (tie case, round to even)
        apply_and_check(0, 2'b00, 64'h3FF0000000000000, 64'h3B00000000000000, 
                       64'h3FF0000000000000, "RNE: 1.0+2^-52 (tie to even)");
        
        // Test 3: 1.0 + 2^-52 + 2^-53 (round up)
        apply_and_check(0, 2'b00, 64'h3FF0000000000000, 64'h3B00000000000001, 
                       64'h3FF0000000000001, "RNE: 1.0+2^-52+2^-53 (round up)");
        
        // Test 4: 1.0 - 2^-53 (round down)
        apply_and_check(1, 2'b00, 64'h3FF0000000000000, 64'h3B00000000000000, 
                       64'h3FEFFFFFFFFFFFFF, "RNE: 1.0-2^-52 (round down)");
    endtask
    
    // Test round-toward-zero (rmode=01)
    task test_round_toward_zero();
        // Test 1: 1.0 + 2^-52 (truncate)
        apply_and_check(0, 2'b01, 64'h3FF0000000000000, 64'h3B00000000000000, 
                       64'h3FF0000000000000, "RTZ: 1.0+2^-52 (truncate)");
        
        // Test 2: 1.0 + 2^-52 + 2^-53 (truncate)
        apply_and_check(0, 2'b01, 64'h3FF0000000000000, 64'h3B00000000000001, 
                       64'h3FF0000000000000, "RTZ: 1.0+2^-52+2^-53 (truncate)");
        
        // Test 3: 1.0 - 2^-52 (truncate)
        apply_and_check(1, 2'b01, 64'h3FF0000000000000, 64'h3B00000000000000, 
                       64'h3FEFFFFFFFFFFFFF, "RTZ: 1.0-2^-52 (truncate)");
    endtask
    
    // Test round-toward-positive-infinity (rmode=10)
    task test_round_posinf();
        // Test 1: 1.0 + 2^-52 (round up)
        apply_and_check(0, 2'b10, 64'h3FF0000000000000, 64'h3B00000000000000, 
                       64'h3FF0000000000001, "RPI: 1.0+2^-52 (round up)");
        
        // Test 2: 1.0 - 2^-52 (round up)
        apply_and_check(1, 2'b10, 64'h3FF0000000000000, 64'h3B00000000000000, 
                       64'h3FEFFFFFFFFFFFFF, "RPI: 1.0-2^-52 (round up)");
        
        // Test 3: -1.0 + 2^-52 (round toward +inf, so truncate)
        apply_and_check(0, 2'b10, 64'hBFF0000000000000, 64'h3B00000000000000, 
                       64'hBFEFFFFFFFFFFFFF, "RPI: -1.0+2^-52 (truncate)");
    endtask
    
    // Test round-toward-negative-infinity (rmode=11)
    task test_round_neginf();
        // Test 1: 1.0 + 2^-52 (round down)
        apply_and_check(0, 2'b11, 64'h3FF0000000000000, 64'h3B00000000000000, 
                       64'h3FF0000000000000, "RNI: 1.0+2^-52 (round down)");
        
        // Test 2: 1.0 - 2^-52 (round down)
        apply_and_check(1, 2'b11, 64'h3FF0000000000000, 64'h3B00000000000000, 
                       64'h3FEFFFFFFFFFFFFF, "RNI: 1.0-2^-52 (round down)");
        
        // Test 3: -1.0 + 2^-52 (round toward -inf, so round up)
        apply_and_check(0, 2'b11, 64'hBFF0000000000000, 64'h3B00000000000000, 
                       64'hBFEFFFFFFFFFFFFF, "RNI: -1.0+2^-52 (round up)");
    endtask
    
    // Test rounding triggers and disabled cases
    task test_rounding_triggers();
        // Test rounding disabled (exact result)
        apply_and_check(0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000, 
                       64'h4000000000000000, "Exact result no rounding");
        
        // Test rounding trigger with different modes
        // RNE trigger
        apply_and_check(0, 2'b00, 64'h3FF0000000000000, 64'h3B00000000000001, 
                       64'h3FF0000000000001, "RNE trigger");
        
        // RPI trigger
        apply_and_check(0, 2'b10, 64'h3FF0000000000000, 64'h3B00000000000000, 
                       64'h3FF0000000000001, "RPI trigger");
        
        // RNI trigger
        apply_and_check(0, 2'b11, 64'h3FF0000000000000, 64'h3B00000000000000, 
                       64'h3FF0000000000000, "RNI trigger");
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_ROUNDING_MODES tests");
        reset_dut();
        
        test_round_nearest();
        test_round_toward_zero();
        test_round_posinf();
        test_round_neginf();
        test_rounding_triggers();
        
        $display("PASS: [REQ_ROUNDING_MODES]");
        $finish;
    end
    
endmodule
