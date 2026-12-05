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
  
  // Task to reset DUT and verify initial state
  task reset_dut();
    rst = 1;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0;
    @(posedge clk);
    #1;
    rst = 0;
    // Wait for reset to propagate
    @(posedge clk);
    #1;
    // Verify no grants after reset
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0)
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Grants should be deasserted after reset");
  endtask
  
  // Task to move to REQ_0 state by cycling through request states with no requests
  task move_to_req0();
    // Cycle through states until we reach REQ_0
    // We can detect REQ_0 by checking that no requests lead to no grants
    // and cycling through all states
    repeat(3) begin
      @(posedge clk);
      #1;
      if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0)
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Unexpected grant during state navigation");
    end
  endtask
  
  // Task to verify no grants are asserted
  task check_no_grants(input string context);
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0)
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] No grants expected in %s", context);
  endtask
  
  // Task to verify single grant
  task check_single_grant(input int master, input string context);
    case (master)
      0: begin
        if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] gnt0 expected in %s", context);
        if (gnt1 !== 1'b0 || gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Only gnt0 expected in %s", context);
      end
      1: begin
        if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] gnt1 expected in %s", context);
        if (gnt0 !== 1'b0 || gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Only gnt1 expected in %s", context);
      end
      2: begin
        if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] gnt2 expected in %s", context);
        if (gnt0 !== 1'b0 || gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Only gnt2 expected in %s", context);
      end
      default: $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Invalid master in %s", context);
    endcase
  endtask
  
  // Test control
  initial begin
    // Initialize inputs
    reset_dut();
    
    // Test 1: req0_active_in_req0
    $display("Test: req0_active_in_req0");
    // After reset, should be in REQ_0
    req0 = 1;
    @(posedge clk);
    #1;
    check_single_grant(0, "req0 active in REQ_0");
    // Release request to return to request state
    req0 = 0;
    @(posedge clk);
    #1;
    check_no_grants("after releasing req0");
    
    // Test 2: req0_inactive_in_req0
    $display("Test: req0_inactive_in_req0");
    // Should be in REQ_1 now, move to REQ_0 first
    move_to_req0();
    // Now in REQ_0, req0 inactive, should move to REQ_1
    req1 = 1;
    @(posedge clk);
    #1;
    check_single_grant(1, "req0 inactive in REQ_0 should move to REQ_1");
    req1 = 0;
    @(posedge clk);
    #1;
    check_no_grants("after releasing req1");
    
    // Test 3: req1_active_in_req1
    $display("Test: req1_active_in_req1");
    // Move to REQ_1 state
    move_to_req0();
    // Now in REQ_0, move to REQ_1 (req0 inactive)
    @(posedge clk);
    #1;
    // Now in REQ_1, test req1 active
    req1 = 1;
    @(posedge clk);
    #1;
    check_single_grant(1, "req1 active in REQ_1");
    req1 = 0;
    @(posedge clk);
    #1;
    check_no_grants("after releasing req1");
    
    // Test 4: req1_inactive_in_req1
    $display("Test: req1_inactive_in_req1");
    // Move to REQ_1 state
    move_to_req0();
    @(posedge clk);
    #1;
    // Now in REQ_1, req1 inactive, should move to REQ_2
    req2 = 1;
    @(posedge clk);
    #1;
    check_single_grant(2, "req1 inactive in REQ_1 should move to REQ_2");
    req2 = 0;
    @(posedge clk);
    #1;
    check_no_grants("after releasing req2");
    
    // Test 5: req2_active_in_req2
    $display("Test: req2_active_in_req2");
    // Move to REQ_2 state
    move_to_req0();
    @(posedge clk);
    #1;
    @(posedge clk);
    #1;
    // Now in REQ_2, test req2 active
    req2 = 1;
    @(posedge clk);
    #1;
    check_single_grant(2, "req2 active in REQ_2");
    req2 = 0;
    @(posedge clk);
    #1;
    check_no_grants("after releasing req2");
    
    // Test 6: req2_inactive_in_req2
    $display("Test: req2_inactive_in_req2");
    // Move to REQ_2 state
    move_to_req0();
    @(posedge clk);
    #1;
    @(posedge clk);
    #1;
    // Now in REQ_2, req2 inactive, should move to REQ_0
    req0 = 1;
    @(posedge clk);
    #1;
    check_single_grant(0, "req2 inactive in REQ_2 should move to REQ_0");
    req0 = 0;
    @(posedge clk);
    #1;
    check_no_grants("after releasing req0");
    
    // Test 7: all_masters_requesting
    $display("Test: all_masters_requesting");
    // Move to REQ_0 state
    move_to_req0();
    // Now in REQ_0, assert all requests
    req0 = 1; req1 = 1; req2 = 1;
    @(posedge clk);
    #1;
    // Master 0 has highest priority
    check_single_grant(0, "all masters requesting, master 0 should get grant");
    // Release req0, master 1 should get grant
    req0 = 0;
    @(posedge clk);
    #1;
    check_single_grant(1, "after master 0 releases, master 1 should get grant");
    // Release req1, master 2 should get grant
    req1 = 0;
    @(posedge clk);
    #1;
    check_single_grant(2, "after master 1 releases, master 2 should get grant");
    // Release all
    req2 = 0;
    @(posedge clk);
    #1;
    check_no_grants("after releasing all requests");
    
    // Test 8: no_master_requesting
    $display("Test: no_master_requesting");
    // Move to REQ_0 state
    move_to_req0();
    // Verify no grants and cycle through all states
    check_no_grants("no requests in REQ_0");
    @(posedge clk);
    #1;
    check_no_grants("no requests in REQ_1");
    @(posedge clk);
    #1;
    check_no_grants("no requests in REQ_2");
    @(posedge clk);
    #1;
    check_no_grants("no requests back in REQ_0");
    
    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
    $finish;
  end
  
endmodule
