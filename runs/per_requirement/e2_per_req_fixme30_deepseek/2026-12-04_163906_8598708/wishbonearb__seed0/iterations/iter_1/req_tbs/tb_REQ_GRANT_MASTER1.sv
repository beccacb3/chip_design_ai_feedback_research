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
  
  // Testbench signals
  logic [7:0] expected_addr, expected_data;
  logic expected_stb, expected_we;
  
  // Task to apply reset
  task apply_reset();
    rst = 1;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 0; addr1_i = 0; addr2_i = 0;
    data0_i = 0; data1_i = 0; data2_i = 0;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
  endtask
  
  // Task to wait for master1 grant with timeout
  task wait_for_master1_grant();
    integer wait_count;
    wait_count = 0;
    while (gnt1 !== 1'b1) begin
      @(posedge clk);
      #1;
      wait_count = wait_count + 1;
      if (wait_count > 20) 
        $fatal(1, "FAIL: [REQ_GRANT_MASTER1] timeout waiting for gnt1");
    end
  endtask
  
  // Task to check master1 grant and outputs
  task check_master1_grant(
    input [7:0] exp_addr,
    input [7:0] exp_data,
    input exp_stb,
    input exp_we
  );
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 not asserted in GNT_1 state");
    if (gnt0 !== 1'b0 || gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] other grants asserted in GNT_1 state");
    if (addr_o !== exp_addr) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] addr_o mismatch: expected %0h, got %0h", exp_addr, addr_o);
    if (data_o !== exp_data) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] data_o mismatch: expected %0h, got %0h", exp_data, data_o);
    if (stb_o !== exp_stb) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] stb_o mismatch: expected %0b, got %0b", exp_stb, stb_o);
    if (we_o !== exp_we) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] we_o mismatch: expected %0b, got %0b", exp_we, we_o);
  endtask
  
  // Task to check no grant
  task check_no_grant();
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] unexpected grant asserted");
  endtask
  
  // Test 1: master1_granted_with_request
  task test_master1_granted_with_request();
    $display("  [TEST] master1_granted_with_request");
    apply_reset();
    
    // Setup master1 request with known values
    addr1_i = 8'hA5;
    data1_i = 8'h5A;
    stb1_i = 1'b1;
    we1_i = 1'b1;
    req1 = 1'b1;
    
    // Wait for grant (may take multiple cycles through REQ_0, REQ_1)
    wait_for_master1_grant();
    
    // Check grant and outputs
    check_master1_grant(8'hA5, 8'h5A, 1'b1, 1'b1);
  endtask
  
  // Test 2: master1_granted_request_released
  task test_master1_granted_request_released();
    $display("  [TEST] master1_granted_request_released");
    apply_reset();
    
    // Setup master1 request
    addr1_i = 8'h11;
    data1_i = 8'h22;
    stb1_i = 1'b0;
    we1_i = 1'b0;
    req1 = 1'b1;
    
    // Wait for grant
    wait_for_master1_grant();
    check_master1_grant(8'h11, 8'h22, 1'b0, 1'b0);
    
    // Release request
    req1 = 1'b0;
    @(posedge clk);
    #1;
    
    // Check grant deasserted
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 not deasserted after req1 release");
    check_no_grant();
  endtask
  
  // Test 3: grant_acquisition
  task test_grant_acquisition();
    $display("  [TEST] grant_acquisition");
    apply_reset();
    
    // Initially no requests
    check_no_grant();
    
    // Assert req1
    addr1_i = 8'h33;
    data1_i = 8'h44;
    stb1_i = 1'b1;
    we1_i = 1'b1;
    req1 = 1'b1;
    
    // Wait for grant acquisition
    wait_for_master1_grant();
    
    // Check grant acquired
    check_master1_grant(8'h33, 8'h44, 1'b1, 1'b1);
  endtask
  
  // Test 4: grant_retention_under_contention
  task test_grant_retention_under_contention();
    $display("  [TEST] grant_retention_under_contention");
    apply_reset();
    
    // Setup master1 request
    addr1_i = 8'h55;
    data1_i = 8'h66;
    stb1_i = 1'b1;
    we1_i = 1'b0;
    req1 = 1'b1;
    
    // Wait for grant
    wait_for_master1_grant();
    check_master1_grant(8'h55, 8'h66, 1'b1, 1'b0);
    
    // Assert higher priority requests while master1 holds grant
    req0 = 1'b1;
    addr0_i = 8'hFF;
    data0_i = 8'hEE;
    stb0_i = 1'b1;
    we0_i = 1'b1;
    
    // Wait multiple cycles
    repeat (3) @(posedge clk);
    #1;
    
    // Master1 should still hold grant
    check_master1_grant(8'h55, 8'h66, 1'b1, 1'b0);
    
    // Release master1 request
    req1 = 1'b0;
    @(posedge clk);
    #1;
    
    // Now master0 should get grant
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] master0 did not get grant after master1 release");
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 still asserted after release");
  endtask
  
  // Test 5: grant_release
  task test_grant_release();
    $display("  [TEST] grant_release");
    apply_reset();
    
    // Setup master1 request
    addr1_i = 8'h77;
    data1_i = 8'h88;
    stb1_i = 1'b1;
    we1_i = 1'b1;
    req1 = 1'b1;
    
    // Wait for grant
    wait_for_master1_grant();
    check_master1_grant(8'h77, 8'h88, 1'b1, 1'b1);
    
    // Release request
    req1 = 1'b0;
    @(posedge clk);
    #1;
    
    // Check grant released
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 not released after req1 deassertion");
    check_no_grant();
    
    // Check transition to REQ_2 by asserting req2
    addr2_i = 8'h99;
    data2_i = 8'hAA;
    stb2_i = 1'b1;
    we2_i = 1'b0;
    req2 = 1'b1;
    
    // Wait for master2 grant
    integer wait_count2;
    wait_count2 = 0;
    while (gnt2 !== 1'b1) begin
      @(posedge clk);
      #1;
      wait_count2 = wait_count2 + 1;
      if (wait_count2 > 20)
        $fatal(1, "FAIL: [REQ_GRANT_MASTER1] timeout waiting for gnt2");
    end
    
    // Master2 should get grant
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] did not transition to REQ_2 and grant master2");
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 still asserted after transition");
    if (addr_o !== 8'h99) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] addr_o not from master2 after transition");
    if (data_o !== 8'hAA) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] data_o not from master2 after transition");
    if (stb_o !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] stb_o not from master2 after transition");
    if (we_o !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] we_o not from master2 after transition");
  endtask
  
  // Main test sequence
  initial begin
    $display("Starting REQ_GRANT_MASTER1 tests");
    
    // Initialize all inputs
    rst = 0;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 0; addr1_i = 0; addr2_i = 0;
    data0_i = 0; data1_i = 0; data2_i = 0;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    
    // Run tests
    test_master1_granted_with_request();
    test_master1_granted_request_released();
    test_grant_acquisition();
    test_grant_retention_under_contention();
    test_grant_release();
    
    $display("PASS: [REQ_GRANT_MASTER1]");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Testbench timeout");
  end

endmodule
