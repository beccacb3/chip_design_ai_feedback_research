`timescale 1ns/1ps

module tb_REQ_REQUEST_STATE_TRANSITIONS;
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
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req0 active in REQ_0 should grant master 0");
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Only gnt0 should be asserted");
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
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req0 inactive in REQ_0 should move to REQ_1 and grant master 1");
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
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req1 active in REQ_1 should grant master 1");
    if (gnt0 !== 1'b0 || gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Only gnt1 should be asserted");
    req1 = 0;
    @(posedge clk);
    #1;
    
    // Test 4: req1_inactive_in_req1
    $display("Test: req1_inactive_in_req1");
    // Should move to REQ_2
    req2 = 1;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req1 inactive in REQ_1 should move to REQ_2 and grant master 2");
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
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req2 active in REQ_2 should grant master 2");
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Only gnt2 should be asserted");
    req2 = 0;
    @(posedge clk);
    #1;
    
    // Test 6: req2_inactive_in_req2
    $display("Test: req2_inactive_in_req2");
    // Should move to REQ_0
    req0 = 1;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req2 inactive in REQ_2 should move to REQ_0 and grant master 0");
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
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] All masters requesting, master 0 should get grant");
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Only gnt0 should be asserted when all request");
    // Release req0, master 1 should get grant
    req0 = 0;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] After master 0 releases, master 1 should get grant");
    // Release req1, master 2 should get grant
    req1 = 0;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] After master 1 releases, master 2 should get grant");
    // Release all
    req2 = 0;
    @(posedge clk);
    #1;
    
    // Test 8: no_master_requesting
    $display("Test: no_master_requesting");
    // Need to be in REQ_0 state. Currently after releasing req2, we should be in REQ_0
    // Verify no grants
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] No grants should be asserted when no requests");
    // Cycle through all request states with no requests
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] No grants should be asserted when no requests (cycle 1)");
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] No grants should be asserted when no requests (cycle 2)");
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] No grants should be asserted when no requests (cycle 3)");
    
    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
    $finish;
  end
  
endmodule
