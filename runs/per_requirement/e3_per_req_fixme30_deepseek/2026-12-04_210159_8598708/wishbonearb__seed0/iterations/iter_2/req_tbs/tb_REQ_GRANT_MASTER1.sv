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
  
  // Helper task to wait for clock edge and settle
  task wait_clk;
    @(posedge clk);
    #1;
  endtask
  
  // Helper task to wait for master 1 grant with timeout
  task wait_for_gnt1;
    input int max_cycles;
    int cycle_count;
    begin
      cycle_count = 0;
      while (gnt1 !== 1'b1 && cycle_count < max_cycles) begin
        wait_clk;
        cycle_count = cycle_count + 1;
      end
      if (gnt1 !== 1'b1)
        $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 not granted within %0d cycles", max_cycles);
    end
  endtask
  
  // Helper task to check master 1 grant and outputs
  task check_master1_grant;
    input [7:0] exp_addr;
    input [7:0] exp_data;
    input exp_stb;
    input exp_we;
    begin
      if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 not granted");
      if (gnt0 !== 1'b0 || gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Other grants asserted");
      if (addr_o !== exp_addr) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address mismatch");
      if (data_o !== exp_data) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Data mismatch");
      if (stb_o !== exp_stb) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Strobe mismatch");
      if (we_o !== exp_we) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Write enable mismatch");
    end
  endtask
  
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
    
    // Reset sequence
    wait_clk;
    rst = 0;
    
    // Wait multiple cycles to ensure arbiter is stable in REQ_0 state
    repeat (3) wait_clk;
    
    // Verify reset state: no grants asserted
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Grants not deasserted after reset");
    
    // Test 1: grant_acquisition - Master 1 gets grant when req1 asserted
    // Ensure no other requests are active
    req0 = 0;
    req2 = 0;
    
    // Assert req1 with master 1 data
    req1 = 1;
    addr1_i = 8'hA5;
    data1_i = 8'h5A;
    stb1_i = 1;
    we1_i = 1;
    
    // Wait for grant (may take up to 3 cycles: REQ_0 check, REQ_1 entry, GNT_1 entry)
    wait_for_gnt1(5);
    
    // Check master 1 granted with correct outputs
    check_master1_grant(8'hA5, 8'h5A, 1'b1, 1'b1);
    
    // Test 2: grant_retention_under_contention - Master 1 holds grant while req1 asserted
    // Assert other requests while master 1 has grant
    req0 = 1;
    req2 = 1;
    
    // Wait a few cycles
    repeat (3) wait_clk;
    
    // Check master 1 still holds grant with same outputs
    check_master1_grant(8'hA5, 8'h5A, 1'b1, 1'b1);
    
    // Test 3: master1_granted_with_request - Verify grant held while req1 stays high
    // Change master 1 inputs while grant held
    addr1_i = 8'hC3;
    data1_i = 8'h3C;
    stb1_i = 0;
    we1_i = 0;
    
    wait_clk;
    
    // Check master 1 still holds grant with updated outputs
    check_master1_grant(8'hC3, 8'h3C, 1'b0, 1'b0);
    
    // Test 4: master1_granted_request_released - Grant deasserts when req1 deasserts
    // Deassert req1
    req1 = 0;
    
    wait_clk;
    
    // Check grant deasserted
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 grant not deasserted after request release");
    
    // Test 5: grant_release - Verify transition to REQ_2 state
    // After master 1 releases, arbiter should check master 2
    // Assert req2 to verify transition
    req2 = 1;
    addr2_i = 8'h77;
    data2_i = 8'h88;
    stb2_i = 1;
    we2_i = 1;
    
    wait_clk;
    
    // Check master 2 granted
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 2 not granted after master 1 release");
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 grant still asserted after transition");
    if (addr_o !== 8'h77) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Address not from master 2 after transition");
    if (data_o !== 8'h88) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Data not from master 2 after transition");
    if (stb_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Strobe not from master 2 after transition");
    if (we_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Write enable not from master 2 after transition");
    
    // Clean up master 2
    req2 = 0;
    wait_clk;
    
    // Test 6: Reacquisition - Verify master 1 can get grant again
    // After master 2 releases, arbiter goes to REQ_0, then REQ_1
    // Clear other requests
    req0 = 0;
    
    // Assert req1 again
    req1 = 1;
    addr1_i = 8'h11;
    data1_i = 8'h22;
    stb1_i = 1;
    we1_i = 1;
    
    // Wait for arbiter to cycle through REQ_0 to REQ_1
    wait_for_gnt1(5);
    
    // Check master 1 reacquired grant
    check_master1_grant(8'h11, 8'h22, 1'b1, 1'b1);
    
    // Release and finish
    req1 = 0;
    wait_clk;
    
    // Final check: all grants deasserted
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Grants not deasserted at end of test");
    
    $display("PASS: [REQ_GRANT_MASTER1]");
    $finish;
  end
  
endmodule
