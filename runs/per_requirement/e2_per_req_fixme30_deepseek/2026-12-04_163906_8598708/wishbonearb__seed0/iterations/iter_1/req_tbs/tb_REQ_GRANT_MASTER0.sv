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
  
  // Task to apply stimulus and wait for clock edge
  task apply_stimulus_and_wait;
    input logic [7:0] addr;
    input logic [7:0] data;
    input logic stb;
    input logic we;
    input logic req;
    begin
      addr0_i = addr;
      data0_i = data;
      stb0_i = stb;
      we0_i = we;
      req0 = req;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Task to check master 0 grant and outputs
  task check_master0_grant;
    input logic [7:0] expected_addr;
    input logic [7:0] expected_data;
    input logic expected_stb;
    input logic expected_we;
    begin
      if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 not granted");
      if (gnt1 !== 1'b0 || gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Other grants asserted");
      if (addr_o !== expected_addr) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Address mismatch");
      if (data_o !== expected_data) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Data mismatch");
      if (stb_o !== expected_stb) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Strobe mismatch");
      if (we_o !== expected_we) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Write enable mismatch");
    end
  endtask
  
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
    
    // Reset sequence - hold reset for multiple cycles
    repeat (3) @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
    
    // Verify reset state
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grants not deasserted after reset");
    
    // Test 1: grant_acquisition - Master 0 requests and gets grant
    // Apply stimulus on negedge to avoid race with DUT sampling
    @(negedge clk);
    req0 = 1;
    addr0_i = 8'hA5;
    data0_i = 8'h5A;
    stb0_i = 1;
    we0_i = 1;
    
    // Wait for state machine to transition to GNT_0 (needs 2 clock edges)
    @(posedge clk);
    @(posedge clk);
    #1;
    
    check_master0_grant(8'hA5, 8'h5A, 1'b1, 1'b1);
    
    // Test 2: grant_retention_under_contention - Master 0 holds grant while req0 asserted
    @(negedge clk);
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
    
    // Wait for clock edge and check grant is held
    @(posedge clk);
    #1;
    check_master0_grant(8'hA5, 8'h5A, 1'b1, 1'b1);
    
    // Test 3: master0_granted_with_request - Verify grant held for multiple cycles
    @(posedge clk);
    #1;
    check_master0_grant(8'hA5, 8'h5A, 1'b1, 1'b1);
    
    // Test 4: master0_granted_request_released - Master 0 releases request
    @(negedge clk);
    req0 = 0;
    
    // Wait for grant deassertion (needs 1 clock edge)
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
    @(negedge clk);
    req1 = 0;
    req2 = 0;
    @(posedge clk);
    #1;
    
    $display("PASS: [REQ_GRANT_MASTER0]");
    $finish;
  end
  
endmodule
