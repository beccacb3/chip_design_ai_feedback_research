`timescale 1ns/1ps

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
  
  // Task to wait for N clock edges
  task wait_clocks(input int n);
    repeat(n) @(posedge clk);
    #1;
  endtask
  
  // Task to check gnt0 is asserted
  task check_gnt0_asserted(input string test_name);
    if (gnt0 !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt0 not asserted", test_name); end
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: other grants asserted", test_name); end
  endtask
  
  // Task to check gnt0 is deasserted
  task check_gnt0_deasserted(input string test_name);
    if (gnt0 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt0 still asserted", test_name); end
  endtask
  
  // Task to check gnt1 is asserted
  task check_gnt1_asserted(input string test_name);
    if (gnt1 !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt1 not asserted after master0 release", test_name); end
    if (gnt0 !== 1'b0 || gnt2 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: other grants asserted", test_name); end
  endtask
  
  // Task to check other grants are deasserted
  task check_other_grants_deasserted(input string test_name);
    if (gnt1 !== 1'b0 || gnt2 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: other grants should be deasserted", test_name); end
  endtask
  
  // Task to check mux outputs for master0
  task check_mux_outputs(input string test_name);
    if (addr_o !== addr0_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: addr_o mismatch, expected %h got %h", test_name, addr0_i, addr_o); end
    if (data_o !== data0_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: data_o mismatch, expected %h got %h", test_name, data0_i, data_o); end
    if (stb_o !== stb0_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: stb_o mismatch, expected %b got %b", test_name, stb0_i, stb_o); end
    if (we_o !== we0_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: we_o mismatch, expected %b got %b", test_name, we0_i, we_o); end
  endtask
  
  // Task to check mux outputs for master1
  task check_mux_outputs_master1(input string test_name);
    if (addr_o !== addr1_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: addr_o mismatch for master1, expected %h got %h", test_name, addr1_i, addr_o); end
    if (data_o !== data1_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: data_o mismatch for master1, expected %h got %h", test_name, data1_i, data_o); end
    if (stb_o !== stb1_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: stb_o mismatch for master1, expected %b got %b", test_name, stb1_i, stb_o); end
    if (we_o !== we1_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: we_o mismatch for master1, expected %b got %b", test_name, we1_i, we_o); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Requirement Group: REQ_GRANT_MASTER2 =====
module tb_REQ_GRANT_MASTER2;
    reg __req_done = 1'b0;
  // DUT signals
  logic clk, rst;
  logic [7:0] addr0_i, addr1_i, addr2_i;
  logic [7:0] data0_i, data1_i, data2_i;
  logic stb0_i, stb1_i, stb2_i;
  logic we0_i, we1_i, we2_i;
  logic req0, req1, req2;
  logic gnt0, gnt1, gnt2;
  logic [7:0] addr_o, data_o;
  logic stb_o, we_o;
  
  // Testbench control
  int test_count = 0;
  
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
  initial begin
    clk = 0;
    forever #5 clk = ~clk;
  end
  
  // Reset task
  task reset_dut();
    rst = 1;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 0; addr1_i = 0; addr2_i = 0;
    data0_i = 0; data1_i = 0; data2_i = 0;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    @(posedge clk);
    #1;
    rst = 0;
    // Wait for arbiter to settle into REQ_0 state
    repeat (3) begin
      @(posedge clk);
      #1;
    end
  endtask
  
  // Wait for clock edge
  task wait_clk();
    @(posedge clk);
    #1;
  endtask
  
  // Check grant signals
  task check_grants(expected_gnt0, expected_gnt1, expected_gnt2, string msg);
    if (gnt0 !== expected_gnt0 || gnt1 !== expected_gnt1 || gnt2 !== expected_gnt2) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - Expected gnt0=%0d gnt1=%0d gnt2=%0d, got gnt0=%0d gnt1=%0d gnt2=%0d", 
             msg, expected_gnt0, expected_gnt1, expected_gnt2, gnt0, gnt1, gnt2); end
    end
  endtask
  
  // Check master2 outputs
  task check_master2_outputs(string msg);
    if (addr_o !== addr2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - addr_o mismatch: expected %0d, got %0d", msg, addr2_i, addr_o); end
    if (data_o !== data2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - data_o mismatch: expected %0d, got %0d", msg, data2_i, data_o); end
    if (stb_o !== stb2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - stb_o mismatch: expected %0d, got %0d", msg, stb2_i, stb_o); end
    if (we_o !== we2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - we_o mismatch: expected %0d, got %0d", msg, we2_i, we_o); end
  endtask
  
  // Wait for master2 grant with extended timeout
  task wait_for_master2_grant(string msg);
    int timeout_count = 0;
    // Wait up to 20 clock cycles for grant (allows cycling through REQ_0, REQ_1, REQ_2)
    while (gnt2 !== 1 && timeout_count < 20) begin
      wait_clk();
      timeout_count++;
    end
    if (gnt2 !== 1) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - Master2 grant timeout after %0d cycles", msg, timeout_count); end
    end
  endtask
  
  // Test 1: master2_granted_with_request
  task test_master2_granted_with_request();
    string test_name = "master2_granted_with_request";
    
    // Setup master2 request
    addr2_i = 8'hA5;
    data2_i = 8'h3C;
    stb2_i = 1;
    we2_i = 1;
    req2 = 1;
    
    // Ensure no other requests
    req0 = 0; req1 = 0;
    
    // Wait for grant (need to cycle through REQ_0, REQ_1, REQ_2)
    wait_for_master2_grant(test_name);
    
    // Check grant signals
    check_grants(0, 0, 1, test_name);
    
    // Check outputs
    check_master2_outputs(test_name);
    
    test_count++;
  endtask
  
  // Test 2: master2_granted_request_released
  task test_master2_granted_request_released();
    string test_name = "master2_granted_request_released";
    
    // Setup master2 request
    addr2_i = 8'h42;
    data2_i = 8'h99;
    stb2_i = 0;
    we2_i = 0;
    req2 = 1;
    
    // Wait for grant
    wait_for_master2_grant(test_name);
    
    // Verify grant
    check_grants(0, 0, 1, test_name);
    
    // Release request
    req2 = 0;
    wait_clk();
    
    // Check grant deasserted
    check_grants(0, 0, 0, test_name);
    
    test_count++;
  endtask
  
  // Test 3: grant_acquisition
  task test_grant_acquisition();
    string test_name = "grant_acquisition";
    
    // Start with no requests
    req0 = 0; req1 = 0; req2 = 0;
    wait_clk();
    
    // Assert master2 request
    addr2_i = 8'h77;
    data2_i = 8'h11;
    stb2_i = 1;
    we2_i = 1;
    req2 = 1;
    
    // Wait for grant
    wait_for_master2_grant(test_name);
    
    // Check grant
    check_grants(0, 0, 1, test_name);
    check_master2_outputs(test_name);
    
    test_count++;
  endtask
  
  // Test 4: grant_retention_under_contention
  task test_grant_retention_under_contention();
    string test_name = "grant_retention_under_contention";
    
    // Setup master2 request
    addr2_i = 8'h55;
    data2_i = 8'hAA;
    stb2_i = 1;
    we2_i = 1;
    req2 = 1;
    
    // Wait for grant
    wait_for_master2_grant(test_name);
    
    // Verify grant
    check_grants(0, 0, 1, test_name);
    
    // Assert higher priority requests while master2 holds grant
    req0 = 1;
    req1 = 1;
    
    // Wait multiple cycles
    wait_clk();
    wait_clk();
    wait_clk();
    
    // Master2 should still hold grant
    check_grants(0, 0, 1, test_name);
    check_master2_outputs(test_name);
    
    // Release higher priority requests
    req0 = 0;
    req1 = 0;
    
    test_count++;
  endtask
  
  // Test 5: grant_release
  task test_grant_release();
    string test_name = "grant_release";
    
    // Setup master2 request
    addr2_i = 8'h33;
    data2_i = 8'hCC;
    stb2_i = 1;
    we2_i = 1;
    req2 = 1;
    
    // Wait for grant
    wait_for_master2_grant(test_name);
    
    // Verify grant
    check_grants(0, 0, 1, test_name);
    
    // Release request
    req2 = 0;
    wait_clk();
    
    // Check grant deasserted
    check_grants(0, 0, 0, test_name);
    
    // Verify transition to REQ_0 by checking master0 can get grant next
    req0 = 1;
    addr0_i = 8'h01;
    data0_i = 8'h02;
    stb0_i = 1;
    we0_i = 1;
    wait_clk();
    wait_clk();
    
    // Master0 should get grant
    check_grants(1, 0, 0, test_name);
    
    // Cleanup
    req0 = 0;
    
    test_count++;
  endtask
  
  // Main test sequence
  initial begin
    // Initialize
    reset_dut();
    
    // Run tests
    test_master2_granted_with_request();
    reset_dut();
    
    test_master2_granted_request_released();
    reset_dut();
    
    test_grant_acquisition();
    reset_dut();
    
    test_grant_retention_under_contention();
    reset_dut();
    
    test_grant_release();
    
    // All tests passed
    $display("PASS: [REQ_GRANT_MASTER2]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER2 =====
module tb_REQ_OUTPUT_MUX_MASTER2;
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
  
  // Task to wait for grant and check mux output
  task check_master2_mux;
    input [7:0] expected_addr;
    input [7:0] expected_data;
    input expected_stb;
    input expected_we;
    input [7:0] test_addr;
    input [7:0] test_data;
    input test_stb;
    input test_we;
    input string test_name;
    begin
      // Set master2 inputs
      addr2_i = test_addr;
      data2_i = test_data;
      stb2_i = test_stb;
      we2_i = test_we;
      
      // Wait for grant to be asserted (state machine transition)
      @(posedge clk);
      #1;
      if (gnt2 !== 1'b1) begin
        // Wait one more cycle for state transition
        @(posedge clk);
        #1;
      end
      
      // Check grant
      if (gnt2 !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: gnt2 not asserted", test_name); end
      if (gnt0 !== 1'b0 || gnt1 !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: other grants asserted", test_name); end
      
      // Check outputs
      if (addr_o !== expected_addr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: addr_o mismatch. Expected %0h, got %0h", test_name, expected_addr, addr_o); end
      if (data_o !== expected_data)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: data_o mismatch. Expected %0h, got %0h", test_name, expected_data, data_o); end
      if (stb_o !== expected_stb)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: stb_o mismatch. Expected %0b, got %0b", test_name, expected_stb, stb_o); end
      if (we_o !== expected_we)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: we_o mismatch. Expected %0b, got %0b", test_name, expected_we, we_o); end
    end
  endtask
  
  // Test sequence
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
    
    // Reset sequence
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
    @(posedge clk);
    #1;
    
    // Test 1: mux_selects_master2 - basic address/data forwarding
    req2 = 1;
    addr2_i = 8'hA5;
    data2_i = 8'h5A;
    stb2_i = 0;
    we2_i = 0;
    
    // Wait for grant (may take 1-2 clock cycles)
    @(posedge clk);
    #1;
    if (gnt2 !== 1'b1) begin
      @(posedge clk);
      #1;
    end
    
    // Check grant
    if (gnt2 !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] mux_selects_master2: gnt2 not asserted"); end
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] mux_selects_master2: other grants asserted"); end
    
    // Check mux output
    check_master2_mux(8'hA5, 8'h5A, 0, 0, 8'hA5, 8'h5A, 0, 0, "mux_selects_master2");
    
    // Test 2: mux_selects_master2_with_strobe - strobe forwarding
    stb2_i = 1;
    @(posedge clk);
    #1;
    check_master2_mux(8'hA5, 8'h5A, 1, 0, 8'hA5, 8'h5A, 1, 0, "mux_selects_master2_with_strobe");
    
    // Test 3: mux_selects_master2_write - write enable forwarding
    we2_i = 1;
    @(posedge clk);
    #1;
    check_master2_mux(8'hA5, 8'h5A, 1, 1, 8'hA5, 8'h5A, 1, 1, "mux_selects_master2_write");
    
    // Test 4: distinct_master_data - verify master2 data is distinct from others
    // Change master0 and master1 data to different values
    addr0_i = 8'h11;
    data0_i = 8'h22;
    stb0_i = 1;
    we0_i = 1;
    addr1_i = 8'h33;
    data1_i = 8'h44;
    stb1_i = 1;
    we1_i = 1;
    
    // Keep master2 active with different values
    addr2_i = 8'h77;
    data2_i = 8'h88;
    stb2_i = 1;
    we2_i = 1;
    
    @(posedge clk);
    #1;
    
    // Verify master2's distinct values are forwarded
    check_master2_mux(8'h77, 8'h88, 1, 1, 8'h77, 8'h88, 1, 1, "distinct_master_data");
    
    // Verify master0 and master1 values are NOT forwarded
    if (addr_o === 8'h11 || addr_o === 8'h33)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] distinct_master_data: wrong address forwarded"); end
    if (data_o === 8'h22 || data_o === 8'h44)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] distinct_master_data: wrong data forwarded"); end
    
    // Test with different data values while master2 still granted
    addr2_i = 8'hC3;
    data2_i = 8'h3C;
    stb2_i = 0;
    we2_i = 0;
    @(posedge clk);
    #1;
    check_master2_mux(8'hC3, 8'h3C, 0, 0, 8'hC3, 8'h3C, 0, 0, "distinct_master_data_update");
    
    // Complete the transaction
    req2 = 0;
    @(posedge clk);
    #1;
    @(posedge clk);
    #1;
    
    // Verify grant deasserted
    if (gnt2 !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] grant not deasserted after request removal"); end
    
    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Combined Top-Level Runner =====
module wishbonearb_combined_tb;
    tb_REQ_GRANT_MASTER0 u_REQ_GRANT_MASTER0();
    tb_REQ_GRANT_MASTER2 u_REQ_GRANT_MASTER2();
    tb_REQ_OUTPUT_MUX_MASTER2 u_REQ_OUTPUT_MUX_MASTER2();

    initial begin
        wait (u_REQ_GRANT_MASTER0.__req_done && u_REQ_GRANT_MASTER2.__req_done && u_REQ_OUTPUT_MUX_MASTER2.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
