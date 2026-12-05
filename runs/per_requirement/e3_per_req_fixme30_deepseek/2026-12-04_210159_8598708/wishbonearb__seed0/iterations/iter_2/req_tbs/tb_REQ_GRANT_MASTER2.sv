module tb_REQ_GRANT_MASTER2;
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
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - Expected gnt0=%0d gnt1=%0d gnt2=%0d, got gnt0=%0d gnt1=%0d gnt2=%0d", 
             msg, expected_gnt0, expected_gnt1, expected_gnt2, gnt0, gnt1, gnt2);
    end
  endtask
  
  // Check master2 outputs
  task check_master2_outputs(string msg);
    if (addr_o !== addr2_i) 
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - addr_o mismatch: expected %0d, got %0d", msg, addr2_i, addr_o);
    if (data_o !== data2_i) 
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - data_o mismatch: expected %0d, got %0d", msg, data2_i, data_o);
    if (stb_o !== stb2_i) 
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - stb_o mismatch: expected %0d, got %0d", msg, stb2_i, stb_o);
    if (we_o !== we2_i) 
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - we_o mismatch: expected %0d, got %0d", msg, we2_i, we_o);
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
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] %s - Master2 grant timeout after %0d cycles", msg, timeout_count);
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
    $finish;
  end
  
endmodule
