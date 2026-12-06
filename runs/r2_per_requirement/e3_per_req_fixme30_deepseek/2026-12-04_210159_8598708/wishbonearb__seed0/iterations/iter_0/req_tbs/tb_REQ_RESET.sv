`timescale 1ns/1ps

module tb_REQ_RESET;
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
  
  // Task to apply reset
  task apply_reset();
    rst = 1;
    @(negedge clk);
    @(negedge clk);
    rst = 0;
    @(negedge clk);
  endtask
  
  // Task to check reset state
  task check_reset_state(input string scenario);
    // Check all grants deasserted
    if (gnt0 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt0 not deasserted after reset", scenario);
    if (gnt1 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt1 not deasserted after reset", scenario);
    if (gnt2 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt2 not deasserted after reset", scenario);
    
    // Check mux selector reset to master 0 (addr_o should reflect master 0 inputs)
    // Since no master is granted, outputs should be from master 0 (default)
    if (addr_o !== addr0_i) $fatal(1, "FAIL: [REQ_RESET] %s: addr_o not from master 0 after reset", scenario);
    if (data_o !== data0_i) $fatal(1, "FAIL: [REQ_RESET] %s: data_o not from master 0 after reset", scenario);
    if (stb_o !== stb0_i) $fatal(1, "FAIL: [REQ_RESET] %s: stb_o not from master 0 after reset", scenario);
    if (we_o !== we0_i) $fatal(1, "FAIL: [REQ_RESET] %s: we_o not from master 0 after reset", scenario);
    
    // Check REQ_0 state by verifying that master 0 request gets granted
    // This confirms we're in REQ_0 state
    req0 = 1;
    @(negedge clk);
    @(negedge clk);
    if (gnt0 !== 1) $fatal(1, "FAIL: [REQ_RESET] %s: Not in REQ_0 state after reset (master 0 not granted)", scenario);
    if (gnt1 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt1 asserted while in REQ_0 state", scenario);
    if (gnt2 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s: gnt2 asserted while in REQ_0 state", scenario);
    req0 = 0;
    @(negedge clk);
    @(negedge clk);
  endtask
  
  // Test scenarios
  initial begin
    // Initialize inputs
    addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1; we0_i = 1; req0 = 0;
    addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1; we1_i = 1; req1 = 0;
    addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1; we2_i = 1; req2 = 0;
    
    // Wait for initial reset
    rst = 1;
    repeat(2) @(negedge clk);
    rst = 0;
    @(negedge clk);
    
    // Scenario 1: reset_active - basic reset check
    begin
      // Apply reset
      rst = 1;
      repeat(2) @(negedge clk);
      rst = 0;
      @(negedge clk);
      check_reset_state("reset_active");
    end
    
    // Scenario 2: reset_active_with_master0_request
    begin
      // Set master 0 request before reset
      req0 = 1;
      @(negedge clk);
      // Apply reset
      rst = 1;
      repeat(2) @(negedge clk);
      rst = 0;
      @(negedge clk);
      check_reset_state("reset_active_with_master0_request");
      req0 = 0;
    end
    
    // Scenario 3: reset_active_with_master1_request
    begin
      // Set master 1 request before reset
      req1 = 1;
      @(negedge clk);
      // Apply reset
      rst = 1;
      repeat(2) @(negedge clk);
      rst = 0;
      @(negedge clk);
      check_reset_state("reset_active_with_master1_request");
      req1 = 0;
    end
    
    // Scenario 4: reset_active_with_master2_request
    begin
      // Set master 2 request before reset
      req2 = 1;
      @(negedge clk);
      // Apply reset
      rst = 1;
      repeat(2) @(negedge clk);
      rst = 0;
      @(negedge clk);
      check_reset_state("reset_active_with_master2_request");
      req2 = 0;
    end
    
    // All tests passed
    $display("PASS: [REQ_RESET]");
    $finish;
  end
  
endmodule
