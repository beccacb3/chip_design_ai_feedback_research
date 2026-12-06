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
  
  // Task to wait for N clock edges
  task wait_clocks(input int n);
    repeat(n) @(posedge clk);
    #1;
  endtask
  
  // Task to check gnt0 is asserted
  task check_gnt0_asserted(input string test_name);
    if (gnt0 !== 1'b1)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt0 not asserted", test_name);
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: other grants asserted", test_name);
  endtask
  
  // Task to check gnt0 is deasserted
  task check_gnt0_deasserted(input string test_name);
    if (gnt0 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt0 still asserted", test_name);
  endtask
  
  // Task to check gnt1 is asserted
  task check_gnt1_asserted(input string test_name);
    if (gnt1 !== 1'b1)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt1 not asserted after master0 release", test_name);
    if (gnt0 !== 1'b0 || gnt2 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: other grants asserted", test_name);
  endtask
  
  // Task to check other grants are deasserted
  task check_other_grants_deasserted(input string test_name);
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: other grants should be deasserted", test_name);
  endtask
  
  // Task to check mux outputs for master0
  task check_mux_outputs(input string test_name);
    if (addr_o !== addr0_i)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: addr_o mismatch, expected %h got %h", test_name, addr0_i, addr_o);
    if (data_o !== data0_i)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: data_o mismatch, expected %h got %h", test_name, data0_i, data_o);
    if (stb_o !== stb0_i)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: stb_o mismatch, expected %b got %b", test_name, stb0_i, stb_o);
    if (we_o !== we0_i)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: we_o mismatch, expected %b got %b", test_name, we0_i, we_o);
  endtask
  
  // Task to check mux outputs for master1
  task check_mux_outputs_master1(input string test_name);
    if (addr_o !== addr1_i)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: addr_o mismatch for master1, expected %h got %h", test_name, addr1_i, addr_o);
    if (data_o !== data1_i)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: data_o mismatch for master1, expected %h got %h", test_name, data1_i, data_o);
    if (stb_o !== stb1_i)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: stb_o mismatch for master1, expected %b got %b", test_name, stb1_i, stb_o);
    if (we_o !== we1_i)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: we_o mismatch for master1, expected %b got %b", test_name, we1_i, we_o);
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
    
    // Reset
    wait_clocks(2);
    rst = 0;
    // Wait additional cycles to ensure DUT fully exits reset and reaches REQ_0
    wait_clocks(3);
    
    // Test 1: grant_acquisition - master0 gets grant when req0 asserted
    // Need 2 clock edges: one to sample request, one to transition to GNT_0
    req0 = 1;
    addr0_i = 8'hA5;
    data0_i = 8'h5A;
    stb0_i = 1;
    we0_i = 1;
    wait_clocks(2);
    check_gnt0_asserted("grant_acquisition");
    check_mux_outputs("grant_acquisition");
    
    // Test 2: grant_retention_under_contention - master0 holds grant even with other requests
    req1 = 1;
    req2 = 1;
    addr1_i = 8'h11;
    data1_i = 8'h22;
    stb1_i = 1;
    we1_i = 1;
    addr2_i = 8'h33;
    data2_i = 8'h44;
    stb2_i = 1;
    we2_i = 1;
    wait_clocks(1);
    check_gnt0_asserted("grant_retention_under_contention");
    check_mux_outputs("grant_retention_under_contention");
    check_other_grants_deasserted("grant_retention_under_contention");
    
    // Test 3: master0_granted_with_request - continue holding while req0 stays high
    repeat(3) begin
      wait_clocks(1);
      check_gnt0_asserted("master0_granted_with_request");
      check_mux_outputs("master0_granted_with_request");
    end
    
    // Test 4: master0_granted_request_released - grant deasserts when req0 goes low
    // Need 2 clock edges: one to sample deasserted request, one to transition to REQ_1
    req0 = 0;
    wait_clocks(2);
    check_gnt0_deasserted("master0_granted_request_released");
    
    // Test 5: grant_release - transitions to REQ_1 and grants master1 if requested
    // Since req1 is still high, master1 should get grant after 2 clock edges
    wait_clocks(2);
    check_gnt1_asserted("grant_release");
    check_mux_outputs_master1("grant_release");
    
    // Cleanup
    req1 = 0;
    req2 = 0;
    wait_clocks(2);
    
    $display("PASS: [REQ_GRANT_MASTER0]");
    $finish;
  end
  
endmodule
