`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;
  parameter SIZE = 4;
  
  logic [SIZE-1:0] din;
  logic clk;
  logic rst;
  logic [SIZE-1:0] q;
  logic se;
  logic [SIZE-1:0] si;
  logic [SIZE-1:0] so;
  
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
    begin
      // Give time for async reset to propagate
      #1;
      if (q !== '0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: q not reset to 0, got %0h", scenario, q); end
      end
      if (so !== '0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: so not reset to 0, got %0h", scenario, so); end
      end
    end
  endtask
  
  // Task to setup non-reset state
  task setup_non_reset_state();
    begin
      // Initialize inputs
      rst = 0;
      se = 0;
      din = 'hA;  // Non-zero data
      si = 'h5;  // Non-zero scan data
      @(negedge clk);
      #1;
      // Load data in normal mode
      @(posedge clk);
      #1;
      // Verify data loaded
      if (q !== 'hA) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: Failed to load data, q=%0h", q); end
      end
    end
  endtask
  
  // Test 1: Reset with clock low
  task test_reset_clock_low();
    begin
      $display("  Testing reset with clock low...");
      setup_non_reset_state();
      
      // Assert reset while clock is low
      @(negedge clk);
      rst = 1;
      check_reset("reset_clock_low");
      
      // Deassert reset
      rst = 0;
      @(negedge clk);
    end
  endtask
  
  // Test 2: Reset with clock high
  task test_reset_clock_high();
    begin
      $display("  Testing reset with clock high...");
      setup_non_reset_state();
      
      // Assert reset while clock is high
      @(posedge clk);
      #1;
      rst = 1;
      check_reset("reset_clock_high");
      
      // Deassert reset
      rst = 0;
      @(negedge clk);
    end
  endtask
  
  // Test 3: Reset in normal mode
  task test_reset_normal_mode();
    begin
      $display("  Testing reset in normal mode...");
      setup_non_reset_state();
      
      // Assert reset in normal mode (se=0)
      rst = 1;
      check_reset("reset_normal_mode");
      
      // Deassert reset
      rst = 0;
      @(negedge clk);
    end
  endtask
  
  // Test 4: Reset in scan mode
  task test_reset_scan_mode();
    begin
      $display("  Testing reset in scan mode...");
      setup_non_reset_state();
      
      // Switch to scan mode
      se = 1;
      @(negedge clk);
      #1;
      
      // Load scan data
      @(posedge clk);
      #1;
      if (q !== 'h5) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] scan setup: Failed to load scan data, q=%0h", q); end
      end
      
      // Assert reset in scan mode
      rst = 1;
      check_reset("reset_scan_mode");
      
      // Deassert reset
      rst = 0;
      se = 0;
      @(negedge clk);
    end
  endtask
  
  // Main test sequence
  initial begin
    $display("Starting REQ_ASYNC_RESET tests...");
    
    // Initialize all inputs
    rst = 0;
    se = 0;
    din = '0;
    si = '0;
    
    // Wait for initial reset to settle
    #10;
    
    // Run all test scenarios
    test_reset_clock_low();
    test_reset_clock_high();
    test_reset_normal_mode();
    test_reset_scan_mode();
    
    // All tests passed
    $display("PASS: [REQ_ASYNC_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Test timeout"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: q = %0h, expected = %0h", scenario, q, expected_q); end
        end
        if (so !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: so = %0h, expected = %0h", scenario, so, expected_q); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] hold_between_edges: q = %0h, expected = %0h", q, expected_q); end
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
  
  // Task to check scan capture
  task check_scan_capture(input [SIZE-1:0] scan_in, input string scenario);
    // Apply scan enable and scan input
    se = 1;
    si = scan_in;
    din = ~scan_in; // Different from scan input to verify selection
    @(negedge clk);
    @(posedge clk);
    #1; // Sample after clock edge
    
    // Check q captures si
    if (q !== scan_in) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: q = %0h, expected %0h (scan capture failed)", scenario, q, scan_in); end
    end
    
    // Check so follows q
    if (so !== q) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: so = %0h, expected %0h (so != q)", scenario, so, q); end
    end
    
    // Check so equals scan input
    if (so !== scan_in) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: so = %0h, expected %0h (so != si)", scenario, so, scan_in); end
    end
    
    // Disable scan mode
    se = 0;
    @(negedge clk);
  endtask
  
  // Main test sequence
  initial begin
    // Initialize signals
    din = '0;
    rst = 0;
    se = 0;
    si = '0;
    
    // Apply reset to initialize DUT
    apply_reset();
    
    // Verify reset state
    if (q !== '0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Reset failed: q = %0h, expected 0", q); end
    end
    
    // Scenario: scan_zero - capture all zeros
    check_scan_capture('0, "scan_zero");
    
    // Scenario: scan_nonzero - capture all ones
    check_scan_capture({SIZE{1'b1}}, "scan_nonzero");
    
    // Scenario: scan_distinct_inputs - capture various patterns
    check_scan_capture(4'b1010, "scan_distinct_inputs_1");
    check_scan_capture(4'b0101, "scan_distinct_inputs_2");
    check_scan_capture(4'b1100, "scan_distinct_inputs_3");
    check_scan_capture(4'b0011, "scan_distinct_inputs_4");
    
    // Additional edge case: capture after normal operation
    // First do normal capture
    se = 0;
    din = 4'b1111;
    @(negedge clk);
    @(posedge clk);
    #1;
    if (q !== 4'b1111) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Normal capture failed: q = %0h, expected 4'hF", q); end
    end
    
    // Then scan capture different value
    check_scan_capture(4'b0001, "scan_after_normal");
    
    // Verify normal operation still works after scan
    se = 0;
    din = 4'b1010;
    @(negedge clk);
    @(posedge clk);
    #1;
    if (q !== 4'b1010) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Normal operation after scan failed: q = %0h, expected 4'hA", q); end
    end
    
    // Verify so still follows q in normal mode
    if (so !== q) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] so != q in normal mode: so = %0h, q = %0h", so, q); end
    end
    
    $display("PASS: [REQ_SCAN_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Simulation timeout"); end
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
