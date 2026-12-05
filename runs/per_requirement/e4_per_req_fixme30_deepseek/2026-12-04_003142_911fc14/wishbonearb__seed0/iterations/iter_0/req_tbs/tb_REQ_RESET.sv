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
  
  // Task to apply reset
  task apply_reset();
    rst = 1;
    @(posedge clk);
    #1; // Sample after clock edge
  endtask
  
  // Task to check reset state
  task check_reset_state(input string scenario);
    // Check all grants deasserted
    if (gnt0 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt0 not deasserted during reset", scenario);
    if (gnt1 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt1 not deasserted during reset", scenario);
    if (gnt2 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt2 not deasserted during reset", scenario);
    
    // Check mux selector reset to master 0 (addr_o should reflect master 0 inputs)
    // Since we're in reset, outputs should be driven by master 0's inputs
    if (addr_o !== addr0_i) $fatal(1, "FAIL: [REQ_RESET] %s: addr_o not from master 0", scenario);
    if (data_o !== data0_i) $fatal(1, "FAIL: [REQ_RESET] %s: data_o not from master 0", scenario);
    if (stb_o !== stb0_i) $fatal(1, "FAIL: [REQ_RESET] %s: stb_o not from master 0", scenario);
    if (we_o !== we0_i) $fatal(1, "FAIL: [REQ_RESET] %s: we_o not from master 0", scenario);
  endtask
  
  // Task to check REQ_0 state after reset deassertion
  task check_req0_state(input string scenario);
    // After reset deassertion, arbiter should be in REQ_0 state
    // This means it should grant master 0 if req0 is asserted
    // For now, just check that no grants are active when no requests
    if (gnt0 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt0 asserted in REQ_0 without request", scenario);
    if (gnt1 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt1 asserted in REQ_0", scenario);
    if (gnt2 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt2 asserted in REQ_0", scenario);
  endtask
  
  // Test scenarios
  initial begin
    // Initialize all inputs
    addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 0; we0_i = 0; req0 = 0;
    addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 0; we2_i = 0; req2 = 0;
    rst = 0;
    
    // Wait for initial reset
    @(posedge clk);
    #1;
    
    // Test 1: reset_active - basic reset with no requests
    begin
      apply_reset();
      check_reset_state("reset_active");
      rst = 0;
      @(posedge clk);
      #1;
      check_req0_state("reset_active");
      $display("PASS: [REQ_RESET] reset_active");
    end
    
    // Test 2: reset_active_with_master0_request
    begin
      // Setup master 0 request
      req0 = 1;
      addr0_i = 8'h10; data0_i = 8'h20; stb0_i = 1; we0_i = 1;
      @(posedge clk);
      #1;
      
      // Apply reset while request is active
      apply_reset();
      check_reset_state("reset_active_with_master0_request");
      
      // Check that request doesn't get granted during reset
      if (gnt0 !== 0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt0 asserted during reset");
      
      // Deassert reset
      rst = 0;
      @(posedge clk);
      #1;
      
      // After reset, should be in REQ_0 and grant master 0 since req0 is still active
      if (gnt0 !== 1) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt0 not asserted after reset");
      if (gnt1 !== 0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt1 asserted");
      if (gnt2 !== 0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt2 asserted");
      
      // Check mux selects master 0
      if (addr_o !== addr0_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: addr_o not from master 0");
      if (data_o !== data0_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: data_o not from master 0");
      if (stb_o !== stb0_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: stb_o not from master 0");
      if (we_o !== we0_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: we_o not from master 0");
      
      // Clear request
      req0 = 0;
      @(posedge clk);
      #1;
      $display("PASS: [REQ_RESET] reset_active_with_master0_request");
    end
    
    // Test 3: reset_active_with_master1_request
    begin
      // Setup master 1 request
      req1 = 1;
      addr1_i = 8'h30; data1_i = 8'h40; stb1_i = 1; we1_i = 1;
      @(posedge clk);
      #1;
      
      // Apply reset while request is active
      apply_reset();
      check_reset_state("reset_active_with_master1_request");
      
      // Check that request doesn't get granted during reset
      if (gnt1 !== 0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt1 asserted during reset");
      
      // Deassert reset
      rst = 0;
      @(posedge clk);
      #1;
      
      // After reset, should be in REQ_0, so master 1 should NOT be granted yet
      if (gnt0 !== 0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt0 asserted");
      if (gnt1 !== 0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt1 asserted in REQ_0");
      if (gnt2 !== 0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt2 asserted");
      
      // Check mux still selects master 0 (default)
      if (addr_o !== addr0_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: addr_o not from master 0");
      if (data_o !== data0_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: data_o not from master 0");
      if (stb_o !== stb0_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: stb_o not from master 0");
      if (we_o !== we0_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: we_o not from master 0");
      
      // Clear request
      req1 = 0;
      @(posedge clk);
      #1;
      $display("PASS: [REQ_RESET] reset_active_with_master1_request");
    end
    
    // Test 4: reset_active_with_master2_request
    begin
      // Setup master 2 request
      req2 = 1;
      addr2_i = 8'h50; data2_i = 8'h60; stb2_i = 1; we2_i = 1;
      @(posedge clk);
      #1;
      
      // Apply reset while request is active
      apply_reset();
      check_reset_state("reset_active_with_master2_request");
      
      // Check that request doesn't get granted during reset
      if (gnt2 !== 0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt2 asserted during reset");
      
      // Deassert reset
      rst = 0;
      @(posedge clk);
      #1;
      
      // After reset, should be in REQ_0, so master 2 should NOT be granted yet
      if (gnt0 !== 0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt0 asserted");
      if (gnt1 !== 0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt1 asserted");
      if (gnt2 !== 0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt2 asserted in REQ_0");
      
      // Check mux still selects master 0 (default)
      if (addr_o !== addr0_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: addr_o not from master 0");
      if (data_o !== data0_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: data_o not from master 0");
      if (stb_o !== stb0_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: stb_o not from master 0");
      if (we_o !== we0_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: we_o not from master 0");
      
      // Clear request
      req2 = 0;
      @(posedge clk);
      #1;
      $display("PASS: [REQ_RESET] reset_active_with_master2_request");
    end
    
    // All tests passed
    $display("PASS: [REQ_RESET]");
    $finish;
  end
  
endmodule
