`timescale 1ns/1ps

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
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 not granted after request");
    if (gnt0 !== 1'b0 || gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Other grants asserted during master 1 grant");
    
    // Check mux selection
    if (addr_o !== 8'hA5) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address not selected from master 1");
    if (data_o !== 8'h5A) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Data not selected from master 1");
    if (stb_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Strobe not selected from master 1");
    if (we_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Write enable not selected from master 1");
    
    // Test 2: grant_retention_under_contention - Master 1 holds grant while req1 asserted
    // Assert other requests while master 1 has grant
    req0 = 1;
    req2 = 1;
    
    // Wait a few cycles
    repeat (3) @(posedge clk);
    #1;
    
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 lost grant under contention");
    if (gnt0 !== 1'b0 || gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Other grants asserted during master 1 retention");
    
    // Check outputs still from master 1
    if (addr_o !== 8'hA5) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address changed during grant retention");
    if (data_o !== 8'h5A) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Data changed during grant retention");
    if (stb_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Strobe changed during grant retention");
    if (we_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Write enable changed during grant retention");
    
    // Test 3: master1_granted_with_request - Verify grant held while req1 stays high
    // Change master 1 inputs while grant held
    addr1_i = 8'hC3;
    data1_i = 8'h3C;
    stb1_i = 0;
    we1_i = 0;
    
    @(posedge clk);
    #1;
    
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 grant not held with request");
    if (addr_o !== 8'hC3) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address not updated from master 1");
    if (data_o !== 8'h3C) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Data not updated from master 1");
    if (stb_o !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Strobe not updated from master 1");
    if (we_o !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Write enable not updated from master 1");
    
    // Test 4: master1_granted_request_released - Grant deasserts when req1 deasserts
    // Deassert req1
    req1 = 0;
    
    @(posedge clk);
    #1;
    
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 grant not deasserted after request release");
    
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
    
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 2 not granted after master 1 release");
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 grant still asserted after transition");
    if (addr_o !== 8'h77) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address not from master 2 after transition");
    if (data_o !== 8'h88) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Data not from master 2 after transition");
    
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
    
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 cannot reacquire grant");
    if (addr_o !== 8'h11) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address not from master 1 on reacquisition");
    if (data_o !== 8'h22) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Data not from master 1 on reacquisition");
    
    // Release and finish
    req1 = 0;
    @(posedge clk);
    #1;
    
    $display("PASS: [REQ_GRANT_MASTER1]");
    $finish;
  end
  
endmodule
