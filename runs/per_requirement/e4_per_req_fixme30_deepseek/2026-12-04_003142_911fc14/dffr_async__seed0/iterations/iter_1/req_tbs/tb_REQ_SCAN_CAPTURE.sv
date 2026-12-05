`timescale 1ns/1ps

module tb_REQ_SCAN_CAPTURE;
    parameter SIZE = 4;
    
    // DUT signals
    reg [SIZE-1:0] din;
    reg clk;
    reg rst;
    wire [SIZE-1:0] q;
    reg se;
    reg [SIZE-1:0] si;
    wire [SIZE-1:0] so;
    
    // Expected values
    reg [SIZE-1:0] expected_q;
    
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
        begin
            rst = 1;
            din = {SIZE{1'b0}};
            si = {SIZE{1'b0}};
            se = 0;
            @(negedge clk);
            rst = 0;
            @(negedge clk);
        end
    endtask
    
    // Task to check outputs
    task check_outputs(input [SIZE-1:0] expected, input string test_name);
        begin
            if (q !== expected) begin
                $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: q mismatch. Expected %0h, got %0h", test_name, expected, q);
            end
            if (so !== expected) begin
                $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: so mismatch. Expected %0h, got %0h", test_name, expected, so);
            end
        end
    endtask
    
    // Task to perform scan capture
    task scan_capture(input [SIZE-1:0] scan_in, input [SIZE-1:0] data_in, input string test_name);
        begin
            // Set up scan mode
            se = 1;
            si = scan_in;
            din = data_in;
            
            // Wait for rising edge
            @(posedge clk);
            #1; // Small delay to avoid race
            
            // Expected behavior: q captures si when se=1
            expected_q = scan_in;
            
            // Check outputs
            check_outputs(expected_q, test_name);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        din = {SIZE{1'b0}};
        rst = 0;
        se = 0;
        si = {SIZE{1'b0}};
        expected_q = {SIZE{1'b0}};
        
        // Apply reset
        apply_reset();
        check_outputs({SIZE{1'b0}}, "reset");
        
        // Test 1: scan_zero - scan in all zeros
        scan_capture({SIZE{1'b0}}, {SIZE{1'b1}}, "scan_zero");
        
        // Test 2: scan_nonzero - scan in all ones
        scan_capture({SIZE{1'b1}}, {SIZE{1'b0}}, "scan_nonzero");
        
        // Test 3: scan_distinct_inputs - scan in alternating pattern
        scan_capture(4'b1010, 4'b0101, "scan_distinct_inputs_1");
        
        // Test 4: scan_distinct_inputs - scan in complementary pattern
        scan_capture(4'b0101, 4'b1010, "scan_distinct_inputs_2");
        
        // Test 5: Verify normal operation still works after scan tests
        se = 0;
        din = 4'b1100;
        @(posedge clk);
        #1;
        expected_q = 4'b1100;
        check_outputs(expected_q, "normal_operation_after_scan");
        
        // Test 6: Verify scan mode with different data
        scan_capture(4'b1110, 4'b0001, "scan_mixed_pattern");
        
        // Test 7: Verify reset overrides scan
        rst = 1;
        se = 1;
        si = 4'b1111;
        @(negedge clk);
        #1;
        check_outputs({SIZE{1'b0}}, "reset_overrides_scan");
        rst = 0;
        
        // Test 8: Verify scan capture after reset
        scan_capture(4'b1001, 4'b0110, "scan_after_reset");
        
        $display("PASS: [REQ_SCAN_CAPTURE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Testbench timeout");
    end

endmodule
