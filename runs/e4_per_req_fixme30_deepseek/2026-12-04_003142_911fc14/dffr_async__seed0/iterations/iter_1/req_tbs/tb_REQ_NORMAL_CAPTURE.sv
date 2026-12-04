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
        se = 0;
        si = '0;
        @(negedge clk);
        #1;
        rst = 0;
        #1;
    endtask
    
    // Task to check output
    task check_output(input string scenario);
        #1; // Small delay for output settling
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
        rst = 0;
        
        // Wait for rising edge
        @(posedge clk);
        #1; // Small delay after edge
        
        // Update expected value
        expected_q = data;
        
        // Check output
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
        normal_capture(4'h0, "normal_distinct_inputs_5");
        normal_capture(4'h7, "normal_distinct_inputs_6");
        
        // Additional edge cases
        // Test with all bits set
        normal_capture({SIZE{1'b1}}, "all_ones");
        
        // Test with alternating pattern
        normal_capture(4'b1010, "alternating_pattern");
        
        // Test with single bit set
        normal_capture(4'b0001, "single_bit");
        
        // Test with single bit set at MSB
        normal_capture(4'b1000, "msb_bit");
        
        // Test with random pattern
        normal_capture(4'b0110, "random_pattern");
        
        // Verify that se=0 doesn't affect normal operation
        // by checking multiple captures with se=0
        repeat (5) begin
            static int i = 0;
            logic [SIZE-1:0] test_data;
            test_data = $urandom & ((1 << SIZE) - 1);
            normal_capture(test_data, $sformatf("random_capture_%0d", i));
            i++;
        end
        
        // Final check: ensure q and so still match after all operations
        #1;
        if (q !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] final check: q mismatch. Expected %0h, got %0h", expected_q, q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] final check: so mismatch. Expected %0h, got %0h", expected_q, so);
        end
        
        $display("PASS: [REQ_NORMAL_CAPTURE]");
        $finish;
    end
    
    // Monitor for unexpected changes
    always @(posedge clk) begin
        if (!rst && !se) begin
            // During normal operation, q should update to din
            #1;
            if (q !== din) begin
                $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q did not capture din on clock edge. Expected %0h, got %0h", din, q);
            end
        end
    end
    
endmodule
