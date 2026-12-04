`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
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
    if (gnt0 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: gnt0 not deasserted during reset", scenario); end
    if (gnt1 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: gnt1 not deasserted during reset", scenario); end
    if (gnt2 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: gnt2 not deasserted during reset", scenario); end
    
    // Check mux selector reset to master 0 (addr_o should reflect master 0 inputs)
    // Since we're in reset, outputs should be driven by master 0's inputs
    if (addr_o !== addr0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: addr_o not from master 0", scenario); end
    if (data_o !== data0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: data_o not from master 0", scenario); end
    if (stb_o !== stb0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: stb_o not from master 0", scenario); end
    if (we_o !== we0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: we_o not from master 0", scenario); end
  endtask
  
  // Task to check REQ_0 state after reset deassertion
  task check_req0_state(input string scenario);
    // After reset deassertion, arbiter should be in REQ_0 state
    // This means it should grant master 0 if req0 is asserted
    // For now, just check that no grants are active when no requests
    if (gnt0 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: gnt0 asserted in REQ_0 without request", scenario); end
    if (gnt1 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: gnt1 asserted in REQ_0", scenario); end
    if (gnt2 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: gnt2 asserted in REQ_0", scenario); end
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
      if (gnt0 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt0 asserted during reset"); end
      
      // Deassert reset
      rst = 0;
      @(posedge clk);
      #1;
      
      // After reset, should be in REQ_0 and grant master 0 since req0 is still active
      if (gnt0 !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt0 not asserted after reset"); end
      if (gnt1 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt1 asserted"); end
      if (gnt2 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt2 asserted"); end
      
      // Check mux selects master 0
      if (addr_o !== addr0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: addr_o not from master 0"); end
      if (data_o !== data0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: data_o not from master 0"); end
      if (stb_o !== stb0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: stb_o not from master 0"); end
      if (we_o !== we0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: we_o not from master 0"); end
      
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
      if (gnt1 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt1 asserted during reset"); end
      
      // Deassert reset
      rst = 0;
      @(posedge clk);
      #1;
      
      // After reset, should be in REQ_0, so master 1 should NOT be granted yet
      if (gnt0 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt0 asserted"); end
      if (gnt1 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt1 asserted in REQ_0"); end
      if (gnt2 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt2 asserted"); end
      
      // Check mux still selects master 0 (default)
      if (addr_o !== addr0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: addr_o not from master 0"); end
      if (data_o !== data0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: data_o not from master 0"); end
      if (stb_o !== stb0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: stb_o not from master 0"); end
      if (we_o !== we0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: we_o not from master 0"); end
      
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
      if (gnt2 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt2 asserted during reset"); end
      
      // Deassert reset
      rst = 0;
      @(posedge clk);
      #1;
      
      // After reset, should be in REQ_0, so master 2 should NOT be granted yet
      if (gnt0 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt0 asserted"); end
      if (gnt1 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt1 asserted"); end
      if (gnt2 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt2 asserted in REQ_0"); end
      
      // Check mux still selects master 0 (default)
      if (addr_o !== addr0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: addr_o not from master 0"); end
      if (data_o !== data0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: data_o not from master 0"); end
      if (stb_o !== stb0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: stb_o not from master 0"); end
      if (we_o !== we0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: we_o not from master 0"); end
      
      // Clear request
      req2 = 0;
      @(posedge clk);
      #1;
      $display("PASS: [REQ_RESET] reset_active_with_master2_request");
    end
    
    // All tests passed
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Requirement Group: REQ_REQUEST_STATE_TRANSITIONS =====
module tb_REQ_REQUEST_STATE_TRANSITIONS;
    reg __req_done = 1'b0;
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
  
  // Test control
  initial begin
    // Initialize inputs
    rst = 1;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0; req0 = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0; req2 = 0;
    
    // Reset
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
    
    // Test 1: req0_active_in_req0
    $display("Test: req0_active_in_req0");
    req0 = 1;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req0 active in REQ_0 should grant master 0"); end
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Only master 0 should be granted"); end
    // Release request
    req0 = 0;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Grant should deassert after request deassertion"); end
    
    // Test 2: req0_inactive_in_req0
    $display("Test: req0_inactive_in_req0");
    // Should move to REQ_1
    req1 = 1;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req0 inactive in REQ_0 should move to REQ_1 and grant master 1"); end
    req1 = 0;
    @(posedge clk);
    #1;
    
    // Test 3: req1_active_in_req1
    $display("Test: req1_active_in_req1");
    // Need to get to REQ_1 state first
    // From REQ_0 with no requests, should go to REQ_1
    @(posedge clk);
    #1;
    req1 = 1;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req1 active in REQ_1 should grant master 1"); end
    req1 = 0;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Grant should deassert after req1 deassertion"); end
    
    // Test 4: req1_inactive_in_req1
    $display("Test: req1_inactive_in_req1");
    // Should move to REQ_2
    req2 = 1;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req1 inactive in REQ_1 should move to REQ_2 and grant master 2"); end
    req2 = 0;
    @(posedge clk);
    #1;
    
    // Test 5: req2_active_in_req2
    $display("Test: req2_active_in_req2");
    // Need to get to REQ_2 state
    // From REQ_0 with no requests, should go to REQ_1, then REQ_2
    @(posedge clk);
    #1;
    @(posedge clk);
    #1;
    req2 = 1;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req2 active in REQ_2 should grant master 2"); end
    req2 = 0;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Grant should deassert after req2 deassertion"); end
    
    // Test 6: req2_inactive_in_req2
    $display("Test: req2_inactive_in_req2");
    // Should move to REQ_0
    req0 = 1;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req2 inactive in REQ_2 should move to REQ_0 and grant master 0"); end
    req0 = 0;
    @(posedge clk);
    #1;
    
    // Test 7: all_masters_requesting
    $display("Test: all_masters_requesting");
    // Reset to known state
    rst = 1;
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
    
    // All masters request simultaneously
    req0 = 1; req1 = 1; req2 = 1;
    @(posedge clk);
    #1;
    // Master 0 has highest priority
    if (gnt0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Master 0 should get priority when all request"); end
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Only master 0 should be granted"); end
    
    // Release master 0, master 1 should get grant
    req0 = 0;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Master 1 should get grant after master 0 releases"); end
    
    // Release master 1, master 2 should get grant
    req1 = 0;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Master 2 should get grant after master 1 releases"); end
    
    // Release all
    req2 = 0;
    @(posedge clk);
    #1;
    
    // Test 8: no_master_requesting
    $display("Test: no_master_requesting");
    // Reset to known state
    rst = 1;
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
    
    // No requests
    req0 = 0; req1 = 0; req2 = 0;
    // Cycle through all request states
    repeat(3) begin
      @(posedge clk);
      #1;
      if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] No grants should be asserted when no requests"); end
    end
    
    // Verify round-robin continues
    // After cycling through REQ_0, REQ_1, REQ_2, should be back to REQ_0
    req0 = 1;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Should return to REQ_0 after cycling through all states"); end
    
    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Requirement Group: REQ_GRANT_MASTER0 =====
module tb_REQ_GRANT_MASTER0;
    reg __req_done = 1'b0;
    // DUT interface signals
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
    
    // Test control
    initial begin
        // Initialize all inputs
        rst = 1;
        addr0_i = 8'h00;
        data0_i = 8'h00;
        stb0_i = 0;
        we0_i = 0;
        req0 = 0;
        addr1_i = 8'h00;
        data1_i = 8'h00;
        stb1_i = 0;
        we1_i = 0;
        req1 = 0;
        addr2_i = 8'h00;
        data2_i = 8'h00;
        stb2_i = 0;
        we2_i = 0;
        req2 = 0;
        
        // Reset the DUT
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
        
        // Verify reset state
        check_reset_state();
        
        // Test 1: grant_acquisition - Master 0 requests and gets grant
        test_grant_acquisition();
        
        // Test 2: master0_granted_with_request - Verify outputs while granted
        test_granted_with_request();
        
        // Test 3: grant_retention_under_contention - Master 0 holds grant despite others
        test_grant_retention_under_contention();
        
        // Test 4: master0_granted_request_released - Master 0 releases grant
        test_granted_request_released();
        
        // Test 5: grant_release - Verify transition to REQ_1 after release
        test_grant_release();
        
        $display("PASS: [REQ_GRANT_MASTER0]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Task: Check reset state
    task check_reset_state();
        if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Reset state - grants not deasserted"); end
        end
        if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 0 || we_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Reset state - outputs not zero"); end
        end
    endtask
    
    // Task: Test grant acquisition
    task test_grant_acquisition();
        // Set master 0 request with data
        addr0_i = 8'hA5;
        data0_i = 8'h5A;
        stb0_i = 1;
        we0_i = 1;
        req0 = 1;
        
        // Wait for grant
        @(posedge clk);
        #1;
        
        if (gnt0 !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant acquisition - gnt0 not asserted"); end
        end
        if (gnt1 !== 0 || gnt2 !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant acquisition - other grants asserted"); end
        end
    endtask
    
    // Task: Test granted with request
    task test_granted_with_request();
        // Verify outputs match master 0
        if (addr_o !== 8'hA5) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Granted with request - addr_o mismatch"); end
        end
        if (data_o !== 8'h5A) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Granted with request - data_o mismatch"); end
        end
        if (stb_o !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Granted with request - stb_o mismatch"); end
        end
        if (we_o !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Granted with request - we_o mismatch"); end
        end
    endtask
    
    // Task: Test grant retention under contention
    task test_grant_retention_under_contention();
        // Assert requests from other masters
        req1 = 1;
        req2 = 1;
        addr1_i = 8'h11;
        data1_i = 8'h22;
        stb1_i = 1;
        we1_i = 0;
        addr2_i = 8'h33;
        data2_i = 8'h44;
        stb2_i = 1;
        we2_i = 0;
        
        // Wait a few cycles
        repeat (3) @(posedge clk);
        #1;
        
        // Master 0 should still hold grant
        if (gnt0 !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant retention - gnt0 lost under contention"); end
        end
        if (gnt1 !== 0 || gnt2 !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant retention - other grants asserted"); end
        end
        
        // Outputs should still reflect master 0
        if (addr_o !== 8'hA5 || data_o !== 8'h5A || stb_o !== 1 || we_o !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant retention - outputs changed"); end
        end
    endtask
    
    // Task: Test grant release
    task test_granted_request_released();
        // Deassert master 0 request
        req0 = 0;
        
        // Wait for grant deassertion
        @(posedge clk);
        #1;
        
        if (gnt0 !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant release - gnt0 not deasserted"); end
        end
    endtask
    
    // Task: Test transition to REQ_1
    task test_grant_release();
        // After master 0 releases, arbiter should check master 1
        // Since req1 is still asserted, master 1 should get grant
        @(posedge clk);
        #1;
        
        if (gnt1 !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant release - did not transition to REQ_1/GNT_1"); end
        end
        if (gnt0 !== 0 || gnt2 !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant release - incorrect grant state"); end
        end
        
        // Verify master 1 outputs are now selected
        if (addr_o !== 8'h11 || data_o !== 8'h22 || stb_o !== 1 || we_o !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant release - outputs not switched to master 1"); end
        end
    endtask
    
endmodule

// ===== Requirement Group: REQ_GRANT_MASTER1 =====
module tb_REQ_GRANT_MASTER1;
    reg __req_done = 1'b0;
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
  
  // Test stimulus
  initial begin
    // Initialize all inputs
    rst = 1;
    addr0_i = 8'h00;
    data0_i = 8'h00;
    stb0_i = 0;
    we0_i = 0;
    req0 = 0;
    addr1_i = 8'h00;
    data1_i = 8'h00;
    stb1_i = 0;
    we1_i = 0;
    req1 = 0;
    addr2_i = 8'h00;
    data2_i = 8'h00;
    stb2_i = 0;
    we2_i = 0;
    req2 = 0;
    
    // Reset
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
    
    // Test 1: grant_acquisition - Master 1 requests and gets grant
    // Set master 1 inputs
    addr1_i = 8'hA5;
    data1_i = 8'h5A;
    stb1_i = 1;
    we1_i = 1;
    req1 = 1;
    
    // Wait for grant
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 not granted when requested"); end
    if (gnt0 !== 1'b0 || gnt2 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Other masters granted simultaneously"); end
    
    // Check mux selection
    if (addr_o !== 8'hA5)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address not selected from master 1"); end
    if (data_o !== 8'h5A)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Data not selected from master 1"); end
    if (stb_o !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Strobe not selected from master 1"); end
    if (we_o !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Write enable not selected from master 1"); end
    
    // Test 2: grant_retention_under_contention - Master 1 holds grant while req1 asserted
    // Even with higher priority master 0 requesting
    req0 = 1;
    addr0_i = 8'h11;
    data0_i = 8'h22;
    stb0_i = 1;
    we0_i = 0;
    
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 lost grant while req1 still asserted"); end
    if (gnt0 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 0 granted while master 1 holds bus"); end
    if (addr_o !== 8'hA5)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address changed while master 1 holds grant"); end
    
    // Test 3: master1_granted_with_request - Verify grant held for multiple cycles
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 grant not held"); end
    
    // Test 4: master1_granted_request_released - Master 1 releases request
    req1 = 0;
    req0 = 0;
    
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 grant not deasserted after request release"); end
    
    // Test 5: grant_release - Verify transition to REQ_2 state
    // After master 1 releases, arbiter should check master 2
    // Set master 2 request
    req2 = 1;
    addr2_i = 8'h33;
    data2_i = 8'h44;
    stb2_i = 1;
    we2_i = 0;
    
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Arbiter did not transition to master 2 after master 1 release"); end
    if (gnt1 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 still granted after transition"); end
    if (addr_o !== 8'h33)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address not switched to master 2"); end
    
    // Test 6: Verify master 1 can re-acquire after master 2 releases
    req2 = 0;
    @(posedge clk);
    #1;
    
    // Now master 1 requests again
    req1 = 1;
    addr1_i = 8'h77;
    data1_i = 8'h88;
    stb1_i = 1;
    we1_i = 1;
    
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 could not re-acquire grant"); end
    if (addr_o !== 8'h77)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address not updated for re-acquired grant"); end
    
    // Test 7: Verify master 1 grant with no other requests
    req1 = 0;
    @(posedge clk);
    #1;
    
    // Test 8: Verify master 1 gets grant when only master 1 requests
    req1 = 1;
    addr1_i = 8'h99;
    data1_i = 8'hAA;
    stb1_i = 0;
    we1_i = 0;
    
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 not granted when only requester"); end
    if (stb_o !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Strobe not passed through correctly"); end
    if (we_o !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Write enable not passed through correctly"); end
    
    // Clean up
    req1 = 0;
    @(posedge clk);
    #1;
    
    $display("PASS: [REQ_GRANT_MASTER1]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Monitor for unexpected grant assertions
  always @(posedge clk) begin
    #1;
    if (gnt0 && gnt1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Multiple grants asserted"); end
    if (gnt0 && gnt2)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Multiple grants asserted"); end
    if (gnt1 && gnt2)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Multiple grants asserted"); end
  end
  
endmodule

// ===== Requirement Group: REQ_GRANT_MASTER2 =====
module tb_REQ_GRANT_MASTER2;
    reg __req_done = 1'b0;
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
  
  // Test control
  int error_count = 0;
  
  // Task to apply reset
  task apply_reset();
    rst = 1;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 0; addr1_i = 0; addr2_i = 0;
    data0_i = 0; data1_i = 0; data2_i = 0;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
  endtask
  
  // Task to check grant state
  task check_gnt2_state(input logic [7:0] exp_addr, input logic [7:0] exp_data,
                        input logic exp_stb, input logic exp_we);
    #1;
    if (gnt2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 not asserted in GNT_2 state"); end
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] other grants asserted in GNT_2 state"); end
    if (addr_o !== exp_addr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] addr_o mismatch: expected %0h, got %0h", exp_addr, addr_o); end
    if (data_o !== exp_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] data_o mismatch: expected %0h, got %0h", exp_data, data_o); end
    if (stb_o !== exp_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] stb_o mismatch: expected %0b, got %0b", exp_stb, stb_o); end
    if (we_o !== exp_we) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] we_o mismatch: expected %0b, got %0b", exp_we, we_o); end
  endtask
  
  // Task to check no grant state
  task check_no_grant();
    #1;
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] unexpected grant asserted"); end
  endtask
  
  // Test 1: master2_granted_with_request
  task test_master2_granted_with_request();
    $display("  Running master2_granted_with_request");
    apply_reset();
    
    // Set master 2 request with data
    req2 = 1;
    addr2_i = 8'hA5;
    data2_i = 8'h5A;
    stb2_i = 1;
    we2_i = 1;
    
    // Wait for grant
    @(posedge clk);
    #1;
    
    // Check grant state
    check_gnt2_state(8'hA5, 8'h5A, 1'b1, 1'b1);
    
    // Hold for multiple cycles
    repeat(3) begin
      @(posedge clk);
      check_gnt2_state(8'hA5, 8'h5A, 1'b1, 1'b1);
    end
    
    // Cleanup
    req2 = 0;
    @(posedge clk);
    #1;
  endtask
  
  // Test 2: master2_granted_request_released
  task test_master2_granted_request_released();
    $display("  Running master2_granted_request_released");
    apply_reset();
    
    // Set master 2 request
    req2 = 1;
    addr2_i = 8'h3C;
    data2_i = 8'hC3;
    stb2_i = 0;
    we2_i = 0;
    
    // Wait for grant
    @(posedge clk);
    #1;
    check_gnt2_state(8'h3C, 8'hC3, 1'b0, 1'b0);
    
    // Release request
    req2 = 0;
    @(posedge clk);
    #1;
    
    // Check grant deasserted
    check_no_grant();
    
    // Check transition to REQ_0 by checking master 0 can get grant
    req0 = 1;
    addr0_i = 8'h11;
    data0_i = 8'h22;
    stb0_i = 1;
    we0_i = 1;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] did not transition to REQ_0 after grant release"); end
    if (gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 still asserted after release"); end
    
    // Cleanup
    req0 = 0;
    @(posedge clk);
    #1;
  endtask
  
  // Test 3: grant_acquisition
  task test_grant_acquisition();
    $display("  Running grant_acquisition");
    apply_reset();
    
    // All masters request simultaneously
    req0 = 1; req1 = 1; req2 = 1;
    addr0_i = 8'h01; data0_i = 8'h10;
    addr1_i = 8'h02; data1_i = 8'h20;
    addr2_i = 8'h03; data2_i = 8'h30;
    stb0_i = 1; stb1_i = 1; stb2_i = 1;
    we0_i = 1; we1_i = 1; we2_i = 1;
    
    // Master 0 should get grant first (highest priority)
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] master 0 did not get grant first"); end
    
    // Release master 0, master 1 should get grant
    req0 = 0;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] master 1 did not get grant after master 0 release"); end
    
    // Release master 1, master 2 should get grant
    req1 = 0;
    @(posedge clk);
    #1;
    check_gnt2_state(8'h03, 8'h30, 1'b1, 1'b1);
    
    // Cleanup
    req2 = 0;
    @(posedge clk);
    #1;
  endtask
  
  // Test 4: grant_retention_under_contention
  task test_grant_retention_under_contention();
    $display("  Running grant_retention_under_contention");
    apply_reset();
    
    // Get master 2 granted
    req2 = 1;
    addr2_i = 8'hDE;
    data2_i = 8'hED;
    stb2_i = 1;
    we2_i = 1;
    
    @(posedge clk);
    #1;
    check_gnt2_state(8'hDE, 8'hED, 1'b1, 1'b1);
    
    // Assert higher priority requests while master 2 holds grant
    req0 = 1; req1 = 1;
    addr0_i = 8'hAA; data0_i = 8'hBB;
    addr1_i = 8'hCC; data1_i = 8'hDD;
    stb0_i = 1; stb1_i = 1;
    we0_i = 1; we1_i = 1;
    
    // Master 2 should retain grant
    repeat(3) begin
      @(posedge clk);
      check_gnt2_state(8'hDE, 8'hED, 1'b1, 1'b1);
    end
    
    // Release master 2, then master 0 should get grant
    req2 = 0;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] master 0 did not get grant after master 2 release"); end
    if (gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 still asserted after release"); end
    
    // Cleanup
    req0 = 0; req1 = 0;
    @(posedge clk);
    #1;
  endtask
  
  // Test 5: grant_release
  task test_grant_release();
    $display("  Running grant_release");
    apply_reset();
    
    // Get master 2 granted
    req2 = 1;
    addr2_i = 8'hF0;
    data2_i = 8'h0F;
    stb2_i = 1;
    we2_i = 0;
    
    @(posedge clk);
    #1;
    check_gnt2_state(8'hF0, 8'h0F, 1'b1, 1'b0);
    
    // Release request
    req2 = 0;
    @(posedge clk);
    #1;
    
    // Check grant deasserted
    check_no_grant();
    
    // Check outputs are not driven by master 2 anymore
    if (addr_o !== 8'h00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] addr_o not cleared after grant release"); end
    if (data_o !== 8'h00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] data_o not cleared after grant release"); end
    if (stb_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] stb_o not cleared after grant release"); end
    if (we_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] we_o not cleared after grant release"); end
    
    // Verify can re-acquire grant
    req2 = 1;
    addr2_i = 8'h55;
    data2_i = 8'hAA;
    stb2_i = 1;
    we2_i = 1;
    @(posedge clk);
    #1;
    check_gnt2_state(8'h55, 8'hAA, 1'b1, 1'b1);
    
    // Cleanup
    req2 = 0;
    @(posedge clk);
    #1;
  endtask
  
  // Main test flow
  initial begin
    $display("Starting REQ_GRANT_MASTER2 tests");
    
    // Run all tests
    test_master2_granted_with_request();
    test_master2_granted_request_released();
    test_grant_acquisition();
    test_grant_retention_under_contention();
    test_grant_release();
    
    $display("PASS: [REQ_GRANT_MASTER2]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Timeout watchdog
  initial begin
    #10000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Testbench timeout"); end
  end

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER0 =====
module tb_REQ_OUTPUT_MUX_MASTER0;
    reg __req_done = 1'b0;
  // DUT signals
  reg clk;
  reg rst;
  reg [7:0] addr0_i, addr1_i, addr2_i;
  reg [7:0] data0_i, data1_i, data2_i;
  reg stb0_i, stb1_i, stb2_i;
  reg we0_i, we1_i, we2_i;
  reg req0, req1, req2;
  wire gnt0, gnt1, gnt2;
  wire [7:0] addr_o, data_o;
  wire stb_o, we_o;

  // DUT instantiation
  wishboneArb dut (
    .clk(clk),
    .rst(rst),
    .addr0_i(addr0_i), .data0_i(data0_i), .stb0_i(stb0_i), .we0_i(we0_i), .req0(req0), .gnt0(gnt0),
    .addr1_i(addr1_i), .data1_i(data1_i), .stb1_i(stb1_i), .we1_i(we1_i), .req1(req1), .gnt1(gnt1),
    .addr2_i(addr2_i), .data2_i(data2_i), .stb2_i(stb2_i), .we2_i(we2_i), .req2(req2), .gnt2(gnt2),
    .addr_o(addr_o), .data_o(data_o), .stb_o(stb_o), .we_o(we_o)
  );

  // Clock generation
  initial clk = 0;
  always #5 clk = ~clk;

  // Test task to check master0 mux outputs
  task check_master0_mux;
    input [7:0] expected_addr;
    input [7:0] expected_data;
    input expected_stb;
    input expected_we;
    input [7:0] test_addr1, test_data1;
    input test_stb1, test_we1;
    input [7:0] test_addr2, test_data2;
    input test_stb2, test_we2;
    begin
      // Wait for outputs to settle
      @(posedge clk);
      #1;
      if (addr_o !== expected_addr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o mismatch: expected %0h, got %0h", expected_addr, addr_o); end
      if (data_o !== expected_data)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] data_o mismatch: expected %0h, got %0h", expected_data, data_o); end
      if (stb_o !== expected_stb)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o mismatch: expected %0b, got %0b", expected_stb, stb_o); end
      if (we_o !== expected_we)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o mismatch: expected %0b, got %0b", expected_we, we_o); end
    end
  endtask

  // Test procedure
  initial begin
    // Initialize all inputs
    rst = 1;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0; req0 = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0; req2 = 0;

    // Reset
    @(posedge clk);
    #1;
    if (gnt0 || gnt1 || gnt2)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] Grants not deasserted after reset"); end
    rst = 0;

    // Test 1: mux_selects_master0 - basic address/data forwarding
    @(posedge clk);
    #1;
    addr0_i = 8'hA5; data0_i = 8'h5A; stb0_i = 1; we0_i = 0;
    addr1_i = 8'h11; data1_i = 8'h22; stb1_i = 0; we1_i = 0;
    addr2_i = 8'h33; data2_i = 8'h44; stb2_i = 0; we2_i = 0;
    req0 = 1; req1 = 0; req2 = 0;
    @(posedge clk);
    #1;
    if (!gnt0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] Master0 not granted"); end
    check_master0_mux(8'hA5, 8'h5A, 1'b1, 1'b0, 8'h11, 8'h22, 1'b0, 1'b0, 8'h33, 8'h44, 1'b0, 1'b0);

    // Test 2: mux_selects_master0_with_strobe - strobe forwarding
    @(posedge clk);
    #1;
    addr0_i = 8'hC3; data0_i = 8'h3C; stb0_i = 1; we0_i = 0;
    req0 = 1;
    @(posedge clk);
    #1;
    check_master0_mux(8'hC3, 8'h3C, 1'b1, 1'b0, 8'h11, 8'h22, 1'b0, 1'b0, 8'h33, 8'h44, 1'b0, 1'b0);

    // Test 3: mux_selects_master0_write - write enable forwarding
    @(posedge clk);
    #1;
    addr0_i = 8'hF0; data0_i = 8'h0F; stb0_i = 1; we0_i = 1;
    req0 = 1;
    @(posedge clk);
    #1;
    check_master0_mux(8'hF0, 8'h0F, 1'b1, 1'b1, 8'h11, 8'h22, 1'b0, 1'b0, 8'h33, 8'h44, 1'b0, 1'b0);

    // Test 4: distinct_master_data - verify master0 data distinct from others
    @(posedge clk);
    #1;
    addr0_i = 8'hDE; data0_i = 8'hAD; stb0_i = 1; we0_i = 0;
    addr1_i = 8'hBE; data1_i = 8'hEF; stb1_i = 1; we1_i = 1;
    addr2_i = 8'hCA; data2_i = 8'hFE; stb2_i = 1; we2_i = 1;
    req0 = 1; req1 = 1; req2 = 1;
    @(posedge clk);
    #1;
    if (!gnt0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] Master0 not granted with all requests"); end
    check_master0_mux(8'hDE, 8'hAD, 1'b1, 1'b0, 8'hBE, 8'hEF, 1'b1, 1'b1, 8'hCA, 8'hFE, 1'b1, 1'b1);

    // Release master0 request
    req0 = 0;
    @(posedge clk);
    #1;

    $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER1 =====
module tb_REQ_OUTPUT_MUX_MASTER1;
    reg __req_done = 1'b0;
  // DUT signals
  reg clk;
  reg rst;
  reg [7:0] addr0_i, addr1_i, addr2_i;
  reg [7:0] data0_i, data1_i, data2_i;
  reg stb0_i, stb1_i, stb2_i;
  reg we0_i, we1_i, we2_i;
  reg req0, req1, req2;
  wire gnt0, gnt1, gnt2;
  wire [7:0] addr_o, data_o;
  wire stb_o, we_o;
  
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
  task apply_reset;
    begin
      rst = 1;
      req0 = 0; req1 = 0; req2 = 0;
      addr0_i = 0; addr1_i = 0; addr2_i = 0;
      data0_i = 0; data1_i = 0; data2_i = 0;
      stb0_i = 0; stb1_i = 0; stb2_i = 0;
      we0_i = 0; we1_i = 0; we2_i = 0;
      @(posedge clk);
      #1;
      rst = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Task to check master1 output mux
  task check_master1_mux;
    input [7:0] expected_addr;
    input [7:0] expected_data;
    input expected_stb;
    input expected_we;
    input [31:0] test_id;
    begin
      if (addr_o !== expected_addr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test %0d: addr_o mismatch. Expected %h, got %h", test_id, expected_addr, addr_o); end
      if (data_o !== expected_data)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test %0d: data_o mismatch. Expected %h, got %h", test_id, expected_data, data_o); end
      if (stb_o !== expected_stb)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test %0d: stb_o mismatch. Expected %b, got %b", test_id, expected_stb, stb_o); end
      if (we_o !== expected_we)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test %0d: we_o mismatch. Expected %b, got %b", test_id, expected_we, we_o); end
    end
  endtask
  
  // Test sequence
  initial begin
    // Initialize all signals
    clk = 0;
    rst = 0;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 0; addr1_i = 0; addr2_i = 0;
    data0_i = 0; data1_i = 0; data2_i = 0;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    
    // Test 1: mux_selects_master1 - basic address/data forwarding
    apply_reset();
    // Set master1 inputs
    addr1_i = 8'hA5;
    data1_i = 8'h3C;
    stb1_i = 0;
    we1_i = 0;
    // Request master1
    req1 = 1;
    @(posedge clk);
    #1;
    // Check grant and output mux
    if (gnt1 !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 1: gnt1 not asserted"); end
    check_master1_mux(8'hA5, 8'h3C, 1'b0, 1'b0, 1);
    
    // Test 2: mux_selects_master1_with_strobe - strobe forwarding
    // Change strobe while still granted
    stb1_i = 1;
    @(posedge clk);
    #1;
    check_master1_mux(8'hA5, 8'h3C, 1'b1, 1'b0, 2);
    
    // Test 3: mux_selects_master1_write - write enable forwarding
    we1_i = 1;
    @(posedge clk);
    #1;
    check_master1_mux(8'hA5, 8'h3C, 1'b1, 1'b1, 3);
    
    // Test 4: distinct_master_data - verify different data values
    // Change data and address while still granted
    addr1_i = 8'h5A;
    data1_i = 8'hC3;
    @(posedge clk);
    #1;
    check_master1_mux(8'h5A, 8'hC3, 1'b1, 1'b1, 4);
    
    // Test 5: Verify master1 outputs are not affected by other masters
    // Change other master inputs while master1 still granted
    addr0_i = 8'h11;
    data0_i = 8'h22;
    stb0_i = 1;
    we0_i = 1;
    addr2_i = 8'h33;
    data2_i = 8'h44;
    stb2_i = 1;
    we2_i = 1;
    @(posedge clk);
    #1;
    check_master1_mux(8'h5A, 8'hC3, 1'b1, 1'b1, 5);
    
    // Test 6: Verify outputs remain stable while request held
    // Keep master1 request active and check outputs remain
    @(posedge clk);
    #1;
    check_master1_mux(8'h5A, 8'hC3, 1'b1, 1'b1, 6);
    
    // Test 7: Verify deassertion of grant when request removed
    req1 = 0;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 7: gnt1 not deasserted after request removal"); end
    
    // Test 8: Verify master1 can be re-granted with new data
    // Set new master1 data and request again
    addr1_i = 8'hDE;
    data1_i = 8'hAD;
    stb1_i = 0;
    we1_i = 0;
    req1 = 1;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 8: gnt1 not asserted for second request"); end
    check_master1_mux(8'hDE, 8'hAD, 1'b0, 1'b0, 8);
    
    // Test 9: Verify output mux with all signals high
    addr1_i = 8'hFF;
    data1_i = 8'hFF;
    stb1_i = 1;
    we1_i = 1;
    @(posedge clk);
    #1;
    check_master1_mux(8'hFF, 8'hFF, 1'b1, 1'b1, 9);
    
    // Test 10: Verify output mux with all signals low
    addr1_i = 8'h00;
    data1_i = 8'h00;
    stb1_i = 0;
    we1_i = 0;
    @(posedge clk);
    #1;
    check_master1_mux(8'h00, 8'h00, 1'b0, 1'b0, 10);
    
    // Cleanup
    req1 = 0;
    @(posedge clk);
    #1;
    
    $display("PASS: [REQ_OUTPUT_MUX_MASTER1]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Simulation timeout"); end
  end

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER2 =====
module tb_REQ_OUTPUT_MUX_MASTER2;
    reg __req_done = 1'b0;
  // DUT signals
  reg clk;
  reg rst;
  reg [7:0] addr0_i, addr1_i, addr2_i;
  reg [7:0] data0_i, data1_i, data2_i;
  reg stb0_i, stb1_i, stb2_i;
  reg we0_i, we1_i, we2_i;
  reg req0, req1, req2;
  wire gnt0, gnt1, gnt2;
  wire [7:0] addr_o, data_o;
  wire stb_o, we_o;
  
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
  
  // Test task to check master2 mux output
  task check_master2_mux;
    input [7:0] expected_addr;
    input [7:0] expected_data;
    input expected_stb;
    input expected_we;
    input [31:0] test_id;
    begin
      @(posedge clk);
      #1; // Sample after clock edge
      if (addr_o !== expected_addr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: addr_o mismatch. Expected %h, got %h", test_id, expected_addr, addr_o); end
      if (data_o !== expected_data)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: data_o mismatch. Expected %h, got %h", test_id, expected_data, data_o); end
      if (stb_o !== expected_stb)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: stb_o mismatch. Expected %b, got %b", test_id, expected_stb, stb_o); end
      if (we_o !== expected_we)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: we_o mismatch. Expected %b, got %b", test_id, expected_we, we_o); end
    end
  endtask
  
  // Task to reset DUT
  task reset_dut;
    begin
      rst = 1;
      req0 = 0; req1 = 0; req2 = 0;
      addr0_i = 8'h00; addr1_i = 8'h00; addr2_i = 8'h00;
      data0_i = 8'h00; data1_i = 8'h00; data2_i = 8'h00;
      stb0_i = 0; stb1_i = 0; stb2_i = 0;
      we0_i = 0; we1_i = 0; we2_i = 0;
      @(posedge clk);
      #1;
      rst = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Task to grant master2 and check mux
  task grant_master2_and_check;
    input [7:0] test_addr;
    input [7:0] test_data;
    input test_stb;
    input test_we;
    input [31:0] test_id;
    begin
      // Set master2 inputs
      addr2_i = test_addr;
      data2_i = test_data;
      stb2_i = test_stb;
      we2_i = test_we;
      
      // Request master2
      req2 = 1;
      @(posedge clk);
      #1;
      
      // Check grant
      if (gnt2 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: gnt2 not asserted", test_id); end
      if (gnt0 !== 1'b0 || gnt1 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: Other grants asserted", test_id); end
      
      // Check mux outputs
      check_master2_mux(test_addr, test_data, test_stb, test_we, test_id);
      
      // Release request
      req2 = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize all signals
    rst = 0;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 8'h00; addr1_i = 8'h00; addr2_i = 8'h00;
    data0_i = 8'h00; data1_i = 8'h00; data2_i = 8'h00;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    
    // Reset DUT
    reset_dut();
    
    // Test 1: mux_selects_master2 - basic address/data forwarding
    grant_master2_and_check(8'hA5, 8'h5A, 1'b0, 1'b0, 1);
    
    // Test 2: mux_selects_master2_with_strobe - strobe signal forwarding
    grant_master2_and_check(8'h3C, 8'hC3, 1'b1, 1'b0, 2);
    
    // Test 3: mux_selects_master2_write - write enable forwarding
    grant_master2_and_check(8'hF0, 8'h0F, 1'b1, 1'b1, 3);
    
    // Test 4: distinct_master_data - verify master2 data is distinct from others
    begin
      // Set different data for all masters
      addr0_i = 8'h11; data0_i = 8'hAA;
      addr1_i = 8'h22; data1_i = 8'hBB;
      addr2_i = 8'h33; data2_i = 8'hCC;
      stb0_i = 0; stb1_i = 0; stb2_i = 1;
      we0_i = 0; we1_i = 0; we2_i = 1;
      
      // Request master2
      req2 = 1;
      @(posedge clk);
      #1;
      
      // Check grant
      if (gnt2 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test 4: gnt2 not asserted"); end
      
      // Check mux outputs - should be master2's values
      check_master2_mux(8'h33, 8'hCC, 1'b1, 1'b1, 4);
      
      // Release request
      req2 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 5: Verify master2 mux after other masters have been serviced
    begin
      // First service master0
      addr0_i = 8'h10; data0_i = 8'h01;
      stb0_i = 1; we0_i = 0;
      req0 = 1;
      @(posedge clk);
      #1;
      if (gnt0 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test 5: gnt0 not asserted"); end
      req0 = 0;
      @(posedge clk);
      #1;
      
      // Then service master2
      addr2_i = 8'h99; data2_i = 8'h66;
      stb2_i = 1; we2_i = 1;
      req2 = 1;
      @(posedge clk);
      #1;
      if (gnt2 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test 5: gnt2 not asserted after master0"); end
      
      // Check mux outputs
      check_master2_mux(8'h99, 8'h66, 1'b1, 1'b1, 5);
      
      req2 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 6: Verify master2 mux with all zeros
    grant_master2_and_check(8'h00, 8'h00, 1'b0, 1'b0, 6);
    
    // Test 7: Verify master2 mux with all ones
    grant_master2_and_check(8'hFF, 8'hFF, 1'b1, 1'b1, 7);
    
    // Test 8: Verify master2 mux with alternating pattern
    grant_master2_and_check(8'hAA, 8'h55, 1'b1, 1'b0, 8);
    
    // Test 9: Verify master2 mux with different strobe/we combinations
    grant_master2_and_check(8'h12, 8'h34, 1'b0, 1'b1, 9);
    grant_master2_and_check(8'h56, 8'h78, 1'b1, 1'b0, 10);
    grant_master2_and_check(8'h9A, 8'hBC, 1'b1, 1'b1, 11);
    
    // Test 10: Verify master2 mux after reset
    reset_dut();
    grant_master2_and_check(8'hDE, 8'hAD, 1'b1, 1'b1, 12);
    
    // All tests passed
    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Timeout watchdog
  initial begin
    #10000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Simulation timeout"); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module wishbonearb_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_REQUEST_STATE_TRANSITIONS u_REQ_REQUEST_STATE_TRANSITIONS();
    tb_REQ_GRANT_MASTER0 u_REQ_GRANT_MASTER0();
    tb_REQ_GRANT_MASTER1 u_REQ_GRANT_MASTER1();
    tb_REQ_GRANT_MASTER2 u_REQ_GRANT_MASTER2();
    tb_REQ_OUTPUT_MUX_MASTER0 u_REQ_OUTPUT_MUX_MASTER0();
    tb_REQ_OUTPUT_MUX_MASTER1 u_REQ_OUTPUT_MUX_MASTER1();
    tb_REQ_OUTPUT_MUX_MASTER2 u_REQ_OUTPUT_MUX_MASTER2();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_REQUEST_STATE_TRANSITIONS.__req_done && u_REQ_GRANT_MASTER0.__req_done && u_REQ_GRANT_MASTER1.__req_done && u_REQ_GRANT_MASTER2.__req_done && u_REQ_OUTPUT_MUX_MASTER0.__req_done && u_REQ_OUTPUT_MUX_MASTER1.__req_done && u_REQ_OUTPUT_MUX_MASTER2.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
