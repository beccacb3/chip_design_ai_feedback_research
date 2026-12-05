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
    
    // Task to apply reset and verify reset behavior
    task apply_reset_and_check(input string scenario_name);
        // Apply reset
        @(negedge clk);
        rst = 1;
        @(posedge clk);
        @(negedge clk);
        
        // Check reset behavior - all grants must be deasserted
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
    
    // Task to check grant after state machine processes request
    // master_idx: 0, 1, or 2 for which master should be granted
    // If no master should be granted, pass -1
    task check_grant_after_reset(input string scenario_name, 
                                 input int master_idx);
        int wait_cycles;
        
        // Determine how many clock cycles needed to reach the grant state
        // After reset, arbiter is in REQ_0 state
        // Need to traverse through request states to reach the target master
        if (master_idx == 0)
            wait_cycles = 1;  // REQ_0 -> GNT_0
        else if (master_idx == 1)
            wait_cycles = 2;  // REQ_0 -> REQ_1 -> GNT_1
        else if (master_idx == 2)
            wait_cycles = 3;  // REQ_0 -> REQ_1 -> REQ_2 -> GNT_2
        else
            wait_cycles = 1;  // No grant expected, just wait one cycle
        
        // Wait for the required number of clock cycles
        repeat (wait_cycles) begin
            @(posedge clk);
            @(negedge clk);
        end
        
        // Check grants based on expected master
        if (master_idx == 0) begin
            if (gnt0 !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gnt0 = %b, expected 1", scenario_name, gnt0); end
            if (gnt1 !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gnt1 = %b, expected 0", scenario_name, gnt1); end
            if (gnt2 !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gnt2 = %b, expected 0", scenario_name, gnt2); end
        end
        else if (master_idx == 1) begin
            if (gnt0 !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gnt0 = %b, expected 0", scenario_name, gnt0); end
            if (gnt1 !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gnt1 = %b, expected 1", scenario_name, gnt1); end
            if (gnt2 !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gnt2 = %b, expected 0", scenario_name, gnt2); end
        end
        else if (master_idx == 2) begin
            if (gnt0 !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gnt0 = %b, expected 0", scenario_name, gnt0); end
            if (gnt1 !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gnt1 = %b, expected 0", scenario_name, gnt1); end
            if (gnt2 !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gnt2 = %b, expected 1", scenario_name, gnt2); end
        end
        else begin
            // No grant expected
            if (gnt0 !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gnt0 = %b, expected 0", scenario_name, gnt0); end
            if (gnt1 !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gnt1 = %b, expected 0", scenario_name, gnt1); end
            if (gnt2 !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gnt2 = %b, expected 0", scenario_name, gnt2); end
        end
    endtask
    
    // Test 1: reset_active - basic reset with no requests
    task test_reset_active();
        // Initialize all inputs
        addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1; we0_i = 1; req0 = 0;
        addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1; we1_i = 1; req1 = 0;
        addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1; we2_i = 1; req2 = 0;
        
        apply_reset_and_check("reset_active");
        
        // No requests, so no grants should be asserted
        check_grant_after_reset("reset_active", -1);
    endtask
    
    // Test 2: reset_active_with_master0_request
    task test_reset_with_master0();
        // Initialize with master 0 requesting
        addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1; we0_i = 1; req0 = 1;
        addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1; we1_i = 1; req1 = 0;
        addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1; we2_i = 1; req2 = 0;
        
        apply_reset_and_check("reset_active_with_master0_request");
        
        // After reset, arbiter is in REQ_0 state. Master 0 has highest priority,
        // so it should be granted after the state machine processes the request.
        check_grant_after_reset("reset_active_with_master0_request", 0);
    endtask
    
    // Test 3: reset_active_with_master1_request
    task test_reset_with_master1();
        // Initialize with master 1 requesting
        addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1; we0_i = 1; req0 = 0;
        addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1; we1_i = 1; req1 = 1;
        addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1; we2_i = 1; req2 = 0;
        
        apply_reset_and_check("reset_active_with_master1_request");
        
        // After reset, arbiter is in REQ_0 state. Master 0 has no request,
        // so arbiter should move to REQ_1 and grant master 1.
        check_grant_after_reset("reset_active_with_master1_request", 1);
    endtask
    
    // Test 4: reset_active_with_master2_request
    task test_reset_with_master2();
        // Initialize with master 2 requesting
        addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1; we0_i = 1; req0 = 0;
        addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1; we1_i = 1; req1 = 0;
        addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1; we2_i = 1; req2 = 1;
        
        apply_reset_and_check("reset_active_with_master2_request");
        
        // After reset, arbiter is in REQ_0 state. Masters 0 and 1 have no requests,
        // so arbiter should move through REQ_1 to REQ_2 and grant master 2.
        check_grant_after_reset("reset_active_with_master2_request", 2);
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 not granted within %0d cycles", max_cycles); end
  endtask
  
  // Helper task to check master 2 grant and outputs
  task check_master2_grant(
    input [7:0] exp_addr,
    input [7:0] exp_data,
    input exp_stb,
    input exp_we
  );
    if (gnt2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 not granted"); end
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Other grants asserted during master 2 grant"); end
    if (addr_o !== exp_addr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Address mismatch"); end
    if (data_o !== exp_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Data mismatch"); end
    if (stb_o !== exp_stb) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Strobe mismatch"); end
    if (we_o !== exp_we) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Write enable mismatch"); end
  endtask
  
  // Helper task to check no grants
  task check_no_grants;
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Grants asserted with no requests"); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 grant not released within %0d cycles", max_cycles); end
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
    if (gnt0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Arbiter did not transition to REQ_0 after master 2 release"); end
    if (gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 grant still asserted after transition"); end
    if (addr_o !== 8'h11) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Address not switched to master 0"); end
    if (data_o !== 8'h22) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Data not switched to master 0"); end
    if (stb_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Strobe not switched to master 0"); end
    if (we_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Write enable not switched to master 0"); end
    
    // Test 5: master2_granted_with_request - Verify master 2 can get grant again
    // Release master 0 first
    req0 = 0;
    wait_clocks(2);
    if (gnt0 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 0 grant not released"); end
    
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
    begin __req_done = 1'b1; wait (!__req_done); end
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

  // Task to wait for master1 grant
  task wait_for_gnt1;
    integer wait_count;
    begin
      wait_count = 0;
      while (gnt1 !== 1'b1 && wait_count < 10) begin
        @(posedge clk);
        #1;
        wait_count = wait_count + 1;
      end
      if (gnt1 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master1 not granted within timeout"); end
    end
  endtask

  // Task to check master1 output mux
  task check_master1_outputs;
    input [7:0] exp_addr;
    input [7:0] exp_data;
    input exp_stb;
    input exp_we;
    begin
      if (addr_o !== exp_addr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch: expected %h, got %h", exp_addr, addr_o); end
      if (data_o !== exp_data)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch: expected %h, got %h", exp_data, data_o); end
      if (stb_o !== exp_stb)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch: expected %b, got %b", exp_stb, stb_o); end
      if (we_o !== exp_we)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch: expected %b, got %b", exp_we, we_o); end
    end
  endtask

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
    // Wait for arbiter to settle in REQ_0 state
    repeat (3) @(posedge clk);
    #1;

    // Test 1: mux_selects_master1 - basic address/data forwarding
    $display("Test 1: mux_selects_master1");
    addr1_i = 8'hA5; data1_i = 8'h5A; stb1_i = 0; we1_i = 0;
    req1 = 1;
    wait_for_gnt1();
    check_master1_outputs(8'hA5, 8'h5A, 1'b0, 1'b0);

    // Test 2: mux_selects_master1_with_strobe
    $display("Test 2: mux_selects_master1_with_strobe");
    addr1_i = 8'h3C; data1_i = 8'hC3; stb1_i = 1; we1_i = 0;
    @(posedge clk);
    #1;
    check_master1_outputs(8'h3C, 8'hC3, 1'b1, 1'b0);

    // Test 3: mux_selects_master1_write
    $display("Test 3: mux_selects_master1_write");
    addr1_i = 8'h7E; data1_i = 8'hE7; stb1_i = 1; we1_i = 1;
    @(posedge clk);
    #1;
    check_master1_outputs(8'h7E, 8'hE7, 1'b1, 1'b1);

    // Test 4: distinct_master_data - verify master1 data is distinct from others
    $display("Test 4: distinct_master_data");
    // Set different values for all masters
    addr0_i = 8'h11; data0_i = 8'h22; stb0_i = 0; we0_i = 0;
    addr1_i = 8'h33; data1_i = 8'h44; stb1_i = 1; we1_i = 1;
    addr2_i = 8'h55; data2_i = 8'h66; stb2_i = 0; we2_i = 0;
    req0 = 0; req1 = 1; req2 = 0;
    @(posedge clk);
    #1;
    check_master1_outputs(8'h33, 8'h44, 1'b1, 1'b1);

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
  
  // Task to check master2 output mux
  task check_master2_output;
    input [7:0] expected_addr;
    input [7:0] expected_data;
    input expected_stb;
    input expected_we;
    input [7:0] test_id;
    begin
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
  
  // Task to wait for master2 grant (arbiter cycles through REQ_0, REQ_1, REQ_2)
  task wait_for_master2_grant;
    input [7:0] test_id;
    integer wait_count;
    begin
      wait_count = 0;
      // Wait up to 10 cycles for grant (should happen within 3 cycles after reset)
      while (gnt2 !== 1'b1 && wait_count < 10) begin
        @(posedge clk);
        #1;
        wait_count = wait_count + 1;
      end
      if (gnt2 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: gnt2 not asserted after %0d cycles", test_id, wait_count); end
      if (gnt0 !== 1'b0 || gnt1 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: Other grants asserted", test_id); end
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
      
      // Wait for grant (arbiter needs to cycle through REQ_0 and REQ_1 first)
      wait_for_master2_grant(test_id);
      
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
      
      // Wait for grant
      wait_for_master2_grant(8'h04);
      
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
      
      // Wait for grant
      wait_for_master2_grant(8'h07);
      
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
      
      // Wait for grant
      wait_for_master2_grant(8'h08);
      
      // Check output for 3 consecutive cycles
      repeat (3) begin
        check_master2_output(8'hAB, 8'hCD, 1'b1, 1'b0, 8'h08);
        @(posedge clk);
        #1;
      end
      
      req2 = 0;
      @(posedge clk);
      #1;
    end
    
    // Verify grant deassertion after request release
    begin
      addr2_i = 8'hDE; data2_i = 8'hAD; stb2_i = 1'b0; we2_i = 1'b0;
      req2 = 1;
      
      // Wait for grant
      wait_for_master2_grant(8'h09);
      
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
    tb_REQ_GRANT_MASTER2 u_REQ_GRANT_MASTER2();
    tb_REQ_OUTPUT_MUX_MASTER1 u_REQ_OUTPUT_MUX_MASTER1();
    tb_REQ_OUTPUT_MUX_MASTER2 u_REQ_OUTPUT_MUX_MASTER2();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_GRANT_MASTER2.__req_done && u_REQ_OUTPUT_MUX_MASTER1.__req_done && u_REQ_OUTPUT_MUX_MASTER2.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
