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
  
  // Task to wait for grant with timeout
  task wait_for_grant2(input int max_cycles);
    int cycle_count;
    cycle_count = 0;
    while (gnt2 !== 1'b1 && cycle_count < max_cycles) begin
      @(posedge clk);
      #1;
      cycle_count++;
    end
    if (gnt2 !== 1'b1)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 not asserted within %0d cycles", max_cycles);
  endtask
  
  // Task to wait for grant0 with timeout
  task wait_for_grant0(input int max_cycles);
    int cycle_count;
    cycle_count = 0;
    while (gnt0 !== 1'b1 && cycle_count < max_cycles) begin
      @(posedge clk);
      #1;
      cycle_count++;
    end
    if (gnt0 !== 1'b1)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt0 not asserted within %0d cycles", max_cycles);
  endtask
  
  // Task to check grant state
  task check_gnt2_state(input logic [7:0] exp_addr, input logic [7:0] exp_data,
                        input logic exp_stb, input logic exp_we);
    #1;
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 not asserted in GNT_2 state");
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] other grants asserted in GNT_2 state");
    if (addr_o !== exp_addr) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] addr_o mismatch: expected %0h, got %0h", exp_addr, addr_o);
    if (data_o !== exp_data) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] data_o mismatch: expected %0h, got %0h", exp_data, data_o);
    if (stb_o !== exp_stb) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] stb_o mismatch: expected %0b, got %0b", exp_stb, stb_o);
    if (we_o !== exp_we) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] we_o mismatch: expected %0b, got %0b", exp_we, we_o);
  endtask
  
  // Task to check no grant state
  task check_no_grant();
    #1;
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] unexpected grant asserted");
  endtask
  
  // Test 1: master2_granted_with_request
  task test_master2_granted_with_request();
    $display("  Running master2_granted_with_request");
    apply_reset();
    
    // Set master 2 request with data
    req2 = 1;
    addr2_i = 8'hA5;
    data2_i = 8'h5A;
    stb2_i = 1;
    we2_i = 1;
    
    // Wait for grant (up to 5 cycles for state machine traversal)
    wait_for_grant2(5);
    
    // Check grant state
    check_gnt2_state(8'hA5, 8'h5A, 1'b1, 1'b1);
    
    // Hold for multiple cycles
    repeat(3) begin
      @(posedge clk);
      check_gnt2_state(8'hA5, 8'h5A, 1'b1, 1'b1);
    end
    
    // Cleanup
    req2 = 0;
    @(posedge clk);
    #1;
  endtask
  
  // Test 2: master2_granted_request_released
  task test_master2_granted_request_released();
    $display("  Running master2_granted_request_released");
    apply_reset();
    
    // Set master 2 request
    req2 = 1;
    addr2_i = 8'h3C;
    data2_i = 8'hC3;
    stb2_i = 0;
    we2_i = 0;
    
    // Wait for grant
    wait_for_grant2(5);
    check_gnt2_state(8'h3C, 8'hC3, 1'b0, 1'b0);
    
    // Release request
    req2 = 0;
    @(posedge clk);
    #1;
    
    // Check grant deasserted
    check_no_grant();
    
    // Check transition to REQ_0 by checking master 0 can get grant
    // Allow multiple cycles for state machine to traverse from GNT_2 through REQ_1 to REQ_0
    req0 = 1;
    addr0_i = 8'h11;
    data0_i = 8'h22;
    stb0_i = 1;
    we0_i = 1;
    wait_for_grant0(5);
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 still asserted after release");
    
    // Cleanup
    req0 = 0;
    @(posedge clk);
    #1;
  endtask
  
  // Test 3: grant_acquisition
  task test_grant_acquisition();
    $display("  Running grant_acquisition");
    apply_reset();
    
    // All masters request simultaneously
    req0 = 1; req1 = 1; req2 = 1;
    addr0_i = 8'h01; data0_i = 8'h10;
    addr1_i = 8'h02; data1_i = 8'h20;
    addr2_i = 8'h03; data2_i = 8'h30;
    stb0_i = 1; stb1_i = 1; stb2_i = 1;
    we0_i = 1; we1_i = 1; we2_i = 1;
    
    // Master 0 should get grant first (highest priority)
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] master 0 did not get grant first");
    
    // Release master 0, master 1 should get grant
    req0 = 0;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] master 1 did not get grant after master 0 release");
    
    // Release master 1, master 2 should get grant
    req1 = 0;
    @(posedge clk);
    #1;
    check_gnt2_state(8'h03, 8'h30, 1'b1, 1'b1);
    
    // Cleanup
    req2 = 0;
    @(posedge clk);
    #1;
  endtask
  
  // Test 4: grant_retention_under_contention
  task test_grant_retention_under_contention();
    $display("  Running grant_retention_under_contention");
    apply_reset();
    
    // Get master 2 granted
    req2 = 1;
    addr2_i = 8'hDE;
    data2_i = 8'hED;
    stb2_i = 1;
    we2_i = 1;
    
    wait_for_grant2(5);
    check_gnt2_state(8'hDE, 8'hED, 1'b1, 1'b1);
    
    // Assert higher priority requests while master 2 holds grant
    req0 = 1; req1 = 1;
    addr0_i = 8'hAA; data0_i = 8'hBB;
    addr1_i = 8'hCC; data1_i = 8'hDD;
    stb0_i = 1; stb1_i = 1;
    we0_i = 1; we1_i = 1;
    
    // Master 2 should retain grant
    repeat(3) begin
      @(posedge clk);
      check_gnt2_state(8'hDE, 8'hED, 1'b1, 1'b1);
    end
    
    // Release master 2, then master 0 should get grant
    req2 = 0;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] master 0 did not get grant after master 2 release");
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 still asserted after release");
    
    // Cleanup
    req0 = 0; req1 = 0;
    @(posedge clk);
    #1;
  endtask
  
  // Test 5: grant_release
  task test_grant_release();
    $display("  Running grant_release");
    apply_reset();
    
    // Get master 2 granted
    req2 = 1;
    addr2_i = 8'hF0;
    data2_i = 8'h0F;
    stb2_i = 1;
    we2_i = 0;
    
    wait_for_grant2(5);
    check_gnt2_state(8'hF0, 8'h0F, 1'b1, 1'b0);
    
    // Release request
    req2 = 0;
    @(posedge clk);
    #1;
    
    // Check grant deasserted
    check_no_grant();
    
    // Check outputs are not driven by master 2 anymore
    if (addr_o !== 8'h00) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] addr_o not cleared after grant release");
    if (data_o !== 8'h00) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] data_o not cleared after grant release");
    if (stb_o !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] stb_o not cleared after grant release");
    if (we_o !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] we_o not cleared after grant release");
    
    // Verify can re-acquire grant
    req2 = 1;
    addr2_i = 8'h55;
    data2_i = 8'hAA;
    stb2_i = 1;
    we2_i = 1;
    wait_for_grant2(5);
    check_gnt2_state(8'h55, 8'hAA, 1'b1, 1'b1);
    
    // Cleanup
    req2 = 0;
    @(posedge clk);
    #1;
  endtask
  
  // Main test flow
  initial begin
    $display("Starting REQ_GRANT_MASTER2 tests");
    
    // Run all tests
    test_master2_granted_with_request();
    test_master2_granted_request_released();
    test_grant_acquisition();
    test_grant_retention_under_contention();
    test_grant_release();
    
    $display("PASS: [REQ_GRANT_MASTER2]");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #10000;
    $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Testbench timeout");
  end

endmodule
