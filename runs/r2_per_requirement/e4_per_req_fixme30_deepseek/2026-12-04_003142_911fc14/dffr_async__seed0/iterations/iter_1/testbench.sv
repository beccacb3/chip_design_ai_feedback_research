`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;
    parameter SIZE = 4;
    
    // DUT signals
    logic [SIZE-1:0] din;
    logic            clk;
    logic            rst;
    logic [SIZE-1:0] q;
    logic            se;
    logic [SIZE-1:0] si;
    logic [SIZE-1:0] so;
    
    // Testbench control
    int test_count = 0;
    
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
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Task to check reset behavior
    task check_reset(input string scenario);
        if (q !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: q not reset to 0, got %0h", scenario, q); end
        end
        if (so !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: so not reset to 0, got %0h", scenario, so); end
        end
        test_count++;
    endtask
    
    // Task to setup non-reset state in normal mode
    task setup_normal_state(input [SIZE-1:0] data);
        rst = 0;
        se = 0;
        din = data;
        si = '0;
        @(negedge clk);
        @(posedge clk);
        #2;
        if (q !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: q did not load data %0h, got %0h", data, q); end
        end
        if (so !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: so did not reflect data %0h, got %0h", data, so); end
        end
    endtask
    
    // Task to setup non-reset state in scan mode
    task setup_scan_state(input [SIZE-1:0] data);
        rst = 0;
        se = 1;
        si = data;
        din = ~data;  // Different from scan data to verify selection
        @(negedge clk);
        @(posedge clk);
        #2;
        if (q !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: scan data not loaded, got %0h", q); end
        end
        if (so !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: so not reflecting scan data, got %0h", so); end
        end
    endtask
    
    // Task to assert reset and check
    task assert_reset_check(input string scenario);
        rst = 1;
        #2;
        check_reset(scenario);
        rst = 0;
        #1;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        rst = 0;
        se = 0;
        din = '0;
        si = '0;
        
        // Wait for initial state
        @(negedge clk);
        #2;
        
        // Test 1: Reset with clock low
        begin
            setup_normal_state('hF);
            @(negedge clk);
            #1;
            assert_reset_check("reset_clock_low");
        end
        
        // Test 2: Reset with clock high
        begin
            setup_normal_state('hA);
            @(posedge clk);
            #1;
            assert_reset_check("reset_clock_high");
        end
        
        // Test 3: Reset in normal mode
        begin
            setup_normal_state('h5);
            assert_reset_check("reset_normal_mode");
        end
        
        // Test 4: Reset in scan mode
        begin
            setup_scan_state('h3);
            assert_reset_check("reset_scan_mode");
        end
        
        // Test 5: Reset during clock edge
        begin
            setup_normal_state('hC);
            @(posedge clk);
            rst = 1;
            #2;
            check_reset("reset_at_clock_edge");
            rst = 0;
            #1;
        end
        
        // Test 6: Reset with all ones data
        begin
            setup_normal_state('hF);
            assert_reset_check("reset_all_ones_data");
        end
        
        // Test 7: Reset with alternating pattern
        begin
            setup_normal_state('hA);
            assert_reset_check("reset_alternating_pattern");
        end
        
        // Test 8: Reset with scan mode and alternating pattern
        begin
            setup_scan_state('h5);
            assert_reset_check("reset_scan_alternating");
        end
        
        // Test 9: Short reset pulse
        begin
            setup_normal_state('h7);
            rst = 1;
            #0.5;
            check_reset("short_reset_pulse");
            rst = 0;
            #1;
        end
        
        // Test 10: Reset then continue operation
        begin
            setup_normal_state('h9);
            assert_reset_check("reset_then_continue");
            
            // Continue with normal operation
            @(negedge clk);
            din = 'hB;
            se = 0;
            @(posedge clk);
            #2;
            if (q !== 'hB) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_then_continue: q did not load new data after reset, got %0h", q); end
            end
            test_count++;
        end
        
        // Verify all tests executed
        if (test_count < 10) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Not all tests executed. Expected 10, got %0d", test_count); end
        end
        
        $display("PASS: [REQ_ASYNC_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_NORMAL_CAPTURE =====
module tb_REQ_NORMAL_CAPTURE;
    reg __req_done = 1'b0;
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: q mismatch. Expected %0h, got %0h", scenario, expected_q, q); end
        end
        if (so !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: so mismatch. Expected %0h, got %0h", scenario, expected_q, so); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] final check: q mismatch. Expected %0h, got %0h", expected_q, q); end
        end
        if (so !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] final check: so mismatch. Expected %0h, got %0h", expected_q, so); end
        end
        
        $display("PASS: [REQ_NORMAL_CAPTURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected changes
    always @(posedge clk) begin
        if (!rst && !se) begin
            // During normal operation, q should update to din
            #1;
            if (q !== din) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q did not capture din on clock edge. Expected %0h, got %0h", din, q); end
            end
        end
    end
    
endmodule

// ===== Requirement Group: REQ_SCAN_CAPTURE =====
module tb_REQ_SCAN_CAPTURE;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: q mismatch. Expected %0h, got %0h", test_name, expected, q); end
            end
            if (so !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: so mismatch. Expected %0h, got %0h", test_name, expected, so); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module dffr_async_combined_tb;
    tb_REQ_ASYNC_RESET u_REQ_ASYNC_RESET();
    tb_REQ_NORMAL_CAPTURE u_REQ_NORMAL_CAPTURE();
    tb_REQ_SCAN_CAPTURE u_REQ_SCAN_CAPTURE();

    initial begin
        wait (u_REQ_ASYNC_RESET.__req_done && u_REQ_NORMAL_CAPTURE.__req_done && u_REQ_SCAN_CAPTURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
