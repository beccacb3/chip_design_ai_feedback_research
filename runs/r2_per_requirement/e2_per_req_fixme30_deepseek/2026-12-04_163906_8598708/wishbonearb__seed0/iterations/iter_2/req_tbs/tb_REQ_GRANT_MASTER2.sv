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
  
  // Helper task to wait for a number of clock edges
  task wait_clocks(input int n);
    repeat (n) @(posedge clk);
    #1;
  endtask
  
  // Helper task to wait for grant with timeout
  task wait_for_grant2(input int max_cycles);
    int cycle_count;
    cycle_count = 0;
    while (gnt2 !== 1'b1 && cycle_count < max_cycles) begin
      @(posedge clk);
      #1;
      cycle_count++;
    end
    if (gnt2 !== 1'b1) 
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 not granted within %0d cycles", max_cycles);
  endtask
  
  // Helper task to check master 2 grant and outputs
  task check_master2_grant(
    input [7:0] exp_addr,
    input [7:0] exp_data,
    input exp_stb,
    input exp_we
  );
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 not granted");
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Other grants asserted during master 2 grant");
    if (addr_o !== exp_addr) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Address mismatch");
    if (data_o !== exp_data) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Data mismatch");
    if (stb_o !== exp_stb) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Strobe mismatch");
    if (we_o !== exp_we) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Write enable mismatch");
  endtask
  
  // Helper task to check no grants
  task check_no_grants;
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Grants asserted with no requests");
  endtask
  
  // Helper task to wait for grant deassertion
  task wait_for_grant2_release(input int max_cycles);
    int cycle_count;
    cycle_count = 0;
    while (gnt2 !== 1'b0 && cycle_count < max_cycles) begin
      @(posedge clk);
      #1;
      cycle_count++;
    end
    if (gnt2 !== 1'b0) 
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 grant not released within %0d cycles", max_cycles);
  endtask
  
  initial begin
    // Initialize inputs
    rst = 1;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0; req0 = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0; req2 = 0;
    
    // Reset
    wait_clocks(1);
    rst = 0;
    wait_clocks(1);
    
    // Verify no grants after reset
    check_no_grants;
    
    // Test 1: grant_acquisition - Master 2 requests, should get grant
    req2 = 1;
    addr2_i = 8'hA5;
    data2_i = 8'h5A;
    stb2_i = 1;
    we2_i = 1;
    
    // Wait for arbiter to grant master 2 (with timeout)
    wait_for_grant2(10);
    check_master2_grant(8'hA5, 8'h5A, 1'b1, 1'b1);
    
    // Test 2: grant_retention_under_contention - Other masters request while master 2 holds
    req0 = 1;
    req1 = 1;
    addr0_i = 8'h11; data0_i = 8'h22; stb0_i = 1; we0_i = 0;
    addr1_i = 8'h33; data1_i = 8'h44; stb1_i = 1; we1_i = 0;
    
    // Wait a few cycles to ensure grant is held
    wait_clocks(3);
    check_master2_grant(8'hA5, 8'h5A, 1'b1, 1'b1);
    
    // Test 3: master2_granted_request_released - Master 2 releases request
    req2 = 0;
    wait_for_grant2_release(10);
    
    // Test 4: grant_release - After release, arbiter should go to REQ_0
    // Master 0 has highest priority, so if it requests, it should get grant
    // Wait for transition to REQ_0 and then grant to master 0
    wait_clocks(2);
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Arbiter did not transition to REQ_0 after master 2 release");
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 grant still asserted after transition");
    if (addr_o !== 8'h11) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Address not switched to master 0");
    if (data_o !== 8'h22) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Data not switched to master 0");
    if (stb_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Strobe not switched to master 0");
    if (we_o !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Write enable not switched to master 0");
    
    // Test 5: master2_granted_with_request - Verify master 2 can get grant again
    // Release master 0 first
    req0 = 0;
    wait_clocks(2);
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 0 grant not released");
    
    // Now request master 2
    req1 = 0;
    req2 = 1;
    addr2_i = 8'hC3;
    data2_i = 8'h3C;
    stb2_i = 1;
    we2_i = 1;
    
    // Wait for arbiter to grant master 2 (with timeout)
    wait_for_grant2(10);
    check_master2_grant(8'hC3, 8'h3C, 1'b1, 1'b1);
    
    // Test 6: grant_retention - Hold grant while req2 remains asserted
    wait_clocks(3);
    check_master2_grant(8'hC3, 8'h3C, 1'b1, 1'b1);
    
    // Test 7: grant_release - Release and verify transition to REQ_0
    req2 = 0;
    wait_for_grant2_release(10);
    
    // Verify no grants when no requests
    wait_clocks(2);
    check_no_grants;
    
    $display("PASS: [REQ_GRANT_MASTER2]");
    $finish;
  end
  
endmodule
