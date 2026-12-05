`timescale 1ns/1ps

module tb_REQ_NORMAL_CAPTURE;
    parameter SIZE = 8;
    
    // DUT signals
    logic [SIZE-1:0] din;
    logic clk;
    logic rst;
    logic [SIZE-1:0] q;
    logic se;
    logic [SIZE-1:0] si;
    logic [SIZE-1:0] so;
    
    // Expected value tracking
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
        #1;
        rst = 0;
        expected_q = '0;
        #1;
    endtask
    
    // Task to check current state
    task check_state(input string scenario);
        #1; // Small delay for settling
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: q mismatch. Expected %0h, got %0h", scenario, expected_q, q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: so mismatch. Expected %0h, got %0h", scenario, expected_q, so);
        end
    endtask
    
    // Task to perform normal capture
    task normal_capture(input [SIZE-1:0] data, input string scenario);
        // Set inputs for normal operation
        din = data;
        se = 0;
        si = '0;
        // Wait for rising edge
        @(posedge clk);
        #1; // Small delay after edge
        // Update expected value
        expected_q = data;
        // Check results
        check_state(scenario);
    endtask
    
    initial begin
        // Initialize signals
        din = '0;
        rst = 0;
        se = 0;
        si = '0;
        expected_q = '0;
        
        // Wait for initial stabilization
        #10;
        
        // Test scenario: normal_zero
        // Reset first to ensure known state
        apply_reset();
        check_state("normal_zero_after_reset");
        
        // Capture zero value
        normal_capture('0, "normal_zero");
        
        // Test scenario: normal_nonzero
        // Capture a non-zero value
        normal_capture(8'hA5, "normal_nonzero");
        
        // Test scenario: normal_distinct_inputs
        // Test multiple distinct values
        normal_capture(8'h00, "normal_distinct_inputs_0");
        normal_capture(8'hFF, "normal_distinct_inputs_1");
        normal_capture(8'h55, "normal_distinct_inputs_2");
        normal_capture(8'hAA, "normal_distinct_inputs_3");
        normal_capture(8'h01, "normal_distinct_inputs_4");
        normal_capture(8'h80, "normal_distinct_inputs_5");
        normal_capture(8'h7F, "normal_distinct_inputs_6");
        normal_capture(8'hFE, "normal_distinct_inputs_7");
        
        // Additional edge cases
        // Test that se=0 doesn't affect normal operation
        normal_capture(8'h12, "normal_with_se_low");
        
        // Test that si doesn't affect normal operation
        din = 8'h34;
        si = 8'hFF; // Should be ignored when se=0
        se = 0;
        @(posedge clk);
        #1;
        expected_q = 8'h34;
        check_state("normal_ignores_si");
        
        // Test consecutive captures
        normal_capture(8'h11, "consecutive_1");
        normal_capture(8'h22, "consecutive_2");
        normal_capture(8'h33, "consecutive_3");
        
        // Test that reset still works after captures
        apply_reset();
        check_state("reset_after_captures");
        
        // Final check that normal operation still works after reset
        normal_capture(8'h99, "normal_after_reset");
        
        // All tests passed
        $display("PASS: [REQ_NORMAL_CAPTURE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] Simulation timeout");
    end

endmodule
