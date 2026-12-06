`timescale 1ns/1ps

module tb_REQ_GRANT_MASTER2;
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
    .addr0_i(addr0_i), .data0_i(data0_i), .stb0_i(stb0_i), .we0_i(we0_i), .req0(req0), .gnt0(gnt0),
    .addr1_i(addr1_i), .data1_i(data1_i), .stb1_i(stb1_i), .we1_i(we1_i), .req1(req1), .gnt1(gnt1),
    .addr2_i(addr2_i), .data2_i(data2_i), .stb2_i(stb2_i), .we2_i(we2_i), .req2(req2), .gnt2(gnt2),
    .addr_o(addr_o), .data_o(data_o), .stb_o(stb_o), .we_o(we_o)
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
    
    // Test 1: grant_acquisition - Master 2 requests, should get grant
    req2 = 1;
    addr2_i = 8'hA5;
    data2_i = 8'h5A;
    stb2_i = 1;
    we2_i = 1;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 not granted when requested");
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Other grants asserted during master 2 grant");
    if (addr_o !== 8'hA5) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Address not selected from master 2");
    if (data_o !== 8'h5A) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Data not selected from master 2");
    if (stb_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Strobe not selected from master 2");
    if (we_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Write enable not selected from master 2");
    
    // Test 2: grant_retention_under_contention - Other masters request while master 2 holds
    req0 = 1;
    req1 = 1;
    addr0_i = 8'h11; data0_i = 8'h22; stb0_i = 1; we0_i = 0;
    addr1_i = 8'h33; data1_i = 8'h44; stb1_i = 1; we1_i = 0;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 lost grant under contention");
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Other master granted while master 2 holds");
    if (addr_o !== 8'hA5) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Address changed under contention");
    if (data_o !== 8'h5A) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Data changed under contention");
    if (stb_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Strobe changed under contention");
    if (we_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Write enable changed under contention");
    
    // Test 3: master2_granted_request_released - Master 2 releases request
    req2 = 0;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Grant not deasserted after request release");
    
    // Test 4: grant_release - After release, arbiter should go to REQ_0
    // Master 0 has highest priority, so if it requests, it should get grant
    req0 = 1;
    addr0_i = 8'h77;
    data0_i = 8'h88;
    stb0_i = 1;
    we0_i = 0;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Arbiter did not transition to REQ_0 after master 2 release");
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 grant still asserted after transition");
    if (addr_o !== 8'h77) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Address not switched to master 0");
    if (data_o !== 8'h88) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Data not switched to master 0");
    if (stb_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Strobe not switched to master 0");
    if (we_o !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Write enable not switched to master 0");
    
    // Test 5: master2_granted_with_request - Verify master 2 can get grant again
    req0 = 0;
    req1 = 0;
    req2 = 1;
    addr2_i = 8'hC3;
    data2_i = 8'h3C;
    stb2_i = 1;
    we2_i = 1;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 not granted on second request");
    if (addr_o !== 8'hC3) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Address not updated for second master 2 grant");
    if (data_o !== 8'h3C) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Data not updated for second master 2 grant");
    if (stb_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Strobe not updated for second master 2 grant");
    if (we_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Write enable not updated for second master 2 grant");
    
    // Release and verify transition
    req2 = 0;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Grant not released after second request deassertion");
    
    // Verify no grants when no requests
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Grants asserted with no requests");
    
    $display("PASS: [REQ_GRANT_MASTER2]");
    $finish;
  end
  
endmodule
