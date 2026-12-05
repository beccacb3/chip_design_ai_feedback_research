`timescale 1ns/1ps

module tb_REQ_NORMAL_CAPTURE;
    parameter SIZE = 4;
    
    // DUT signals
    logic [SIZE-1:0] din;
    logic clk;
    logic rst;
    logic [SIZE-1:0] q;
    logic se;
    logic [SIZE-1:0] si;
    logic [SIZE-1:0] so;
    
    // Expected values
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
        se = 0;
        si = '0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    endtask
    
    // Task to check current state
    task check_state(input string scenario);
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: q = %0h, expected = %0h", scenario, q, expected_q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: so = %0h, expected = %0h", scenario, so, expected_q);
        end
    endtask
    
    // Task to perform normal capture
    task normal_capture(input [SIZE-1:0] data, input string scenario);
        // Set inputs for normal operation
        din = data;
        se = 0;
        si = '0;
        rst = 0;
        
        // Wait for rising edge
        @(posedge clk);
        #1; // Small delay to avoid race
        
        // Update expected value
        expected_q = data;
        
        // Check after capture
        check_state(scenario);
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
        check_state("after_reset");
        
        // Scenario: normal_zero
        // Capture zero value
        normal_capture('0, "normal_zero");
        
        // Scenario: normal_nonzero
        // Capture a non-zero value
        normal_capture(4'hA, "normal_nonzero");
        
        // Scenario: normal_distinct_inputs
        // Capture multiple distinct values
        normal_capture(4'h5, "normal_distinct_inputs_1");
        normal_capture(4'hF, "normal_distinct_inputs_2");
        normal_capture(4'h3, "normal_distinct_inputs_3");
        normal_capture(4'hC, "normal_distinct_inputs_4");
        
        // Verify that se=0 doesn't affect normal operation
        // Test with se=0 and different din values
        normal_capture(4'h7, "normal_se_zero_1");
        normal_capture(4'h2, "normal_se_zero_2");
        
        // Test with si set but se=0 (should still capture din)
        din = 4'h9;
        se = 0;
        si = 4'h1; // Different from din
        rst = 0;
        @(posedge clk);
        #1;
        expected_q = 4'h9;
        check_state("normal_si_ignored");
        
        // Test with rst=0 and se=0, multiple captures
        // Verify q holds value between clock edges
        din = 4'h6;
        se = 0;
        rst = 0;
        @(negedge clk);
        #1;
        // q should still hold previous value
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] hold_between_edges: q = %0h, expected = %0h", q, expected_q);
        end
        
        // Capture new value
        @(posedge clk);
        #1;
        expected_q = 4'h6;
        check_state("normal_hold_and_capture");
        
        // Test with all bits set
        normal_capture({SIZE{1'b1}}, "normal_all_ones");
        
        // Test with alternating pattern
        normal_capture(4'b1010, "normal_alternating");
        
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
