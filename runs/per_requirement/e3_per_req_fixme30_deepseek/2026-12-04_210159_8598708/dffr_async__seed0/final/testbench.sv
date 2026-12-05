`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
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
    
    // Testbench control
    logic [SIZE-1:0] expected_q;
    integer test_count;
    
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
    
    // Task to check reset behavior
    task check_reset;
        input string scenario;
        begin
            // Apply reset
            rst = 1;
            #1; // Small delay for reset to propagate
            
            // Check q and so are zero
            if (q !== '0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: q not reset to 0, got %0h", scenario, q); end
            end
            if (so !== '0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: so not reset to 0, got %0h", scenario, so); end
            end
            
            // Deassert reset
            rst = 0;
            #1;
        end
    endtask
    
    // Task to setup non-zero state before reset check
    task setup_nonzero_state;
        begin
            // Setup normal mode with non-zero data
            se = 0;
            din = 'hA; // Non-zero data
            rst = 0;
            @(posedge clk);
            #1;
            
            // Verify data was captured
            if (q !== 'hA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: Failed to capture data, q=%0h", q); end
            end
        end
    endtask
    
    // Task to setup non-zero state in scan mode
    task setup_nonzero_scan_state;
        begin
            // Setup scan mode with non-zero data
            se = 1;
            si = 'h5; // Non-zero scan data
            rst = 0;
            @(posedge clk);
            #1;
            
            // Verify data was captured
            if (q !== 'h5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup_scan: Failed to capture scan data, q=%0h", q); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        din = '0;
        rst = 0;
        se = 0;
        si = '0;
        test_count = 0;
        
        // Wait for initial reset
        #10;
        
        // Test 1: reset_clock_low - Reset while clock is low
        $display("Testing reset_clock_low scenario...");
        // Setup non-zero state first
        setup_nonzero_state();
        test_count++;
        
        // Ensure clock is low
        wait (clk == 0);
        #1;
        check_reset("reset_clock_low");
        test_count++;
        
        // Test 2: reset_clock_high - Reset while clock is high
        $display("Testing reset_clock_high scenario...");
        // Setup non-zero state first
        setup_nonzero_state();
        test_count++;
        
        // Ensure clock is high
        wait (clk == 1);
        #1;
        check_reset("reset_clock_high");
        test_count++;
        
        // Test 3: reset_normal_mode - Reset in normal mode (se=0)
        $display("Testing reset_normal_mode scenario...");
        // Setup non-zero state in normal mode
        setup_nonzero_state();
        test_count++;
        
        // Apply reset in normal mode
        se = 0;
        rst = 1;
        #1;
        
        // Check reset
        if (q !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_normal_mode: q not reset to 0, got %0h", q); end
        end
        if (so !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_normal_mode: so not reset to 0, got %0h", so); end
        end
        rst = 0;
        test_count++;
        
        // Test 4: reset_scan_mode - Reset in scan mode (se=1)
        $display("Testing reset_scan_mode scenario...");
        // Setup non-zero state in scan mode
        setup_nonzero_scan_state();
        test_count++;
        
        // Apply reset in scan mode
        se = 1;
        rst = 1;
        #1;
        
        // Check reset
        if (q !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_scan_mode: q not reset to 0, got %0h", q); end
        end
        if (so !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_scan_mode: so not reset to 0, got %0h", so); end
        end
        rst = 0;
        test_count++;
        
        // Additional edge case: Reset during clock edge
        $display("Testing reset during clock edge...");
        // Setup non-zero state
        setup_nonzero_state();
        test_count++;
        
        // Apply reset exactly at clock edge
        @(posedge clk);
        rst = 1;
        #1;
        
        // Check reset
        if (q !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_at_edge: q not reset to 0, got %0h", q); end
        end
        if (so !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_at_edge: so not reset to 0, got %0h", so); end
        end
        rst = 0;
        test_count++;
        
        // Verify normal operation still works after reset
        $display("Verifying normal operation after reset...");
        se = 0;
        din = 'hF;
        @(posedge clk);
        #1;
        
        if (q !== 'hF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_normal: q not correct after reset, got %0h", q); end
        end
        if (so !== 'hF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_normal: so not correct after reset, got %0h", so); end
        end
        test_count++;
        
        // Verify scan operation still works after reset
        $display("Verifying scan operation after reset...");
        se = 1;
        si = 'h3;
        @(posedge clk);
        #1;
        
        if (q !== 'h3) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_scan: q not correct after reset, got %0h", q); end
        end
        if (so !== 'h3) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_scan: so not correct after reset, got %0h", so); end
        end
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        $display("Total checks performed: %0d", test_count);
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_NORMAL_CAPTURE =====
module tb_REQ_NORMAL_CAPTURE;
    reg __req_done = 1'b0;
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] Simulation timeout"); end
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
      #1;
      if (q !== {SIZE{1'b0}} || so !== {SIZE{1'b0}}) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Reset failed: q=%0h, so=%0h", q, so); end
      end
      rst = 0;
      @(negedge clk);
      #1;
    end
  endtask
  
  // Task to check scan capture
  task check_scan_capture(input [SIZE-1:0] scan_in, input [SIZE-1:0] expected);
    begin
      se = 1;
      si = scan_in;
      din = ~scan_in; // Ensure din is different to verify scan path
      @(negedge clk);
      #1;
      if (q !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] q mismatch: expected=%0h, actual=%0h", expected, q); end
      end
      if (so !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] so mismatch: expected=%0h, actual=%0h", expected, so); end
      end
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize signals
    din = {SIZE{1'b0}};
    si = {SIZE{1'b0}};
    se = 0;
    rst = 0;
    expected_q = {SIZE{1'b0}};
    
    // Apply reset
    apply_reset();
    
    // Scenario: scan_zero
    // Test capturing all zeros
    expected_q = {SIZE{1'b0}};
    check_scan_capture({SIZE{1'b0}}, expected_q);
    
    // Scenario: scan_nonzero
    // Test capturing all ones
    expected_q = {SIZE{1'b1}};
    check_scan_capture({SIZE{1'b1}}, expected_q);
    
    // Test capturing alternating pattern
    expected_q = 4'b1010;
    check_scan_capture(4'b1010, expected_q);
    
    // Scenario: scan_distinct_inputs
    // Test multiple distinct scan inputs
    expected_q = 4'b0001;
    check_scan_capture(4'b0001, expected_q);
    
    expected_q = 4'b0010;
    check_scan_capture(4'b0010, expected_q);
    
    expected_q = 4'b0100;
    check_scan_capture(4'b0100, expected_q);
    
    expected_q = 4'b1000;
    check_scan_capture(4'b1000, expected_q);
    
    expected_q = 4'b1110;
    check_scan_capture(4'b1110, expected_q);
    
    expected_q = 4'b1101;
    check_scan_capture(4'b1101, expected_q);
    
    expected_q = 4'b1011;
    check_scan_capture(4'b1011, expected_q);
    
    expected_q = 4'b0111;
    check_scan_capture(4'b0111, expected_q);
    
    // Test with random pattern
    expected_q = 4'b1100;
    check_scan_capture(4'b1100, expected_q);
    
    // Verify reset still works after scan operations
    apply_reset();
    
    // Final check: ensure scan still works after reset
    expected_q = 4'b0101;
    check_scan_capture(4'b0101, expected_q);
    
    $display("PASS: [REQ_SCAN_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Monitor for unexpected changes
  always @(posedge clk) begin
    if (rst === 1'b0 && se === 1'b1) begin
      // Expected behavior is checked in the task
    end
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
