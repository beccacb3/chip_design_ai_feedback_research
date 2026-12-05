`timescale 1ns/1ps

module tb_REQ_NORMAL_CAPTURE;
    parameter SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] din;
    logic            clk;
    logic            rst;
    logic [SIZE-1:0] q;
    logic            se;
    logic [SIZE-1:0] si;
    logic [SIZE-1:0] so;
    
    // Expected value
    logic [SIZE-1:0] expected_q;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // DUT instantiation
    dffr_async #(.SIZE(SIZE)) dut (
        .din(din),
        .clk(clk),
        .rst(rst),
        .q(q),
        .se(se),
        .si(si),
        .so(so)
    );
    
    // Task to apply reset
    task apply_reset();
        rst = 1;
        din = '0;
        si = '0;
        se = 0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    endtask
    
    // Task to check output
    task check_output(input string scenario);
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: q mismatch. Expected %0h, got %0h", scenario, expected_q, q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: so mismatch. Expected %0h, got %0h", scenario, expected_q, so);
        end
    endtask
    
    // Task to apply clock edge and check
    task apply_and_check(input logic [SIZE-1:0] data, input string scenario);
        din = data;
        se = 0;
        si = '0;
        @(negedge clk);
        expected_q = data;
        @(posedge clk);
        #1; // Small delay to allow outputs to settle
        check_output(scenario);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        din = '0;
        rst = 0;
        se = 0;
        si = '0;
        expected_q = '0;
        
        // Apply reset to initialize
        apply_reset();
        expected_q = '0;
        check_output("after_reset");
        
        // Scenario: normal_zero
        // Capture zero value
        apply_and_check('0, "normal_zero");
        
        // Scenario: normal_nonzero
        // Capture a non-zero value
        apply_and_check(8'hA5, "normal_nonzero");
        
        // Scenario: normal_distinct_inputs
        // Test multiple distinct values
        apply_and_check(8'h01, "normal_distinct_inputs_1");
        apply_and_check(8'h80, "normal_distinct_inputs_2");
        apply_and_check(8'hFF, "normal_distinct_inputs_3");
        apply_and_check(8'h55, "normal_distinct_inputs_4");
        apply_and_check(8'hAA, "normal_distinct_inputs_5");
        
        // Verify reset still works after captures
        rst = 1;
        @(negedge clk);
        expected_q = '0;
        #1;
        check_output("reset_after_captures");
        rst = 0;
        
        // Final check
        $display("PASS: [REQ_NORMAL_CAPTURE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] Simulation timeout");
    end

endmodule
