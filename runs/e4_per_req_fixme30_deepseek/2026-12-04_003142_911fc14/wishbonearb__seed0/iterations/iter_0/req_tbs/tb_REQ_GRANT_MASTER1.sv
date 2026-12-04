module tb_REQ_GRANT_MASTER1;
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
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 not granted when requested");
    if (gnt0 !== 1'b0 || gnt2 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Other masters granted simultaneously");
    
    // Check mux selection
    if (addr_o !== 8'hA5)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address not selected from master 1");
    if (data_o !== 8'h5A)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Data not selected from master 1");
    if (stb_o !== 1'b1)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Strobe not selected from master 1");
    if (we_o !== 1'b1)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Write enable not selected from master 1");
    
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
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 lost grant while req1 still asserted");
    if (gnt0 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 0 granted while master 1 holds bus");
    if (addr_o !== 8'hA5)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address changed while master 1 holds grant");
    
    // Test 3: master1_granted_with_request - Verify grant held for multiple cycles
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 grant not held");
    
    // Test 4: master1_granted_request_released - Master 1 releases request
    req1 = 0;
    req0 = 0;
    
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 grant not deasserted after request release");
    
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
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Arbiter did not transition to master 2 after master 1 release");
    if (gnt1 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 still granted after transition");
    if (addr_o !== 8'h33)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address not switched to master 2");
    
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
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 could not re-acquire grant");
    if (addr_o !== 8'h77)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address not updated for re-acquired grant");
    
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
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 not granted when only requester");
    if (stb_o !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Strobe not passed through correctly");
    if (we_o !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Write enable not passed through correctly");
    
    // Clean up
    req1 = 0;
    @(posedge clk);
    #1;
    
    $display("PASS: [REQ_GRANT_MASTER1]");
    $finish;
  end
  
  // Monitor for unexpected grant assertions
  always @(posedge clk) begin
    #1;
    if (gnt0 && gnt1)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Multiple grants asserted");
    if (gnt0 && gnt2)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Multiple grants asserted");
    if (gnt1 && gnt2)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Multiple grants asserted");
  end
  
endmodule
