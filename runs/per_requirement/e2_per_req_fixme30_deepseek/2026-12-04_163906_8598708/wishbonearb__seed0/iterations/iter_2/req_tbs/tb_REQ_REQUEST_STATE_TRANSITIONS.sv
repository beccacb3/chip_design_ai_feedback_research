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
  
  // Helper task to wait for a clock edge and sample after settling
  task wait_clk;
    @(posedge clk);
    #1;
  endtask
  
  // Task to check grant signals
  task check_grant(input logic exp_gnt0, exp_gnt1, exp_gnt2, input string msg);
    if (gnt0 !== exp_gnt0 || gnt1 !== exp_gnt1 || gnt2 !== exp_gnt2) begin
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s. Expected gnt0=%0d gnt1=%0d gnt2=%0d, got gnt0=%0d gnt1=%0d gnt2=%0d", 
             msg, exp_gnt0, exp_gnt1, exp_gnt2, gnt0, gnt1, gnt2);
    end
  endtask
  
  // Task to check no grant is active
  task check_no_grant(input string msg);
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s. Expected no grant, got gnt0=%0d gnt1=%0d gnt2=%0d", 
             msg, gnt0, gnt1, gnt2);
    end
  endtask
  
  // Task to reset the DUT and ensure it's in REQ_0 state
  task reset_dut;
    rst = 1;
    wait_clk;
    rst = 0;
    // Wait two clock edges to ensure state machine is in REQ_0
    wait_clk;
    wait_clk;
    // Verify no grants are active after reset
    check_no_grant("After reset, no grant should be active");
  endtask
  
  // Test control
  initial begin
    // Initialize inputs
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0; req0 = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0; req2 = 0;
    
    // Reset and initialize DUT
    reset_dut;
    
    // Test 1: req0_active_in_req0
    $display("Test: req0_active_in_req0");
    req0 = 1;
    wait_clk;
    check_grant(1, 0, 0, "req0 active in REQ_0 should grant master 0");
    // Release request and wait for state transition
    req0 = 0;
    wait_clk;
    wait_clk; // Wait for transition back to request state
    check_no_grant("After releasing req0, no grant should be active");
    
    // Test 2: req0_inactive_in_req0
    $display("Test: req0_inactive_in_req0");
    // Should move to REQ_1
    req1 = 1;
    wait_clk;
    check_grant(0, 1, 0, "req0 inactive in REQ_0 should move to REQ_1 and grant master 1");
    req1 = 0;
    wait_clk;
    wait_clk;
    check_no_grant("After releasing req1, no grant should be active");
    
    // Test 3: req1_active_in_req1
    $display("Test: req1_active_in_req1");
    // Move to REQ_1 state (req0 inactive, req1 active)
    req1 = 1;
    wait_clk;
    check_grant(0, 1, 0, "req1 active in REQ_1 should grant master 1");
    req1 = 0;
    wait_clk;
    wait_clk;
    check_no_grant("After releasing req1, no grant should be active");
    
    // Test 4: req1_inactive_in_req1
    $display("Test: req1_inactive_in_req1");
    // Move to REQ_1 state (req0 inactive, req1 inactive, req2 active)
    req2 = 1;
    wait_clk;
    check_grant(0, 0, 1, "req1 inactive in REQ_1 should move to REQ_2 and grant master 2");
    req2 = 0;
    wait_clk;
    wait_clk;
    check_no_grant("After releasing req2, no grant should be active");
    
    // Test 5: req2_active_in_req2
    $display("Test: req2_active_in_req2");
    // Move to REQ_2 state (req0, req1 inactive, req2 active)
    req2 = 1;
    wait_clk;
    check_grant(0, 0, 1, "req2 active in REQ_2 should grant master 2");
    req2 = 0;
    wait_clk;
    wait_clk;
    check_no_grant("After releasing req2, no grant should be active");
    
    // Test 6: req2_inactive_in_req2
    $display("Test: req2_inactive_in_req2");
    // Move to REQ_2 state (all requests inactive)
    // Should cycle back to REQ_0
    wait_clk;
    check_no_grant("req2 inactive in REQ_2 should move to REQ_0 with no grant");
    
    // Test 7: all_masters_requesting
    $display("Test: all_masters_requesting");
    req0 = 1; req1 = 1; req2 = 1;
    wait_clk;
    check_grant(1, 0, 0, "All masters requesting, master 0 should get grant (highest priority)");
    // Release req0, master 1 should get grant
    req0 = 0;
    wait_clk;
    check_grant(0, 1, 0, "After releasing req0, master 1 should get grant");
    // Release req1, master 2 should get grant
    req1 = 0;
    wait_clk;
    check_grant(0, 0, 1, "After releasing req1, master 2 should get grant");
    // Release all
    req2 = 0;
    wait_clk;
    wait_clk;
    check_no_grant("After releasing all requests, no grant should be active");
    
    // Test 8: no_master_requesting
    $display("Test: no_master_requesting");
    // Cycle through all request states with no requests
    repeat(3) begin
      wait_clk;
      check_no_grant("No master requesting, no grant should be active");
    end
    
    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
    $finish;
  end
  
endmodule
