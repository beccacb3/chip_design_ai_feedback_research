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
            #1; // Small delay for outputs to settle
            if (q !== '0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: q not reset to 0, got %0h", scenario, q); end
            if (so !== '0) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: so not reset to 0, got %0h", scenario, so); end
        end
    endtask
    
    // Task to setup non-reset state
    task setup_non_reset_state();
        begin
            // Initialize with known values
            rst = 0;
            se = 0;
            din = 'hA;
            si = 'h5;
            @(posedge clk);
            #1;
            // Verify data loaded
            if (q !== 'hA || so !== 'hA)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: Failed to load initial data"); end
        end
    endtask
    
    // Task to assert reset and verify
    task do_reset_check(input string scenario);
        begin
            rst = 1;
            check_reset(scenario);
            rst = 0;
            @(posedge clk);
            #1;
        end
    endtask
    
    initial begin
        // Initialize signals
        rst = 0;
        se = 0;
        din = '0;
        si = '0;
        
        // Test 1: reset_clock_low - Reset while clock is low
        $display("Testing reset_clock_low scenario");
        setup_non_reset_state();
        // Explicitly wait for clock to be low
        wait(clk == 0);
        #1; // Ensure clock is stable low
        if (clk !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_clock_low: clock not low before reset"); end
        do_reset_check("reset_clock_low");
        
        // Test 2: reset_clock_high - Reset while clock is high
        $display("Testing reset_clock_high scenario");
        setup_non_reset_state();
        // Explicitly wait for clock to be high
        wait(clk == 1);
        #1; // Ensure clock is stable high
        if (clk !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_clock_high: clock not high before reset"); end
        do_reset_check("reset_clock_high");
        
        // Test 3: reset_normal_mode - Reset in normal mode (se=0)
        $display("Testing reset_normal_mode scenario");
        setup_non_reset_state();
        se = 0;
        #1;
        do_reset_check("reset_normal_mode");
        
        // Test 4: reset_scan_mode - Reset in scan mode (se=1)
        $display("Testing reset_scan_mode scenario");
        setup_non_reset_state();
        se = 1;
        #1;
        do_reset_check("reset_scan_mode");
        se = 0;
        
        // Additional edge case: Reset during clock edge
        $display("Testing reset during clock edge");
        setup_non_reset_state();
        // Align reset with clock edge
        @(posedge clk);
        rst = 1;
        #1;
        check_reset("reset_at_clock_edge");
        rst = 0;
        @(posedge clk);
        #1;
        
        // Additional edge case: Multiple resets
        $display("Testing multiple resets");
        setup_non_reset_state();
        rst = 1;
        #1;
        rst = 0;
        #1;
        rst = 1;
        check_reset("multiple_resets");
        rst = 0;
        @(posedge clk);
        #1;
        
        // Verify normal operation still works after reset
        $display("Verifying normal operation after reset");
        rst = 0;
        se = 0;
        din = 'hF;
        @(posedge clk);
        #1;
        if (q !== 'hF || so !== 'hF)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Normal operation after reset failed"); end
        
        // Verify scan operation still works after reset
        $display("Verifying scan operation after reset");
        se = 1;
        si = 'h3;
        @(posedge clk);
        #1;
        if (q !== 'h3 || so !== 'h3)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Scan operation after reset failed"); end
        se = 0;
        
        $display("PASS: [REQ_ASYNC_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected reset behavior
    always @(rst) begin
        if (rst === 1) begin
            #1;
            if (q !== '0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Async reset monitor: q not cleared"); end
            if (so !== '0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Async reset monitor: so not cleared"); end
        end
    end
    
endmodule

// ===== Requirement Group: REQ_NORMAL_CAPTURE =====
module tb_REQ_NORMAL_CAPTURE;
    reg __req_done = 1'b0;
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: q mismatch. Expected %0h, got %0h", scenario, expected_q, q); end
        end
        if (so !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: so mismatch. Expected %0h, got %0h", scenario, expected_q, so); end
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
  initial clk = 0;
  always #5 clk = ~clk;
  
  // Task to apply stimulus and check
  task automatic check_scan_capture(input [SIZE-1:0] scan_in, input string scenario);
    // Apply scan inputs
    se = 1;
    si = scan_in;
    din = ~scan_in; // Different from scan input to verify selection
    rst = 0;
    
    // Wait for posedge clk
    @(posedge clk);
    #1; // Small delay to avoid race
    
    // Check q and so
    if (q !== scan_in) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: q = %0h, expected %0h", scenario, q, scan_in); end
    end
    if (so !== scan_in) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: so = %0h, expected %0h", scenario, so, scan_in); end
    end
    
    $display("INFO: [REQ_SCAN_CAPTURE] %s passed: q=%0h, so=%0h", scenario, q, so);
  endtask
  
  // Test sequence
  initial begin
    // Initialize inputs
    din = 0;
    rst = 1;
    se = 0;
    si = 0;
    
    // Apply reset
    #10;
    rst = 0;
    #10;
    
    // Scenario: scan_zero
    check_scan_capture(4'h0, "scan_zero");
    
    // Scenario: scan_nonzero
    check_scan_capture(4'hA, "scan_nonzero");
    
    // Scenario: scan_distinct_inputs
    // Test multiple distinct values
    check_scan_capture(4'h5, "scan_distinct_inputs_1");
    check_scan_capture(4'hF, "scan_distinct_inputs_2");
    check_scan_capture(4'h3, "scan_distinct_inputs_3");
    check_scan_capture(4'hC, "scan_distinct_inputs_4");
    
    // Additional check: verify normal operation still works after scan
    se = 0;
    din = 4'h7;
    @(posedge clk);
    #1;
    if (q !== 4'h7) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] normal operation after scan: q = %0h, expected 7", q); end
    end
    
    $display("PASS: [REQ_SCAN_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Test timeout"); end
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
