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
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Only master 0 should be granted");
    // Release request
    req0 = 0;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Grant should deassert after request deassertion");
    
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
    // Need to get to REQ_1 state first
    // From REQ_0 with no requests, should go to REQ_1
    @(posedge clk);
    #1;
    req1 = 1;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req1 active in REQ_1 should grant master 1");
    req1 = 0;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Grant should deassert after req1 deassertion");
    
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
    // Need to get to REQ_2 state
    // From REQ_0 with no requests, should go to REQ_1, then REQ_2
    @(posedge clk);
    #1;
    @(posedge clk);
    #1;
    req2 = 1;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req2 active in REQ_2 should grant master 2");
    req2 = 0;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Grant should deassert after req2 deassertion");
    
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
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Master 0 should get priority when all request");
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Only master 0 should be granted");
    
    // Release master 0, master 1 should get grant
    req0 = 0;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Master 1 should get grant after master 0 releases");
    
    // Release master 1, master 2 should get grant
    req1 = 0;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Master 2 should get grant after master 1 releases");
    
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
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] No grants should be asserted when no requests");
    end
    
    // Verify round-robin continues
    // After cycling through REQ_0, REQ_1, REQ_2, should be back to REQ_0
    req0 = 1;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Should return to REQ_0 after cycling through all states");
    
    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
    $finish;
  end
  
endmodule
