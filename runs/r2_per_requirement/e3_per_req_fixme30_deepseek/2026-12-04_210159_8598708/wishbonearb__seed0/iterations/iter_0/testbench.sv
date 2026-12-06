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
    @(negedge clk);
    @(negedge clk);
    rst = 0;
    @(negedge clk);
  endtask
  
  // Task to check reset state
  task check_reset_state(input string scenario);
    // Check all grants deasserted
    if (gnt0 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: gnt0 not deasserted after reset", scenario); end
    if (gnt1 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: gnt1 not deasserted after reset", scenario); end
    if (gnt2 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: gnt2 not deasserted after reset", scenario); end
    
    // Check mux selector reset to master 0 (addr_o should reflect master 0 inputs)
    // Since no master is granted, outputs should be from master 0 (default)
    if (addr_o !== addr0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: addr_o not from master 0 after reset", scenario); end
    if (data_o !== data0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: data_o not from master 0 after reset", scenario); end
    if (stb_o !== stb0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: stb_o not from master 0 after reset", scenario); end
    if (we_o !== we0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: we_o not from master 0 after reset", scenario); end
    
    // Check REQ_0 state by verifying that master 0 request gets granted
    // This confirms we're in REQ_0 state
    req0 = 1;
    @(negedge clk);
    @(negedge clk);
    if (gnt0 !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: Not in REQ_0 state after reset (master 0 not granted)", scenario); end
    if (gnt1 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: gnt1 asserted while in REQ_0 state", scenario); end
    if (gnt2 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: gnt2 asserted while in REQ_0 state", scenario); end
    req0 = 0;
    @(negedge clk);
    @(negedge clk);
  endtask
  
  // Test scenarios
  initial begin
    // Initialize inputs
    addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1; we0_i = 1; req0 = 0;
    addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1; we1_i = 1; req1 = 0;
    addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1; we2_i = 1; req2 = 0;
    
    // Wait for initial reset
    rst = 1;
    repeat(2) @(negedge clk);
    rst = 0;
    @(negedge clk);
    
    // Scenario 1: reset_active - basic reset check
    begin
      // Apply reset
      rst = 1;
      repeat(2) @(negedge clk);
      rst = 0;
      @(negedge clk);
      check_reset_state("reset_active");
    end
    
    // Scenario 2: reset_active_with_master0_request
    begin
      // Set master 0 request before reset
      req0 = 1;
      @(negedge clk);
      // Apply reset
      rst = 1;
      repeat(2) @(negedge clk);
      rst = 0;
      @(negedge clk);
      check_reset_state("reset_active_with_master0_request");
      req0 = 0;
    end
    
    // Scenario 3: reset_active_with_master1_request
    begin
      // Set master 1 request before reset
      req1 = 1;
      @(negedge clk);
      // Apply reset
      rst = 1;
      repeat(2) @(negedge clk);
      rst = 0;
      @(negedge clk);
      check_reset_state("reset_active_with_master1_request");
      req1 = 0;
    end
    
    // Scenario 4: reset_active_with_master2_request
    begin
      // Set master 2 request before reset
      req2 = 1;
      @(negedge clk);
      // Apply reset
      rst = 1;
      repeat(2) @(negedge clk);
      rst = 0;
      @(negedge clk);
      check_reset_state("reset_active_with_master2_request");
      req2 = 0;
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
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Only gnt0 should be asserted"); end
    // Release request to return to request state
    req0 = 0;
    @(posedge clk);
    #1;
    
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
    // Need to be in REQ_1 state. Currently after releasing req1, we should be in REQ_2
    // Move to REQ_0 by cycling through
    req2 = 0;
    @(posedge clk);
    #1;
    // Now in REQ_0, move to REQ_1
    req0 = 0;
    @(posedge clk);
    #1;
    // Now in REQ_1, test req1 active
    req1 = 1;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req1 active in REQ_1 should grant master 1"); end
    if (gnt0 !== 1'b0 || gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Only gnt1 should be asserted"); end
    req1 = 0;
    @(posedge clk);
    #1;
    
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
    // Need to be in REQ_2 state. Currently after releasing req2, we should be in REQ_0
    // Move to REQ_1, then REQ_2
    req0 = 0;
    @(posedge clk);
    #1;
    req1 = 0;
    @(posedge clk);
    #1;
    // Now in REQ_2, test req2 active
    req2 = 1;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req2 active in REQ_2 should grant master 2"); end
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Only gnt2 should be asserted"); end
    req2 = 0;
    @(posedge clk);
    #1;
    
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
    // Need to be in REQ_0 state. Currently after releasing req0, we should be in REQ_1
    // Move to REQ_2, then REQ_0
    req1 = 0;
    @(posedge clk);
    #1;
    req2 = 0;
    @(posedge clk);
    #1;
    // Now in REQ_0, assert all requests
    req0 = 1; req1 = 1; req2 = 1;
    @(posedge clk);
    #1;
    // Master 0 has highest priority
    if (gnt0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] All masters requesting, master 0 should get grant"); end
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Only gnt0 should be asserted when all request"); end
    // Release req0, master 1 should get grant
    req0 = 0;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] After master 0 releases, master 1 should get grant"); end
    // Release req1, master 2 should get grant
    req1 = 0;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] After master 1 releases, master 2 should get grant"); end
    // Release all
    req2 = 0;
    @(posedge clk);
    #1;
    
    // Test 8: no_master_requesting
    $display("Test: no_master_requesting");
    // Need to be in REQ_0 state. Currently after releasing req2, we should be in REQ_0
    // Verify no grants
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] No grants should be asserted when no requests"); end
    // Cycle through all request states with no requests
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] No grants should be asserted when no requests (cycle 1)"); end
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] No grants should be asserted when no requests (cycle 2)"); end
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] No grants should be asserted when no requests (cycle 3)"); end
    
    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Requirement Group: REQ_GRANT_MASTER0 =====
module tb_REQ_GRANT_MASTER0;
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
    
    // Test 1: grant_acquisition - master0 gets grant when req0 asserted
    req0 = 1;
    addr0_i = 8'hA5;
    data0_i = 8'h5A;
    stb0_i = 1;
    we0_i = 1;
    @(posedge clk);
    #1;
    check_gnt0_asserted("grant_acquisition");
    check_mux_outputs("grant_acquisition");
    
    // Test 2: grant_retention_under_contention - master0 holds grant even with other requests
    req1 = 1;
    req2 = 1;
    addr1_i = 8'h11;
    data1_i = 8'h22;
    stb1_i = 1;
    we1_i = 1;
    addr2_i = 8'h33;
    data2_i = 8'h44;
    stb2_i = 1;
    we2_i = 1;
    @(posedge clk);
    #1;
    check_gnt0_asserted("grant_retention_under_contention");
    check_mux_outputs("grant_retention_under_contention");
    check_other_grants_deasserted("grant_retention_under_contention");
    
    // Test 3: master0_granted_with_request - continue holding while req0 stays high
    repeat(3) begin
      @(posedge clk);
      #1;
      check_gnt0_asserted("master0_granted_with_request");
      check_mux_outputs("master0_granted_with_request");
    end
    
    // Test 4: master0_granted_request_released - grant deasserts when req0 goes low
    req0 = 0;
    @(posedge clk);
    #1;
    check_gnt0_deasserted("master0_granted_request_released");
    
    // Test 5: grant_release - transitions to REQ_1 and grants master1 if requested
    // Since req1 is still high, master1 should get grant
    @(posedge clk);
    #1;
    check_gnt1_asserted("grant_release");
    check_mux_outputs_master1("grant_release");
    
    // Cleanup
    req1 = 0;
    req2 = 0;
    @(posedge clk);
    #1;
    
    $display("PASS: [REQ_GRANT_MASTER0]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Task to check gnt0 is asserted
  task check_gnt0_asserted(input string test_name);
    if (gnt0 !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt0 not asserted", test_name); end
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: other grants asserted", test_name); end
  endtask
  
  // Task to check gnt0 is deasserted
  task check_gnt0_deasserted(input string test_name);
    if (gnt0 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt0 still asserted", test_name); end
  endtask
  
  // Task to check gnt1 is asserted
  task check_gnt1_asserted(input string test_name);
    if (gnt1 !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt1 not asserted after master0 release", test_name); end
    if (gnt0 !== 1'b0 || gnt2 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: other grants asserted", test_name); end
  endtask
  
  // Task to check other grants are deasserted
  task check_other_grants_deasserted(input string test_name);
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: other grants should be deasserted", test_name); end
  endtask
  
  // Task to check mux outputs for master0
  task check_mux_outputs(input string test_name);
    if (addr_o !== addr0_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: addr_o mismatch, expected %h got %h", test_name, addr0_i, addr_o); end
    if (data_o !== data0_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: data_o mismatch, expected %h got %h", test_name, data0_i, data_o); end
    if (stb_o !== stb0_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: stb_o mismatch, expected %b got %b", test_name, stb0_i, stb_o); end
    if (we_o !== we0_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: we_o mismatch, expected %b got %b", test_name, we0_i, we_o); end
  endtask
  
  // Task to check mux outputs for master1
  task check_mux_outputs_master1(input string test_name);
    if (addr_o !== addr1_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: addr_o mismatch for master1, expected %h got %h", test_name, addr1_i, addr_o); end
    if (data_o !== data1_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: data_o mismatch for master1, expected %h got %h", test_name, data1_i, data_o); end
    if (stb_o !== stb1_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: stb_o mismatch for master1, expected %b got %b", test_name, stb1_i, stb_o); end
    if (we_o !== we1_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: we_o mismatch for master1, expected %b got %b", test_name, we1_i, we_o); end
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
    
    // Reset
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
    
    // Test 1: grant_acquisition - Master 1 gets grant when req1 asserted
    // First ensure we're in REQ_0 state by having no requests
    @(posedge clk);
    #1;
    
    // Assert req1
    req1 = 1;
    addr1_i = 8'hA5;
    data1_i = 8'h5A;
    stb1_i = 1;
    we1_i = 1;
    
    // Wait for grant
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 not granted after request"); end
    if (gnt0 !== 1'b0 || gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Other grants asserted during master 1 grant"); end
    
    // Check mux selection
    if (addr_o !== 8'hA5) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address not selected from master 1"); end
    if (data_o !== 8'h5A) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Data not selected from master 1"); end
    if (stb_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Strobe not selected from master 1"); end
    if (we_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Write enable not selected from master 1"); end
    
    // Test 2: grant_retention_under_contention - Master 1 holds grant while req1 asserted
    // Assert other requests while master 1 has grant
    req0 = 1;
    req2 = 1;
    
    // Wait a few cycles
    repeat (3) @(posedge clk);
    #1;
    
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 lost grant under contention"); end
    if (gnt0 !== 1'b0 || gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Other grants asserted during master 1 retention"); end
    
    // Check outputs still from master 1
    if (addr_o !== 8'hA5) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address changed during grant retention"); end
    if (data_o !== 8'h5A) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Data changed during grant retention"); end
    if (stb_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Strobe changed during grant retention"); end
    if (we_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Write enable changed during grant retention"); end
    
    // Test 3: master1_granted_with_request - Verify grant held while req1 stays high
    // Change master 1 inputs while grant held
    addr1_i = 8'hC3;
    data1_i = 8'h3C;
    stb1_i = 0;
    we1_i = 0;
    
    @(posedge clk);
    #1;
    
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 grant not held with request"); end
    if (addr_o !== 8'hC3) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address not updated from master 1"); end
    if (data_o !== 8'h3C) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Data not updated from master 1"); end
    if (stb_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Strobe not updated from master 1"); end
    if (we_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Write enable not updated from master 1"); end
    
    // Test 4: master1_granted_request_released - Grant deasserts when req1 deasserts
    // Deassert req1
    req1 = 0;
    
    @(posedge clk);
    #1;
    
    if (gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 grant not deasserted after request release"); end
    
    // Test 5: grant_release - Verify transition to REQ_2 state
    // After master 1 releases, arbiter should check master 2
    // Assert req2 to verify transition
    req2 = 1;
    addr2_i = 8'h77;
    data2_i = 8'h88;
    stb2_i = 1;
    we2_i = 1;
    
    @(posedge clk);
    #1;
    
    if (gnt2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 2 not granted after master 1 release"); end
    if (gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 grant still asserted after transition"); end
    if (addr_o !== 8'h77) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address not from master 2 after transition"); end
    if (data_o !== 8'h88) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Data not from master 2 after transition"); end
    
    // Clean up
    req2 = 0;
    req0 = 0;
    
    // Wait for master 2 to release
    @(posedge clk);
    #1;
    
    // Additional check: verify master 1 can get grant again after release
    req1 = 1;
    addr1_i = 8'h11;
    data1_i = 8'h22;
    stb1_i = 1;
    we1_i = 1;
    
    // Need to wait for arbiter to cycle through states
    // After master 2 releases, it goes to REQ_0, then REQ_1
    @(posedge clk);
    #1;
    @(posedge clk);
    #1;
    
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 cannot reacquire grant"); end
    if (addr_o !== 8'h11) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address not from master 1 on reacquisition"); end
    if (data_o !== 8'h22) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Data not from master 1 on reacquisition"); end
    
    // Release and finish
    req1 = 0;
    @(posedge clk);
    #1;
    
    $display("PASS: [REQ_GRANT_MASTER1]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Requirement Group: REQ_GRANT_MASTER2 =====
module tb_REQ_GRANT_MASTER2;
    reg __req_done = 1'b0;
  // DUT signals
  logic clk, rst;
  logic [7:0] addr0_i, addr1_i, addr2_i;
  logic [7:0] data0_i, data1_i, data2_i;
  logic stb0_i, stb1_i, stb2_i;
  logic we0_i, we1_i, we2_i;
  logic req0, req1, req2;
  logic gnt0, gnt1, gnt2;
  logic [7:0] addr_o, data_o;
  logic stb_o, we_o;
  
  // Testbench control
  int test_count = 0;
  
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
  initial begin
    clk = 0;
    forever #5 clk = ~clk;
  end
  
  // Reset task
  task reset_dut();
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
  
  // Wait for clock edge
  task wait_clk();
    @(posedge clk);
    #1;
  endtask
  
  // Check grant signals
  task check_grants(expected_gnt0, expected_gnt1, expected_gnt2, string msg);
    if (gnt0 !== expected_gnt0 || gnt1 !== expected_gnt1 || gnt2 !== expected_gnt2) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - Expected gnt0=%0d gnt1=%0d gnt2=%0d, got gnt0=%0d gnt1=%0d gnt2=%0d", 
             msg, expected_gnt0, expected_gnt1, expected_gnt2, gnt0, gnt1, gnt2); end
    end
  endtask
  
  // Check master2 outputs
  task check_master2_outputs(string msg);
    if (addr_o !== addr2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - addr_o mismatch: expected %0d, got %0d", msg, addr2_i, addr_o); end
    if (data_o !== data2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - data_o mismatch: expected %0d, got %0d", msg, data2_i, data_o); end
    if (stb_o !== stb2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - stb_o mismatch: expected %0d, got %0d", msg, stb2_i, stb_o); end
    if (we_o !== we2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - we_o mismatch: expected %0d, got %0d", msg, we2_i, we_o); end
  endtask
  
  // Test 1: master2_granted_with_request
  task test_master2_granted_with_request();
    string test_name = "master2_granted_with_request";
    
    // Setup master2 request
    addr2_i = 8'hA5;
    data2_i = 8'h3C;
    stb2_i = 1;
    we2_i = 1;
    req2 = 1;
    
    // Ensure no other requests
    req0 = 0; req1 = 0;
    
    // Wait for grant
    wait_clk();
    wait_clk();
    
    // Check grant signals
    check_grants(0, 0, 1, test_name);
    
    // Check outputs
    check_master2_outputs(test_name);
    
    test_count++;
  endtask
  
  // Test 2: master2_granted_request_released
  task test_master2_granted_request_released();
    string test_name = "master2_granted_request_released";
    
    // Setup master2 request
    addr2_i = 8'h42;
    data2_i = 8'h99;
    stb2_i = 0;
    we2_i = 0;
    req2 = 1;
    
    // Wait for grant
    wait_clk();
    wait_clk();
    
    // Verify grant
    check_grants(0, 0, 1, test_name);
    
    // Release request
    req2 = 0;
    wait_clk();
    
    // Check grant deasserted
    check_grants(0, 0, 0, test_name);
    
    test_count++;
  endtask
  
  // Test 3: grant_acquisition
  task test_grant_acquisition();
    string test_name = "grant_acquisition";
    
    // Start with no requests
    req0 = 0; req1 = 0; req2 = 0;
    wait_clk();
    
    // Assert master2 request
    addr2_i = 8'h77;
    data2_i = 8'h11;
    stb2_i = 1;
    we2_i = 1;
    req2 = 1;
    
    // Wait for grant
    wait_clk();
    wait_clk();
    
    // Check grant
    check_grants(0, 0, 1, test_name);
    check_master2_outputs(test_name);
    
    test_count++;
  endtask
  
  // Test 4: grant_retention_under_contention
  task test_grant_retention_under_contention();
    string test_name = "grant_retention_under_contention";
    
    // Setup master2 request
    addr2_i = 8'h55;
    data2_i = 8'hAA;
    stb2_i = 1;
    we2_i = 1;
    req2 = 1;
    
    // Wait for grant
    wait_clk();
    wait_clk();
    
    // Verify grant
    check_grants(0, 0, 1, test_name);
    
    // Assert higher priority requests while master2 holds grant
    req0 = 1;
    req1 = 1;
    
    // Wait multiple cycles
    wait_clk();
    wait_clk();
    wait_clk();
    
    // Master2 should still hold grant
    check_grants(0, 0, 1, test_name);
    check_master2_outputs(test_name);
    
    // Release higher priority requests
    req0 = 0;
    req1 = 0;
    
    test_count++;
  endtask
  
  // Test 5: grant_release
  task test_grant_release();
    string test_name = "grant_release";
    
    // Setup master2 request
    addr2_i = 8'h33;
    data2_i = 8'hCC;
    stb2_i = 1;
    we2_i = 1;
    req2 = 1;
    
    // Wait for grant
    wait_clk();
    wait_clk();
    
    // Verify grant
    check_grants(0, 0, 1, test_name);
    
    // Release request
    req2 = 0;
    wait_clk();
    
    // Check grant deasserted
    check_grants(0, 0, 0, test_name);
    
    // Verify transition to REQ_0 by checking master0 can get grant next
    req0 = 1;
    addr0_i = 8'h01;
    data0_i = 8'h02;
    stb0_i = 1;
    we0_i = 1;
    wait_clk();
    wait_clk();
    
    // Master0 should get grant
    check_grants(1, 0, 0, test_name);
    
    // Cleanup
    req0 = 0;
    
    test_count++;
  endtask
  
  // Main test sequence
  initial begin
    // Initialize
    reset_dut();
    
    // Run tests
    test_master2_granted_with_request();
    reset_dut();
    
    test_master2_granted_request_released();
    reset_dut();
    
    test_grant_acquisition();
    reset_dut();
    
    test_grant_retention_under_contention();
    reset_dut();
    
    test_grant_release();
    
    // All tests passed
    $display("PASS: [REQ_GRANT_MASTER2]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER0 =====
module tb_REQ_OUTPUT_MUX_MASTER0;
    reg __req_done = 1'b0;
  // DUT signals
  logic clk, rst;
  logic [7:0] addr0_i, data0_i, addr1_i, data1_i, addr2_i, data2_i;
  logic stb0_i, we0_i, req0, gnt0;
  logic stb1_i, we1_i, req1, gnt1;
  logic stb2_i, we2_i, req2, gnt2;
  logic [7:0] addr_o, data_o;
  logic stb_o, we_o;

  // DUT instantiation
  wishboneArb dut (
    .clk(clk), .rst(rst),
    .addr0_i(addr0_i), .data0_i(data0_i), .stb0_i(stb0_i), .we0_i(we0_i), .req0(req0), .gnt0(gnt0),
    .addr1_i(addr1_i), .data1_i(data1_i), .stb1_i(stb1_i), .we1_i(we1_i), .req1(req1), .gnt1(gnt1),
    .addr2_i(addr2_i), .data2_i(data2_i), .stb2_i(stb2_i), .we2_i(we2_i), .req2(req2), .gnt2(gnt2),
    .addr_o(addr_o), .data_o(data_o), .stb_o(stb_o), .we_o(we_o)
  );

  // Clock generation
  localparam CLK_PERIOD = 10;
  initial clk = 0;
  always #(CLK_PERIOD/2) clk = ~clk;

  // Task to apply reset
  task apply_reset();
    rst = 1;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 0; data0_i = 0; stb0_i = 0; we0_i = 0;
    addr1_i = 0; data1_i = 0; stb1_i = 0; we1_i = 0;
    addr2_i = 0; data2_i = 0; stb2_i = 0; we2_i = 0;
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
  endtask

  // Task to wait for grant
  task wait_for_grant(input logic [1:0] master);
    // Wait until the corresponding grant is asserted
    case (master)
      2'b00: wait (gnt0 == 1);
      2'b01: wait (gnt1 == 1);
      2'b10: wait (gnt2 == 1);
    endcase
    #1; // settle
  endtask

  // Task to check master0 output mux
  task check_master0_mux(input [7:0] exp_addr, input [7:0] exp_data, input exp_stb, input exp_we);
    if (addr_o !== exp_addr)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o mismatch: expected %0h, got %0h", exp_addr, addr_o); end
    if (data_o !== exp_data)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] data_o mismatch: expected %0h, got %0h", exp_data, data_o); end
    if (stb_o !== exp_stb)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o mismatch: expected %0b, got %0b", exp_stb, stb_o); end
    if (we_o !== exp_we)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o mismatch: expected %0b, got %0b", exp_we, we_o); end
  endtask

  // Test scenarios
  initial begin
    // Scenario: mux_selects_master0
    apply_reset();
    // Set master0 request with distinct values
    addr0_i = 8'hA5; data0_i = 8'h5A; stb0_i = 0; we0_i = 0;
    req0 = 1;
    @(posedge clk); #1;
    wait_for_grant(2'b00);
    check_master0_mux(8'hA5, 8'h5A, 0, 0);
    // Release request
    req0 = 0;
    @(posedge clk); #1;

    // Scenario: mux_selects_master0_with_strobe
    apply_reset();
    addr0_i = 8'h33; data0_i = 8'hCC; stb0_i = 1; we0_i = 0;
    req0 = 1;
    @(posedge clk); #1;
    wait_for_grant(2'b00);
    check_master0_mux(8'h33, 8'hCC, 1, 0);
    req0 = 0;
    @(posedge clk); #1;

    // Scenario: mux_selects_master0_write
    apply_reset();
    addr0_i = 8'h12; data0_i = 8'h34; stb0_i = 1; we0_i = 1;
    req0 = 1;
    @(posedge clk); #1;
    wait_for_grant(2'b00);
    check_master0_mux(8'h12, 8'h34, 1, 1);
    req0 = 0;
    @(posedge clk); #1;

    // Scenario: distinct_master_data
    // Verify that when master0 is granted, its data is forwarded even if other masters have different data
    apply_reset();
    addr0_i = 8'h01; data0_i = 8'h02; stb0_i = 0; we0_i = 0;
    addr1_i = 8'hFF; data1_i = 8'hEE; stb1_i = 1; we1_i = 1;
    addr2_i = 8'h11; data2_i = 8'h22; stb2_i = 1; we2_i = 1;
    req0 = 1; req1 = 1; req2 = 1;
    @(posedge clk); #1;
    wait_for_grant(2'b00);
    check_master0_mux(8'h01, 8'h02, 0, 0);
    // Ensure only gnt0 is asserted
    if (gnt1 !== 0 || gnt2 !== 0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] Multiple grants asserted when master0 should be selected"); end
    req0 = 0; req1 = 0; req2 = 0;
    @(posedge clk); #1;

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
    .addr0_i(addr0_i), .data0_i(data0_i), .stb0_i(stb0_i), .we0_i(we0_i), .req0(req0), .gnt0(gnt0),
    .addr1_i(addr1_i), .data1_i(data1_i), .stb1_i(stb1_i), .we1_i(we1_i), .req1(req1), .gnt1(gnt1),
    .addr2_i(addr2_i), .data2_i(data2_i), .stb2_i(stb2_i), .we2_i(we2_i), .req2(req2), .gnt2(gnt2),
    .addr_o(addr_o), .data_o(data_o), .stb_o(stb_o), .we_o(we_o)
  );
  
  // Clock generation
  initial clk = 0;
  always #5 clk = ~clk;
  
  // Test task to check master1 output mux
  task check_master1_output;
    input [7:0] expected_addr;
    input [7:0] expected_data;
    input expected_stb;
    input expected_we;
    input [31:0] test_id;
    begin
      @(posedge clk);
      #1; // Sample after clock edge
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
  
  // Task to reset DUT
  task reset_dut;
    begin
      rst = 1;
      req0 = 0; req1 = 0; req2 = 0;
      addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0;
      addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0;
      addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0;
      @(posedge clk);
      #1;
      rst = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Task to grant master1 and check output
  task test_master1_grant;
    input [7:0] test_addr;
    input [7:0] test_data;
    input test_stb;
    input test_we;
    input [31:0] test_id;
    begin
      // Setup master1 inputs
      addr1_i = test_addr;
      data1_i = test_data;
      stb1_i = test_stb;
      we1_i = test_we;
      
      // Request bus access
      req1 = 1;
      @(posedge clk);
      #1;
      
      // Check grant and output
      if (gnt1 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test %0d: gnt1 not asserted", test_id); end
      if (gnt0 !== 1'b0 || gnt2 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test %0d: Other grants asserted", test_id); end
      
      check_master1_output(test_addr, test_data, test_stb, test_we, test_id);
      
      // Release request
      req1 = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize all signals
    clk = 0;
    rst = 0;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0;
    
    // Reset DUT
    reset_dut();
    
    // Test 1: mux_selects_master1 - Basic address/data forwarding
    test_master1_grant(8'hA5, 8'h5A, 1'b0, 1'b0, 1);
    
    // Test 2: mux_selects_master1_with_strobe - Strobe signal forwarding
    test_master1_grant(8'h3C, 8'hC3, 1'b1, 1'b0, 2);
    
    // Test 3: mux_selects_master1_write - Write enable forwarding
    test_master1_grant(8'hF0, 8'h0F, 1'b1, 1'b1, 3);
    
    // Test 4: distinct_master_data - Verify master1 data is distinct from others
    begin
      // Setup all masters with different data
      addr0_i = 8'h11; data0_i = 8'hAA; stb0_i = 0; we0_i = 0;
      addr1_i = 8'h22; data1_i = 8'hBB; stb1_i = 0; we1_i = 0;
      addr2_i = 8'h33; data2_i = 8'hCC; stb2_i = 0; we2_i = 0;
      
      // Request from master1 only
      req1 = 1;
      @(posedge clk);
      #1;
      
      // Check that master1's data is forwarded, not others
      if (gnt1 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 4: gnt1 not asserted"); end
      if (addr_o !== 8'h22)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 4: addr_o mismatch. Expected 22, got %h", addr_o); end
      if (data_o !== 8'hBB)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 4: data_o mismatch. Expected BB, got %h", data_o); end
      if (stb_o !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 4: stb_o mismatch"); end
      if (we_o !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 4: we_o mismatch"); end
      
      // Release request
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 5: Verify master1 output persists while request held
    begin
      addr1_i = 8'h77; data1_i = 8'h88; stb1_i = 1; we1_i = 1;
      req1 = 1;
      @(posedge clk);
      #1;
      
      // Check output after first cycle
      check_master1_output(8'h77, 8'h88, 1'b1, 1'b1, 5);
      
      // Hold request for another cycle
      @(posedge clk);
      #1;
      
      // Check output still correct
      check_master1_output(8'h77, 8'h88, 1'b1, 1'b1, 5);
      
      // Release request
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 6: Verify master1 output after other masters request
    begin
      // Setup master1 with specific values
      addr1_i = 8'h99; data1_i = 8'h66; stb1_i = 1; we1_i = 0;
      
      // Request from all masters, master1 should win (priority)
      req0 = 0; req1 = 1; req2 = 0;
      @(posedge clk);
      #1;
      
      // Check master1 granted and output correct
      if (gnt1 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 6: gnt1 not asserted"); end
      check_master1_output(8'h99, 8'h66, 1'b1, 1'b0, 6);
      
      // Release request
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 7: Verify master1 output after master0 and master2 requests
    begin
      // Setup master1 with specific values
      addr1_i = 8'h12; data1_i = 8'h34; stb1_i = 0; we1_i = 1;
      
      // Request from master1 and master2 (master1 has higher priority)
      req0 = 0; req1 = 1; req2 = 1;
      @(posedge clk);
      #1;
      
      // Check master1 granted and output correct
      if (gnt1 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 7: gnt1 not asserted"); end
      check_master1_output(8'h12, 8'h34, 1'b0, 1'b1, 7);
      
      // Release request
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 8: Verify master1 output after master0 request (master0 has higher priority)
    begin
      // Setup master1 with specific values
      addr1_i = 8'hAB; data1_i = 8'hCD; stb1_i = 1; we1_i = 1;
      
      // Request from master0 and master1 (master0 should win)
      req0 = 1; req1 = 1; req2 = 0;
      @(posedge clk);
      #1;
      
      // Check master0 granted, not master1
      if (gnt0 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 8: gnt0 not asserted"); end
      if (gnt1 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 8: gnt1 should not be asserted"); end
      
      // Release master0 request
      req0 = 0;
      @(posedge clk);
      #1;
      
      // Now master1 should get grant
      if (gnt1 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 8: gnt1 not asserted after master0 release"); end
      check_master1_output(8'hAB, 8'hCD, 1'b1, 1'b1, 8);
      
      // Release request
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 9: Verify master1 output after reset
    begin
      // Setup master1 with specific values
      addr1_i = 8'h55; data1_i = 8'hAA; stb1_i = 1; we1_i = 1;
      
      // Request from master1
      req1 = 1;
      @(posedge clk);
      #1;
      
      // Check master1 granted
      if (gnt1 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 9: gnt1 not asserted"); end
      check_master1_output(8'h55, 8'hAA, 1'b1, 1'b1, 9);
      
      // Apply reset
      rst = 1;
      @(posedge clk);
      #1;
      
      // Check grants deasserted
      if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 9: Grants not deasserted after reset"); end
      
      // Release reset
      rst = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 10: Verify master1 output with all signals high
    begin
      addr1_i = 8'hFF; data1_i = 8'hFF; stb1_i = 1; we1_i = 1;
      req1 = 1;
      @(posedge clk);
      #1;
      
      check_master1_output(8'hFF, 8'hFF, 1'b1, 1'b1, 10);
      
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 11: Verify master1 output with all signals low
    begin
      addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0;
      req1 = 1;
      @(posedge clk);
      #1;
      
      check_master1_output(8'h00, 8'h00, 1'b0, 1'b0, 11);
      
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 12: Verify master1 output with random values
    begin
      addr1_i = 8'h4D; data1_i = 8'hB2; stb1_i = 1; we1_i = 0;
      req1 = 1;
      @(posedge clk);
      #1;
      
      check_master1_output(8'h4D, 8'hB2, 1'b1, 1'b0, 12);
      
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 13: Verify master1 output with alternating values
    begin
      // First grant
      addr1_i = 8'h01; data1_i = 8'h02; stb1_i = 0; we1_i = 1;
      req1 = 1;
      @(posedge clk);
      #1;
      check_master1_output(8'h01, 8'h02, 1'b0, 1'b1, 13);
      
      // Change inputs while still granted
      addr1_i = 8'h03; data1_i = 8'h04; stb1_i = 1; we1_i = 0;
      @(posedge clk);
      #1;
      check_master1_output(8'h03, 8'h04, 1'b1, 1'b0, 13);
      
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 14: Verify master1 output after master2 grant
    begin
      // First grant master2
      addr2_i = 8'h10; data2_i = 8'h20; stb2_i = 1; we2_i = 1;
      req2 = 1;
      @(posedge clk);
      #1;
      
      if (gnt2 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 14: gnt2 not asserted"); end
      
      // Release master2
      req2 = 0;
      @(posedge clk);
      #1;
      
      // Now request master1
      addr1_i = 8'h30; data1_i = 8'h40; stb1_i = 0; we1_i = 0;
      req1 = 1;
      @(posedge clk);
      #1;
      
      check_master1_output(8'h30, 8'h40, 1'b0, 1'b0, 14);
      
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 15: Verify master1 output with multiple cycles of grant
    begin
      addr1_i = 8'hAA; data1_i = 8'h55; stb1_i = 1; we1_i = 1;
      req1 = 1;
      
      // Hold grant for 3 cycles
      repeat (3) begin
        @(posedge clk);
        #1;
        check_master1_output(8'hAA, 8'h55, 1'b1, 1'b1, 15);
      end
      
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // All tests passed
    $display("PASS: [REQ_OUTPUT_MUX_MASTER1]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER2 =====
module tb_REQ_OUTPUT_MUX_MASTER2;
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
  
  // Test task to check master2 mux output
  task check_master2_mux;
    input [7:0] expected_addr;
    input [7:0] expected_data;
    input expected_stb;
    input expected_we;
    input [7:0] test_addr;
    input [7:0] test_data;
    input test_stb;
    input test_we;
    input string test_name;
    begin
      // Set master2 inputs
      addr2_i = test_addr;
      data2_i = test_data;
      stb2_i = test_stb;
      we2_i = test_we;
      
      // Wait for outputs to settle
      @(posedge clk);
      #1;
      
      // Check outputs
      if (addr_o !== expected_addr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: addr_o mismatch. Expected %0h, got %0h", test_name, expected_addr, addr_o); end
      if (data_o !== expected_data)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: data_o mismatch. Expected %0h, got %0h", test_name, expected_data, data_o); end
      if (stb_o !== expected_stb)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: stb_o mismatch. Expected %0b, got %0b", test_name, expected_stb, stb_o); end
      if (we_o !== expected_we)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: we_o mismatch. Expected %0b, got %0b", test_name, expected_we, we_o); end
    end
  endtask
  
  // Test sequence
  initial begin
    // Initialize inputs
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
    
    // Test 1: mux_selects_master2 - basic address/data forwarding
    // Only master2 requests, so it should get grant
    req2 = 1;
    addr2_i = 8'hA5;
    data2_i = 8'h5A;
    stb2_i = 0;
    we2_i = 0;
    @(posedge clk);
    #1;
    
    // Check grant and mux output
    if (gnt2 !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] mux_selects_master2: gnt2 not asserted"); end
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] mux_selects_master2: other grants asserted"); end
    
    check_master2_mux(8'hA5, 8'h5A, 0, 0, 8'hA5, 8'h5A, 0, 0, "mux_selects_master2");
    
    // Test 2: mux_selects_master2_with_strobe - strobe forwarding
    stb2_i = 1;
    @(posedge clk);
    #1;
    check_master2_mux(8'hA5, 8'h5A, 1, 0, 8'hA5, 8'h5A, 1, 0, "mux_selects_master2_with_strobe");
    
    // Test 3: mux_selects_master2_write - write enable forwarding
    we2_i = 1;
    @(posedge clk);
    #1;
    check_master2_mux(8'hA5, 8'h5A, 1, 1, 8'hA5, 8'h5A, 1, 1, "mux_selects_master2_write");
    
    // Test 4: distinct_master_data - verify master2 data is distinct from others
    // Change master0 and master1 data to different values
    addr0_i = 8'h11;
    data0_i = 8'h22;
    stb0_i = 1;
    we0_i = 1;
    addr1_i = 8'h33;
    data1_i = 8'h44;
    stb1_i = 1;
    we1_i = 1;
    
    // Keep master2 active with different values
    addr2_i = 8'h77;
    data2_i = 8'h88;
    stb2_i = 1;
    we2_i = 1;
    
    @(posedge clk);
    #1;
    
    // Verify master2's distinct values are forwarded
    check_master2_mux(8'h77, 8'h88, 1, 1, 8'h77, 8'h88, 1, 1, "distinct_master_data");
    
    // Verify master0 and master1 values are NOT forwarded
    if (addr_o === 8'h11 || addr_o === 8'h33)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] distinct_master_data: wrong address forwarded"); end
    if (data_o === 8'h22 || data_o === 8'h44)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] distinct_master_data: wrong data forwarded"); end
    
    // Test with different data values while master2 still granted
    addr2_i = 8'hC3;
    data2_i = 8'h3C;
    stb2_i = 0;
    we2_i = 0;
    @(posedge clk);
    #1;
    check_master2_mux(8'hC3, 8'h3C, 0, 0, 8'hC3, 8'h3C, 0, 0, "distinct_master_data_update");
    
    // Complete the transaction
    req2 = 0;
    @(posedge clk);
    #1;
    
    // Verify grant deasserted
    if (gnt2 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] grant not deasserted after request removal"); end
    
    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    begin __req_done = 1'b1; wait (!__req_done); end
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
