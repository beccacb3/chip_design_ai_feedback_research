`timescale 1ns/1ps

module tb_REQ_GRANT_MASTER0;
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
    
    // Test 1: grant_acquisition - Master 0 requests and gets grant
    req0 = 1;
    addr0_i = 8'hA5;
    data0_i = 8'h5A;
    stb0_i = 1;
    we0_i = 1;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 not granted after request");
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Other grants asserted");
    if (addr_o !== 8'hA5) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Address not forwarded from master 0");
    if (data_o !== 8'h5A) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Data not forwarded from master 0");
    if (stb_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Strobe not forwarded from master 0");
    if (we_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Write enable not forwarded from master 0");
    
    // Test 2: grant_retention_under_contention - Master 0 holds grant while req0 asserted, even with other requests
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
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 lost grant under contention");
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Other grants asserted during contention");
    if (addr_o !== 8'hA5) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Address changed during contention");
    if (data_o !== 8'h5A) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Data changed during contention");
    if (stb_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Strobe changed during contention");
    if (we_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Write enable changed during contention");
    
    // Test 3: master0_granted_with_request - Verify grant held for multiple cycles
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 grant not held");
    if (addr_o !== 8'hA5) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Address not stable during grant");
    if (data_o !== 8'h5A) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Data not stable during grant");
    
    // Test 4: master0_granted_request_released - Master 0 releases request, grant deasserts
    req0 = 0;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant not deasserted after request release");
    
    // Test 5: grant_release - Verify transition to REQ_1 state
    // After master 0 releases, arbiter should check master 1
    // Since req1 is still high, master 1 should get grant
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Did not transition to master 1 after master 0 release");
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 grant still asserted");
    if (addr_o !== 8'h11) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Address not switched to master 1");
    if (data_o !== 8'h22) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Data not switched to master 1");
    if (stb_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Strobe not switched to master 1");
    if (we_o !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Write enable not switched to master 1");
    
    // Cleanup
    req1 = 0;
    req2 = 0;
    @(posedge clk);
    #1;
    
    $display("PASS: [REQ_GRANT_MASTER0]");
    $finish;
  end
  
endmodule
