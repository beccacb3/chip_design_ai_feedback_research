`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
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
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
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
    
    // Test task to apply reset and check outputs
    task apply_reset_and_check(input string scenario_name);
        // Apply reset
        @(negedge clk);
        rst = 1;
        @(posedge clk);
        @(negedge clk);
        
        // Check reset behavior
        if (gnt0 !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gnt0 not deasserted during reset", scenario_name); end
        if (gnt1 !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gnt1 not deasserted during reset", scenario_name); end
        if (gnt2 !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gnt2 not deasserted during reset", scenario_name); end
        
        // Check mux selector reset to master 0 (addr_o should reflect master 0 inputs)
        if (addr_o !== addr0_i)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - addr_o not selecting master 0 during reset", scenario_name); end
        if (data_o !== data0_i)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - data_o not selecting master 0 during reset", scenario_name); end
        if (stb_o !== stb0_i)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - stb_o not selecting master 0 during reset", scenario_name); end
        if (we_o !== we0_i)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - we_o not selecting master 0 during reset", scenario_name); end
        
        // Release reset
        rst = 0;
        @(posedge clk);
        @(negedge clk);
    endtask
    
    // Test 1: reset_active - basic reset with no requests
    task test_reset_active();
        // Initialize all inputs
        addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1; we0_i = 1; req0 = 0;
        addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1; we1_i = 1; req1 = 0;
        addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1; we2_i = 1; req2 = 0;
        
        apply_reset_and_check("reset_active");
    endtask
    
    // Test 2: reset_active_with_master0_request
    task test_reset_with_master0();
        // Initialize with master 0 requesting
        addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1; we0_i = 1; req0 = 1;
        addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1; we1_i = 1; req1 = 0;
        addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1; we2_i = 1; req2 = 0;
        
        apply_reset_and_check("reset_active_with_master0_request");
        
        // After reset, master 0 should be granted (highest priority)
        if (gnt0 !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request - gnt0 not asserted after reset"); end
        if (gnt1 !== 0 || gnt2 !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request - other grants asserted"); end
    endtask
    
    // Test 3: reset_active_with_master1_request
    task test_reset_with_master1();
        // Initialize with master 1 requesting
        addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1; we0_i = 1; req0 = 0;
        addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1; we1_i = 1; req1 = 1;
        addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1; we2_i = 1; req2 = 0;
        
        apply_reset_and_check("reset_active_with_master1_request");
        
        // After reset, master 1 should be granted (only requester)
        if (gnt1 !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request - gnt1 not asserted after reset"); end
        if (gnt0 !== 0 || gnt2 !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request - other grants asserted"); end
    endtask
    
    // Test 4: reset_active_with_master2_request
    task test_reset_with_master2();
        // Initialize with master 2 requesting
        addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1; we0_i = 1; req0 = 0;
        addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1; we1_i = 1; req1 = 0;
        addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1; we2_i = 1; req2 = 1;
        
        apply_reset_and_check("reset_active_with_master2_request");
        
        // After reset, master 2 should be granted (only requester)
        if (gnt2 !== 1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request - gnt2 not asserted after reset"); end
        if (gnt0 !== 0 || gnt1 !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request - other grants asserted"); end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all signals
        rst = 0;
        addr0_i = 0; data0_i = 0; stb0_i = 0; we0_i = 0; req0 = 0;
        addr1_i = 0; data1_i = 0; stb1_i = 0; we1_i = 0; req1 = 0;
        addr2_i = 0; data2_i = 0; stb2_i = 0; we2_i = 0; req2 = 0;
        
        // Wait for initial reset
        @(negedge clk);
        rst = 1;
        @(posedge clk);
        @(negedge clk);
        rst = 0;
        @(posedge clk);
        @(negedge clk);
        
        // Run all test scenarios
        test_reset_active();
        test_reset_with_master0();
        test_reset_with_master1();
        test_reset_with_master2();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_REQUEST_STATE_TRANSITIONS =====
module tb_REQ_REQUEST_STATE_TRANSITIONS;
    reg __req_done = 1'b0;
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
    // Initialize inputs
    rst = 1;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0; req0 = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0; req2 = 0;
    
    // Reset
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
    
    // Test 1: req0_active_in_req0
    $display("Test: req0_active_in_req0");
    req0 = 1;
    @(posedge clk);
    #1;
    check_grant(0, 1, 0, "req0 active in REQ_0 should grant master 0");
    // Release request
    req0 = 0;
    @(posedge clk);
    #1;
    check_no_grant("After releasing req0, no grant should be active");
    
    // Test 2: req0_inactive_in_req0
    $display("Test: req0_inactive_in_req0");
    // Should move to REQ_1
    req1 = 1;
    @(posedge clk);
    #1;
    check_grant(0, 0, 1, "req0 inactive in REQ_0 should move to REQ_1 and grant master 1");
    req1 = 0;
    @(posedge clk);
    #1;
    check_no_grant("After releasing req1, no grant should be active");
    
    // Test 3: req1_active_in_req1
    $display("Test: req1_active_in_req1");
    // Move to REQ_1 state (req0 inactive, req1 active)
    req1 = 1;
    @(posedge clk);
    #1;
    check_grant(0, 0, 1, "req1 active in REQ_1 should grant master 1");
    req1 = 0;
    @(posedge clk);
    #1;
    check_no_grant("After releasing req1, no grant should be active");
    
    // Test 4: req1_inactive_in_req1
    $display("Test: req1_inactive_in_req1");
    // Move to REQ_1 state (req0 inactive, req1 inactive, req2 active)
    req2 = 1;
    @(posedge clk);
    #1;
    check_grant(0, 0, 0, "req1 inactive in REQ_1 should move to REQ_2 and grant master 2");
    req2 = 0;
    @(posedge clk);
    #1;
    check_no_grant("After releasing req2, no grant should be active");
    
    // Test 5: req2_active_in_req2
    $display("Test: req2_active_in_req2");
    // Move to REQ_2 state (req0, req1 inactive, req2 active)
    req2 = 1;
    @(posedge clk);
    #1;
    check_grant(0, 0, 0, "req2 active in REQ_2 should grant master 2");
    req2 = 0;
    @(posedge clk);
    #1;
    check_no_grant("After releasing req2, no grant should be active");
    
    // Test 6: req2_inactive_in_req2
    $display("Test: req2_inactive_in_req2");
    // Move to REQ_2 state (all requests inactive)
    // Should cycle back to REQ_0
    @(posedge clk);
    #1;
    check_no_grant("req2 inactive in REQ_2 should move to REQ_0 with no grant");
    
    // Test 7: all_masters_requesting
    $display("Test: all_masters_requesting");
    req0 = 1; req1 = 1; req2 = 1;
    @(posedge clk);
    #1;
    check_grant(1, 0, 0, "All masters requesting, master 0 should get grant (highest priority)");
    // Release req0, master 1 should get grant
    req0 = 0;
    @(posedge clk);
    #1;
    check_grant(0, 1, 0, "After releasing req0, master 1 should get grant");
    // Release req1, master 2 should get grant
    req1 = 0;
    @(posedge clk);
    #1;
    check_grant(0, 0, 1, "After releasing req1, master 2 should get grant");
    // Release all
    req2 = 0;
    @(posedge clk);
    #1;
    check_no_grant("After releasing all requests, no grant should be active");
    
    // Test 8: no_master_requesting
    $display("Test: no_master_requesting");
    // Cycle through all request states with no requests
    repeat(3) begin
      @(posedge clk);
      #1;
      check_no_grant("No master requesting, no grant should be active");
    end
    
    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Task to check grant signals
  task check_grant(input logic exp_gnt0, exp_gnt1, exp_gnt2, input string msg);
    if (gnt0 !== exp_gnt0 || gnt1 !== exp_gnt1 || gnt2 !== exp_gnt2) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s. Expected gnt0=%0d gnt1=%0d gnt2=%0d, got gnt0=%0d gnt1=%0d gnt2=%0d", 
             msg, exp_gnt0, exp_gnt1, exp_gnt2, gnt0, gnt1, gnt2); end
    end
  endtask
  
  // Task to check no grant is active
  task check_no_grant(input string msg);
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s. Expected no grant, got gnt0=%0d gnt1=%0d gnt2=%0d", 
             msg, gnt0, gnt1, gnt2); end
    end
  endtask
  
endmodule

// ===== Requirement Group: REQ_GRANT_MASTER0 =====
module tb_REQ_GRANT_MASTER0;
    reg __req_done = 1'b0;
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
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
    
    // Test 1: grant_acquisition - Master 0 requests and gets grant
    req0 = 1;
    addr0_i = 8'hA5;
    data0_i = 8'h5A;
    stb0_i = 1;
    we0_i = 1;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 not granted after request"); end
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Other grants asserted"); end
    if (addr_o !== 8'hA5) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Address not forwarded from master 0"); end
    if (data_o !== 8'h5A) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Data not forwarded from master 0"); end
    if (stb_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Strobe not forwarded from master 0"); end
    if (we_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Write enable not forwarded from master 0"); end
    
    // Test 2: grant_retention_under_contention - Master 0 holds grant while req0 asserted, even with other requests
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
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 lost grant under contention"); end
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Other grants asserted during contention"); end
    if (addr_o !== 8'hA5) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Address changed during contention"); end
    if (data_o !== 8'h5A) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Data changed during contention"); end
    if (stb_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Strobe changed during contention"); end
    if (we_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Write enable changed during contention"); end
    
    // Test 3: master0_granted_with_request - Verify grant held for multiple cycles
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 grant not held"); end
    if (addr_o !== 8'hA5) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Address not stable during grant"); end
    if (data_o !== 8'h5A) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Data not stable during grant"); end
    
    // Test 4: master0_granted_request_released - Master 0 releases request, grant deasserts
    req0 = 0;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant not deasserted after request release"); end
    
    // Test 5: grant_release - Verify transition to REQ_1 state
    // After master 0 releases, arbiter should check master 1
    // Since req1 is still high, master 1 should get grant
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Did not transition to master 1 after master 0 release"); end
    if (gnt0 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 grant still asserted"); end
    if (addr_o !== 8'h11) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Address not switched to master 1"); end
    if (data_o !== 8'h22) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Data not switched to master 1"); end
    if (stb_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Strobe not switched to master 1"); end
    if (we_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Write enable not switched to master 1"); end
    
    // Cleanup
    req1 = 0;
    req2 = 0;
    @(posedge clk);
    #1;
    
    $display("PASS: [REQ_GRANT_MASTER0]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Requirement Group: REQ_GRANT_MASTER1 =====
module tb_REQ_GRANT_MASTER1;
    reg __req_done = 1'b0;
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
  
  // Task to check master1 grant and outputs
  task check_master1_grant(
    input [7:0] exp_addr,
    input [7:0] exp_data,
    input exp_stb,
    input exp_we
  );
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 not asserted in GNT_1 state"); end
    if (gnt0 !== 1'b0 || gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] other grants asserted in GNT_1 state"); end
    if (addr_o !== exp_addr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] addr_o mismatch: expected %0h, got %0h", exp_addr, addr_o); end
    if (data_o !== exp_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] data_o mismatch: expected %0h, got %0h", exp_data, data_o); end
    if (stb_o !== exp_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] stb_o mismatch: expected %0b, got %0b", exp_stb, stb_o); end
    if (we_o !== exp_we) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] we_o mismatch: expected %0b, got %0b", exp_we, we_o); end
  endtask
  
  // Task to check no grant
  task check_no_grant();
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] unexpected grant asserted"); end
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
    
    // Wait for grant
    @(posedge clk);
    #1;
    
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
    @(posedge clk);
    #1;
    check_master1_grant(8'h11, 8'h22, 1'b0, 1'b0);
    
    // Release request
    req1 = 1'b0;
    @(posedge clk);
    #1;
    
    // Check grant deasserted
    if (gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 not deasserted after req1 release"); end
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
    @(posedge clk);
    #1;
    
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
    @(posedge clk);
    #1;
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
    if (gnt0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] master0 did not get grant after master1 release"); end
    if (gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 still asserted after release"); end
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
    @(posedge clk);
    #1;
    check_master1_grant(8'h77, 8'h88, 1'b1, 1'b1);
    
    // Release request
    req1 = 1'b0;
    @(posedge clk);
    #1;
    
    // Check grant released
    if (gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 not released after req1 deassertion"); end
    check_no_grant();
    
    // Check transition to REQ_2 by asserting req2
    addr2_i = 8'h99;
    data2_i = 8'hAA;
    stb2_i = 1'b1;
    we2_i = 1'b0;
    req2 = 1'b1;
    
    @(posedge clk);
    #1;
    
    // Master2 should get grant
    if (gnt2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] did not transition to REQ_2 and grant master2"); end
    if (gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 still asserted after transition"); end
    if (addr_o !== 8'h99) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] addr_o not from master2 after transition"); end
    if (data_o !== 8'hAA) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] data_o not from master2 after transition"); end
    if (stb_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] stb_o not from master2 after transition"); end
    if (we_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] we_o not from master2 after transition"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Testbench timeout"); end
  end

endmodule

// ===== Requirement Group: REQ_GRANT_MASTER2 =====
module tb_REQ_GRANT_MASTER2;
    reg __req_done = 1'b0;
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
  
  // Test control
  initial begin
    // Initialize inputs
    rst = 1;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0; req0 = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0; req2 = 0;
    
    // Reset
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
    
    // Test 1: grant_acquisition - Master 2 requests, should get grant
    req2 = 1;
    addr2_i = 8'hA5;
    data2_i = 8'h5A;
    stb2_i = 1;
    we2_i = 1;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 not granted when requested"); end
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Other grants asserted during master 2 grant"); end
    if (addr_o !== 8'hA5) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Address not selected from master 2"); end
    if (data_o !== 8'h5A) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Data not selected from master 2"); end
    if (stb_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Strobe not selected from master 2"); end
    if (we_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Write enable not selected from master 2"); end
    
    // Test 2: grant_retention_under_contention - Other masters request while master 2 holds
    req0 = 1;
    req1 = 1;
    addr0_i = 8'h11; data0_i = 8'h22; stb0_i = 1; we0_i = 0;
    addr1_i = 8'h33; data1_i = 8'h44; stb1_i = 1; we1_i = 0;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 lost grant under contention"); end
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Other master granted while master 2 holds"); end
    if (addr_o !== 8'hA5) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Address changed under contention"); end
    if (data_o !== 8'h5A) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Data changed under contention"); end
    if (stb_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Strobe changed under contention"); end
    if (we_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Write enable changed under contention"); end
    
    // Test 3: master2_granted_request_released - Master 2 releases request
    req2 = 0;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Grant not deasserted after request release"); end
    
    // Test 4: grant_release - After release, arbiter should go to REQ_0
    // Master 0 has highest priority, so if it requests, it should get grant
    req0 = 1;
    addr0_i = 8'h77;
    data0_i = 8'h88;
    stb0_i = 1;
    we0_i = 0;
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Arbiter did not transition to REQ_0 after master 2 release"); end
    if (gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 grant still asserted after transition"); end
    if (addr_o !== 8'h77) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Address not switched to master 0"); end
    if (data_o !== 8'h88) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Data not switched to master 0"); end
    if (stb_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Strobe not switched to master 0"); end
    if (we_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Write enable not switched to master 0"); end
    
    // Test 5: master2_granted_with_request - Verify master 2 can get grant again
    req0 = 0;
    req1 = 0;
    req2 = 1;
    addr2_i = 8'hC3;
    data2_i = 8'h3C;
    stb2_i = 1;
    we2_i = 1;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 not granted on second request"); end
    if (addr_o !== 8'hC3) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Address not updated for second master 2 grant"); end
    if (data_o !== 8'h3C) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Data not updated for second master 2 grant"); end
    if (stb_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Strobe not updated for second master 2 grant"); end
    if (we_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Write enable not updated for second master 2 grant"); end
    
    // Release and verify transition
    req2 = 0;
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Grant not released after second request deassertion"); end
    
    // Verify no grants when no requests
    @(posedge clk);
    #1;
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Grants asserted with no requests"); end
    
    $display("PASS: [REQ_GRANT_MASTER2]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER0 =====
module tb_REQ_OUTPUT_MUX_MASTER0;
    reg __req_done = 1'b0;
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
    begin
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
    end
  endtask
  
  // Task to check master0 output mux
  task check_master0_output(
    input [7:0] expected_addr,
    input [7:0] expected_data,
    input expected_stb,
    input expected_we,
    input string test_name
  );
    begin
      if (addr_o !== expected_addr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: addr_o mismatch. Expected %0h, got %0h", test_name, expected_addr, addr_o); end
      if (data_o !== expected_data)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: data_o mismatch. Expected %0h, got %0h", test_name, expected_data, data_o); end
      if (stb_o !== expected_stb)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: stb_o mismatch. Expected %0b, got %0b", test_name, expected_stb, stb_o); end
      if (we_o !== expected_we)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: we_o mismatch. Expected %0b, got %0b", test_name, expected_we, we_o); end
    end
  endtask
  
  // Test scenario: mux_selects_master0
  task test_mux_selects_master0();
    begin
      $display("Running test: mux_selects_master0");
      apply_reset();
      
      // Set master0 signals
      addr0_i = 8'hA5;
      data0_i = 8'h5A;
      stb0_i = 0;
      we0_i = 0;
      req0 = 1;
      
      // Wait for grant
      @(posedge clk);
      #1;
      
      if (gnt0 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] mux_selects_master0: gnt0 not asserted"); end
      
      check_master0_output(8'hA5, 8'h5A, 0, 0, "mux_selects_master0");
      
      // Release request
      req0 = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Test scenario: mux_selects_master0_with_strobe
  task test_mux_selects_master0_with_strobe();
    begin
      $display("Running test: mux_selects_master0_with_strobe");
      apply_reset();
      
      // Set master0 signals with strobe
      addr0_i = 8'h3C;
      data0_i = 8'hC3;
      stb0_i = 1;
      we0_i = 0;
      req0 = 1;
      
      // Wait for grant
      @(posedge clk);
      #1;
      
      if (gnt0 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] mux_selects_master0_with_strobe: gnt0 not asserted"); end
      
      check_master0_output(8'h3C, 8'hC3, 1, 0, "mux_selects_master0_with_strobe");
      
      // Release request
      req0 = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Test scenario: mux_selects_master0_write
  task test_mux_selects_master0_write();
    begin
      $display("Running test: mux_selects_master0_write");
      apply_reset();
      
      // Set master0 signals with write enable
      addr0_i = 8'h7E;
      data0_i = 8'hE7;
      stb0_i = 1;
      we0_i = 1;
      req0 = 1;
      
      // Wait for grant
      @(posedge clk);
      #1;
      
      if (gnt0 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] mux_selects_master0_write: gnt0 not asserted"); end
      
      check_master0_output(8'h7E, 8'hE7, 1, 1, "mux_selects_master0_write");
      
      // Release request
      req0 = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Test scenario: distinct_master_data
  task test_distinct_master_data();
    begin
      $display("Running test: distinct_master_data");
      apply_reset();
      
      // Set different data for all masters
      addr0_i = 8'h11;
      data0_i = 8'hAA;
      stb0_i = 1;
      we0_i = 1;
      req0 = 1;
      
      addr1_i = 8'h22;
      data1_i = 8'hBB;
      stb1_i = 1;
      we1_i = 1;
      req1 = 1;
      
      addr2_i = 8'h33;
      data2_i = 8'hCC;
      stb2_i = 1;
      we2_i = 1;
      req2 = 1;
      
      // Wait for grant to master0 (highest priority)
      @(posedge clk);
      #1;
      
      if (gnt0 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] distinct_master_data: gnt0 not asserted"); end
      
      // Verify master0 data is forwarded, not others
      check_master0_output(8'h11, 8'hAA, 1, 1, "distinct_master_data");
      
      // Release master0 request
      req0 = 0;
      @(posedge clk);
      #1;
      
      // Now master1 should get grant
      if (gnt1 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] distinct_master_data: gnt1 not asserted after master0 release"); end
      
      // Verify master1 data is forwarded
      if (addr_o !== 8'h22 || data_o !== 8'hBB || stb_o !== 1'b1 || we_o !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] distinct_master_data: master1 outputs incorrect"); end
      
      // Release master1 request
      req1 = 0;
      @(posedge clk);
      #1;
      
      // Now master2 should get grant
      if (gnt2 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] distinct_master_data: gnt2 not asserted after master1 release"); end
      
      // Verify master2 data is forwarded
      if (addr_o !== 8'h33 || data_o !== 8'hCC || stb_o !== 1'b1 || we_o !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] distinct_master_data: master2 outputs incorrect"); end
      
      // Release master2 request
      req2 = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize all signals
    clk = 0;
    rst = 0;
    addr0_i = 0; addr1_i = 0; addr2_i = 0;
    data0_i = 0; data1_i = 0; data2_i = 0;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    req0 = 0; req1 = 0; req2 = 0;
    
    // Run all test scenarios
    test_mux_selects_master0();
    test_mux_selects_master0_with_strobe();
    test_mux_selects_master0_write();
    test_distinct_master_data();
    
    // All tests passed
    $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] Testbench timeout"); end
  end

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER1 =====
module tb_REQ_OUTPUT_MUX_MASTER1;
    reg __req_done = 1'b0;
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

  // Test control
  initial begin
    // Initialize all inputs
    rst = 1;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0; req0 = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0; req2 = 0;

    // Reset sequence
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;

    // Test 1: mux_selects_master1 - basic address/data forwarding
    $display("Test 1: mux_selects_master1");
    addr1_i = 8'hA5; data1_i = 8'h5A; stb1_i = 0; we1_i = 0;
    req1 = 1;
    @(posedge clk);
    #1;
    // Check grant and outputs
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master1 not granted"); end
    if (addr_o !== 8'hA5) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch: expected A5, got %h", addr_o); end
    if (data_o !== 8'h5A) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch: expected 5A, got %h", data_o); end
    if (stb_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch: expected 0, got %b", stb_o); end
    if (we_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch: expected 0, got %b", we_o); end

    // Test 2: mux_selects_master1_with_strobe
    $display("Test 2: mux_selects_master1_with_strobe");
    addr1_i = 8'h3C; data1_i = 8'hC3; stb1_i = 1; we1_i = 0;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master1 not granted"); end
    if (addr_o !== 8'h3C) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch: expected 3C, got %h", addr_o); end
    if (data_o !== 8'hC3) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch: expected C3, got %h", data_o); end
    if (stb_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch: expected 1, got %b", stb_o); end
    if (we_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch: expected 0, got %b", we_o); end

    // Test 3: mux_selects_master1_write
    $display("Test 3: mux_selects_master1_write");
    addr1_i = 8'h7E; data1_i = 8'hE7; stb1_i = 1; we1_i = 1;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master1 not granted"); end
    if (addr_o !== 8'h7E) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch: expected 7E, got %h", addr_o); end
    if (data_o !== 8'hE7) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch: expected E7, got %h", data_o); end
    if (stb_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch: expected 1, got %b", stb_o); end
    if (we_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch: expected 1, got %b", we_o); end

    // Test 4: distinct_master_data - verify master1 data is distinct from others
    $display("Test 4: distinct_master_data");
    // Set different values for all masters
    addr0_i = 8'h11; data0_i = 8'h22; stb0_i = 0; we0_i = 0;
    addr1_i = 8'h33; data1_i = 8'h44; stb1_i = 1; we1_i = 1;
    addr2_i = 8'h55; data2_i = 8'h66; stb2_i = 0; we2_i = 0;
    req0 = 0; req1 = 1; req2 = 0;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master1 not granted"); end
    if (addr_o !== 8'h33) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch: expected 33, got %h", addr_o); end
    if (data_o !== 8'h44) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch: expected 44, got %h", data_o); end
    if (stb_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch: expected 1, got %b", stb_o); end
    if (we_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch: expected 1, got %b", we_o); end

    // Release request and finish
    req1 = 0;
    @(posedge clk);
    #1;

    $display("PASS: [REQ_OUTPUT_MUX_MASTER1]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER2 =====
module tb_REQ_OUTPUT_MUX_MASTER2;
    reg __req_done = 1'b0;
  // DUT signals
  reg clk;
  reg rst;
  reg [7:0] addr0_i, addr1_i, addr2_i;
  reg [7:0] data0_i, data1_i, data2_i;
  reg stb0_i, stb1_i, stb2_i;
  reg we0_i, we1_i, we2_i;
  reg req0, req1, req2;
  wire gnt0, gnt1, gnt2;
  wire [7:0] addr_o, data_o;
  wire stb_o, we_o;
  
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
  
  // Test task to check master2 output mux
  task check_master2_output;
    input [7:0] expected_addr;
    input [7:0] expected_data;
    input expected_stb;
    input expected_we;
    input [7:0] test_id;
    begin
      @(posedge clk);
      #1; // Sample after clock edge
      if (addr_o !== expected_addr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: addr_o mismatch. Expected %h, got %h", test_id, expected_addr, addr_o); end
      if (data_o !== expected_data)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: data_o mismatch. Expected %h, got %h", test_id, expected_data, data_o); end
      if (stb_o !== expected_stb)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: stb_o mismatch. Expected %b, got %b", test_id, expected_stb, stb_o); end
      if (we_o !== expected_we)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: we_o mismatch. Expected %b, got %b", test_id, expected_we, we_o); end
    end
  endtask
  
  // Task to reset DUT
  task reset_dut;
    begin
      rst = 1;
      req0 = 0; req1 = 0; req2 = 0;
      addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0;
      addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0;
      addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0;
      @(posedge clk);
      #1;
      rst = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Task to grant master2 and check outputs
  task grant_master2_and_check;
    input [7:0] addr_val;
    input [7:0] data_val;
    input stb_val;
    input we_val;
    input [7:0] test_id;
    begin
      // Set master2 inputs
      addr2_i = addr_val;
      data2_i = data_val;
      stb2_i = stb_val;
      we2_i = we_val;
      
      // Request master2
      req2 = 1;
      @(posedge clk);
      #1;
      
      // Check grant and outputs
      if (gnt2 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: gnt2 not asserted", test_id); end
      if (gnt0 !== 1'b0 || gnt1 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: Other grants asserted", test_id); end
      
      // Check mux outputs
      check_master2_output(addr_val, data_val, stb_val, we_val, test_id);
      
      // Release request
      req2 = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize all signals
    clk = 0;
    rst = 0;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0;
    
    // Reset DUT
    reset_dut();
    
    // Test 1: mux_selects_master2 - basic address/data forwarding
    grant_master2_and_check(8'hA5, 8'h3C, 1'b0, 1'b0, 8'h01);
    
    // Test 2: mux_selects_master2_with_strobe - strobe asserted
    grant_master2_and_check(8'h5A, 8'hC3, 1'b1, 1'b0, 8'h02);
    
    // Test 3: mux_selects_master2_write - write enable asserted
    grant_master2_and_check(8'hF0, 8'h0F, 1'b1, 1'b1, 8'h03);
    
    // Test 4: distinct_master_data - verify master2 data is distinct from others
    begin
      // Set different values for all masters
      addr0_i = 8'h11; data0_i = 8'h22; stb0_i = 1'b0; we0_i = 1'b0;
      addr1_i = 8'h33; data1_i = 8'h44; stb1_i = 1'b0; we1_i = 1'b0;
      addr2_i = 8'h55; data2_i = 8'h66; stb2_i = 1'b1; we2_i = 1'b1;
      
      // Request master2
      req2 = 1;
      @(posedge clk);
      #1;
      
      // Check grant
      if (gnt2 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test 04: gnt2 not asserted"); end
      
      // Verify master2's distinct values are forwarded
      check_master2_output(8'h55, 8'h66, 1'b1, 1'b1, 8'h04);
      
      // Release request
      req2 = 0;
      @(posedge clk);
      #1;
    end
    
    // Additional edge case: verify master2 with all signals zero
    grant_master2_and_check(8'h00, 8'h00, 1'b0, 1'b0, 8'h05);
    
    // Edge case: verify master2 with all signals high
    grant_master2_and_check(8'hFF, 8'hFF, 1'b1, 1'b1, 8'h06);
    
    // Verify no other master's data leaks through
    begin
      // Set master0 and master1 with different values
      addr0_i = 8'hAA; data0_i = 8'hBB; stb0_i = 1'b1; we0_i = 1'b1;
      addr1_i = 8'hCC; data1_i = 8'hDD; stb1_i = 1'b1; we1_i = 1'b1;
      addr2_i = 8'h12; data2_i = 8'h34; stb2_i = 1'b0; we2_i = 1'b0;
      
      // Request master2
      req2 = 1;
      @(posedge clk);
      #1;
      
      // Verify only master2's values appear
      check_master2_output(8'h12, 8'h34, 1'b0, 1'b0, 8'h07);
      
      // Release request
      req2 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test with master2 request held for multiple cycles
    begin
      addr2_i = 8'hAB; data2_i = 8'hCD; stb2_i = 1'b1; we2_i = 1'b0;
      req2 = 1;
      
      // Check output for 3 consecutive cycles
      repeat (3) begin
        @(posedge clk);
        #1;
        check_master2_output(8'hAB, 8'hCD, 1'b1, 1'b0, 8'h08);
      end
      
      req2 = 0;
      @(posedge clk);
      #1;
    end
    
    // Verify grant deassertion after request release
    begin
      addr2_i = 8'hDE; data2_i = 8'hAD; stb2_i = 1'b0; we2_i = 1'b0;
      req2 = 1;
      @(posedge clk);
      #1;
      
      if (gnt2 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test 09: gnt2 not asserted before release"); end
      
      req2 = 0;
      @(posedge clk);
      #1;
      
      if (gnt2 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test 09: gnt2 not deasserted after request release"); end
    end
    
    // All tests passed
    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Combined Top-Level Runner =====
module wishbonearb_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_REQUEST_STATE_TRANSITIONS u_REQ_REQUEST_STATE_TRANSITIONS();
    tb_REQ_GRANT_MASTER0 u_REQ_GRANT_MASTER0();
    tb_REQ_GRANT_MASTER1 u_REQ_GRANT_MASTER1();
    tb_REQ_GRANT_MASTER2 u_REQ_GRANT_MASTER2();
    tb_REQ_OUTPUT_MUX_MASTER0 u_REQ_OUTPUT_MUX_MASTER0();
    tb_REQ_OUTPUT_MUX_MASTER1 u_REQ_OUTPUT_MUX_MASTER1();
    tb_REQ_OUTPUT_MUX_MASTER2 u_REQ_OUTPUT_MUX_MASTER2();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_REQUEST_STATE_TRANSITIONS.__req_done && u_REQ_GRANT_MASTER0.__req_done && u_REQ_GRANT_MASTER1.__req_done && u_REQ_GRANT_MASTER2.__req_done && u_REQ_OUTPUT_MUX_MASTER0.__req_done && u_REQ_OUTPUT_MUX_MASTER1.__req_done && u_REQ_OUTPUT_MUX_MASTER2.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
