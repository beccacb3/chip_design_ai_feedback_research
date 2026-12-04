`timescale 1ns/1ps

module tb_REQ_RESET;
  // DUT signals
  logic clk;
  logic rst;
  logic [7:0] addr0_i, addr1_i, addr2_i;
  logic [7:0] data0_i, data1_i, data2_i;
  logic stb0_i, stb1_i, stb2_i;
  logic we0_i, we1_i, we2_i;
  logic req0, req1, req2;
  logic gnt0, gnt1, gnt2;
  logic [7:0] addr_o, data_o;
  logic stb_o, we_o;
  
  // DUT instantiation
  wishboneArb dut (
    .clk(clk),
    .rst(rst),
    .addr0_i(addr0_i),
    .data0_i(data0_i),
    .stb0_i(stb0_i),
    .we0_i(we0_i),
    .req0(req0),
    .gnt0(gnt0),
    .addr1_i(addr1_i),
    .data1_i(data1_i),
    .stb1_i(stb1_i),
    .we1_i(we1_i),
    .req1(req1),
    .gnt1(gnt1),
    .addr2_i(addr2_i),
    .data2_i(data2_i),
    .stb2_i(stb2_i),
    .we2_i(we2_i),
    .req2(req2),
    .gnt2(gnt2),
    .addr_o(addr_o),
    .data_o(data_o),
    .stb_o(stb_o),
    .we_o(we_o)
  );
  
  // Clock generation
  initial clk = 0;
  always #5 clk = ~clk;
  
  // Task to apply reset (assert before clock edge)
  task apply_reset();
    rst = 1;
    @(negedge clk);
    #1;
  endtask
  
  // Task to deassert reset
  task release_reset();
    rst = 0;
    @(negedge clk);
    #1;
  endtask
  
  // Task to check reset state
  task check_reset_state(input string scenario);
    // Check all grants deasserted
    if (gnt0 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt0 not deasserted during reset", scenario);
    if (gnt1 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt1 not deasserted during reset", scenario);
    if (gnt2 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt2 not deasserted during reset", scenario);
    
    // Check mux selector reset to master 0 (outputs should reflect master 0 inputs)
    if (addr_o !== addr0_i) $fatal(1, "FAIL: [REQ_RESET] %s: addr_o not from master 0", scenario);
    if (data_o !== data0_i) $fatal(1, "FAIL: [REQ_RESET] %s: data_o not from master 0", scenario);
    if (stb_o !== stb0_i) $fatal(1, "FAIL: [REQ_RESET] %s: stb_o not from master 0", scenario);
    if (we_o !== we0_i) $fatal(1, "FAIL: [REQ_RESET] %s: we_o not from master 0", scenario);
  endtask
  
  // Task to check no grants asserted (REQ_0 state with no active request)
  task check_no_grants(input string scenario);
    if (gnt0 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt0 asserted", scenario);
    if (gnt1 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt1 asserted", scenario);
    if (gnt2 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt2 asserted", scenario);
  endtask
  
  // Task to check master 0 granted
  task check_master0_granted(input string scenario);
    if (gnt0 !== 1) $fatal(1, "FAIL: [REQ_RESET] %s: gnt0 not asserted", scenario);
    if (gnt1 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt1 asserted", scenario);
    if (gnt2 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt2 asserted", scenario);
    
    // Check mux selects master 0
    if (addr_o !== addr0_i) $fatal(1, "FAIL: [REQ_RESET] %s: addr_o not from master 0", scenario);
    if (data_o !== data0_i) $fatal(1, "FAIL: [REQ_RESET] %s: data_o not from master 0", scenario);
    if (stb_o !== stb0_i) $fatal(1, "FAIL: [REQ_RESET] %s: stb_o not from master 0", scenario);
    if (we_o !== we0_i) $fatal(1, "FAIL: [REQ_RESET] %s: we_o not from master 0", scenario);
  endtask
  
  // Task to check master 0 selected but not granted (REQ_0 state)
  task check_master0_selected(input string scenario);
    check_no_grants(scenario);
    
    // Check mux still selects master 0 (default)
    if (addr_o !== addr0_i) $fatal(1, "FAIL: [REQ_RESET] %s: addr_o not from master 0", scenario);
    if (data_o !== data0_i) $fatal(1, "FAIL: [REQ_RESET] %s: data_o not from master 0", scenario);
    if (stb_o !== stb0_i) $fatal(1, "FAIL: [REQ_RESET] %s: stb_o not from master 0", scenario);
    if (we_o !== we0_i) $fatal(1, "FAIL: [REQ_RESET] %s: we_o not from master 0", scenario);
  endtask
  
  // Test scenarios
  initial begin
    // Initialize all inputs
    addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 0; we0_i = 0; req0 = 0;
    addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 0; we2_i = 0; req2 = 0;
    rst = 0;
    
    // Wait for initial clock edge
    @(posedge clk);
    #1;
    
    // Test 1: reset_active - basic reset with no requests
    begin
      apply_reset();
      @(posedge clk);
      #1;
      check_reset_state("reset_active");
      release_reset();
      @(posedge clk);
      #1;
      check_no_grants("reset_active");
      $display("PASS: [REQ_RESET] reset_active");
    end
    
    // Test 2: reset_active_with_master0_request
    begin
      // Setup master 0 request
      req0 = 1;
      addr0_i = 8'h10; data0_i = 8'h20; stb0_i = 1; we0_i = 1;
      @(negedge clk);
      #1;
      
      // Apply reset while request is active
      apply_reset();
      @(posedge clk);
      #1;
      check_reset_state("reset_active_with_master0_request");
      
      // Check that request doesn't get granted during reset
      if (gnt0 !== 0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt0 asserted during reset");
      
      // Deassert reset
      release_reset();
      
      // Wait for state machine to transition: REQ_0 -> GNT_0
      @(posedge clk);
      #1;
      @(posedge clk);
      #1;
      
      // After reset, should be in REQ_0 and grant master 0 since req0 is still active
      check_master0_granted("reset_active_with_master0_request");
      
      // Clear request
      req0 = 0;
      @(negedge clk);
      #1;
      $display("PASS: [REQ_RESET] reset_active_with_master0_request");
    end
    
    // Test 3: reset_active_with_master1_request
    begin
      // Setup master 1 request
      req1 = 1;
      addr1_i = 8'h30; data1_i = 8'h40; stb1_i = 1; we1_i = 1;
      @(negedge clk);
      #1;
      
      // Apply reset while request is active
      apply_reset();
      @(posedge clk);
      #1;
      check_reset_state("reset_active_with_master1_request");
      
      // Check that request doesn't get granted during reset
      if (gnt1 !== 0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt1 asserted during reset");
      
      // Deassert reset
      release_reset();
      
      // Wait for state machine to settle in REQ_0
      @(posedge clk);
      #1;
      @(posedge clk);
      #1;
      
      // After reset, should be in REQ_0, so master 1 should NOT be granted yet
      check_master0_selected("reset_active_with_master1_request");
      
      // Clear request
      req1 = 0;
      @(negedge clk);
      #1;
      $display("PASS: [REQ_RESET] reset_active_with_master1_request");
    end
    
    // Test 4: reset_active_with_master2_request
    begin
      // Setup master 2 request
      req2 = 1;
      addr2_i = 8'h50; data2_i = 8'h60; stb2_i = 1; we2_i = 1;
      @(negedge clk);
      #1;
      
      // Apply reset while request is active
      apply_reset();
      @(posedge clk);
      #1;
      check_reset_state("reset_active_with_master2_request");
      
      // Check that request doesn't get granted during reset
      if (gnt2 !== 0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt2 asserted during reset");
      
      // Deassert reset
      release_reset();
      
      // Wait for state machine to settle in REQ_0
      @(posedge clk);
      #1;
      @(posedge clk);
      #1;
      
      // After reset, should be in REQ_0, so master 2 should NOT be granted yet
      check_master0_selected("reset_active_with_master2_request");
      
      // Clear request
      req2 = 0;
      @(negedge clk);
      #1;
      $display("PASS: [REQ_RESET] reset_active_with_master2_request");
    end
    
    // All tests passed
    $display("PASS: [REQ_RESET]");
    $finish;
  end
  
endmodule
