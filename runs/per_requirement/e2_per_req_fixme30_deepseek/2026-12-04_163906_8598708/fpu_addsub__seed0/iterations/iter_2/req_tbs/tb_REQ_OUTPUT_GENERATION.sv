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
    
    // Clock period
    localparam TIME_CLK = 10;
    localparam PIPELINE_LATENCY = 16; // Based on pipeline stages mentioned in spec
    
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
        forever #(TIME_CLK/2) clk = ~clk;
    end
    
    // Task: Reset DUT
    task reset_dut();
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0000000000000000;
        opb = 64'h0000000000000000;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
        // Wait for pipeline to fully reset
        repeat(5) @(posedge clk);
        #1;
    endtask
    
    // Task: Apply operation and wait for ready
    task apply_op(input logic [63:0] a, input logic [63:0] b, 
                  input logic op, input logic [1:0] rm);
        // Deassert enable and wait for pipeline to drain
        enable = 0;
        // Wait for ready to go low (with timeout)
        fork
            begin
                wait(ready == 0);
            end
            begin
                #(TIME_CLK * 10);
            end
        join_any
        disable fork;
        
        // Apply new inputs
        opa = a;
        opb = b;
        fpu_op = op;
        rmode = rm;
        enable = 1;
        
        // Wait for ready to be asserted (with timeout)
        fork
            begin
                wait(ready == 1);
            end
            begin
                #(TIME_CLK * (PIPELINE_LATENCY + 5));
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Timeout waiting for ready");
            end
        join_any
        disable fork;
        #1; // Sample after ready
    endtask
    
    // Task: Check output
    task check_output(input logic [63:0] expected, input string test_name);
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] %s: Expected %h, got %h", 
                   test_name, expected, out);
        end
    endtask
    
    // Task: Check ready signal
    task check_ready(input logic expected, input string test_name);
        if (ready !== expected) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] %s: Expected ready=%b, got %b", 
                   test_name, expected, ready);
        end
    endtask
    
    // Test 1: output_ready - Normal operation produces ready output
    task test_output_ready();
        logic [63:0] expected;
        // 1.0 + 1.0 = 2.0
        expected = 64'h4000000000000000;
        apply_op(64'h3FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        check_ready(1, "output_ready");
        check_output(expected, "output_ready");
        #(TIME_CLK);
    endtask
    
    // Test 2: output_not_ready - Before enable, ready should be low
    task test_output_not_ready();
        enable = 0;
        #(TIME_CLK);
        check_ready(0, "output_not_ready");
        #(TIME_CLK);
    endtask
    
    // Test 3: infinity_output - Infinity input produces infinity output
    task test_infinity_output();
        logic [63:0] expected;
        // +inf + 1.0 = +inf
        expected = 64'h7FF0000000000000;
        apply_op(64'h7FF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        check_ready(1, "infinity_output");
        check_output(expected, "infinity_output");
        #(TIME_CLK);
        
        // -inf + 1.0 = -inf
        expected = 64'hFFF0000000000000;
        apply_op(64'hFFF0000000000000, 64'h3FF0000000000000, 0, 2'b00);
        check_ready(1, "infinity_output");
        check_output(expected, "infinity_output");
        #(TIME_CLK);
        
        // 1.0 + +inf = +inf
        expected = 64'h7FF0000000000000;
        apply_op(64'h3FF0000000000000, 64'h7FF0000000000000, 0, 2'b00);
        check_ready(1, "infinity_output");
        check_output(expected, "infinity_output");
        #(TIME_CLK);
    endtask
    
    // Test 4: normal_output - Normal numbers produce correct results
    task test_normal_output();
        logic [63:0] expected;
        
        // 1.0 + 2.0 = 3.0
        expected = 64'h4008000000000000;
        apply_op(64'h3FF0000000000000, 64'h4000000000000000, 0, 2'b00);
        check_ready(1, "normal_output");
        check_output(expected, "normal_output");
        #(TIME_CLK);
        
        // 1.0 - 0.5 = 0.5
        expected = 64'h3FE0000000000000;
        apply_op(64'h3FF0000000000000, 64'h3FE0000000000000, 1, 2'b00);
        check_ready(1, "normal_output");
        check_output(expected, "normal_output");
        #(TIME_CLK);
        
        // 0.5 + 0.25 = 0.75
        expected = 64'h3FE8000000000000;
        apply_op(64'h3FE0000000000000, 64'h3FD0000000000000, 0, 2'b00);
        check_ready(1, "normal_output");
        check_output(expected, "normal_output");
        #(TIME_CLK);
        
        // 1.0 + 0.0 = 1.0
        expected = 64'h3FF0000000000000;
        apply_op(64'h3FF0000000000000, 64'h0000000000000000, 0, 2'b00);
        check_ready(1, "normal_output");
        check_output(expected, "normal_output");
        #(TIME_CLK);
    endtask
    
    // Main test sequence
    initial begin
        reset_dut();
        
        // Test output_not_ready first (after reset)
        test_output_not_ready();
        
        // Test normal output
        test_normal_output();
        
        // Test infinity output
        test_infinity_output();
        
        // Test output_ready
        test_output_ready();
        
        // All tests passed
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Simulation timeout");
    end

endmodule
