`timescale 1ns/1ps

module tb_REQ_OUTPUT_MUX_MASTER1;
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
    .addr0_i(addr0_i), .data0_i(data0_i), .stb0_i(stb0_i), .we0_i(we0_i), .req0(req0), .gnt0(gnt0),
    .addr1_i(addr1_i), .data1_i(data1_i), .stb1_i(stb1_i), .we1_i(we1_i), .req1(req1), .gnt1(gnt1),
    .addr2_i(addr2_i), .data2_i(data2_i), .stb2_i(stb2_i), .we2_i(we2_i), .req2(req2), .gnt2(gnt2),
    .addr_o(addr_o), .data_o(data_o), .stb_o(stb_o), .we_o(we_o)
  );
  
  // Clock generation
  initial clk = 0;
  always #5 clk = ~clk;
  
  // Task to check master1 output mux
  task check_master1_output;
    input [7:0] expected_addr;
    input [7:0] expected_data;
    input expected_stb;
    input expected_we;
    input [31:0] test_id;
    begin
      if (addr_o !== expected_addr)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test %0d: addr_o mismatch. Expected %h, got %h", test_id, expected_addr, addr_o);
      if (data_o !== expected_data)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test %0d: data_o mismatch. Expected %h, got %h", test_id, expected_data, data_o);
      if (stb_o !== expected_stb)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test %0d: stb_o mismatch. Expected %b, got %b", test_id, expected_stb, stb_o);
      if (we_o !== expected_we)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test %0d: we_o mismatch. Expected %b, got %b", test_id, expected_we, we_o);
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
  
  // Task to wait for master1 grant (3 clock cycles from REQ_0)
  task wait_for_master1_grant;
    begin
      // Cycle 1: REQ_0 -> REQ_1 (no request in REQ_0)
      @(posedge clk);
      #1;
      // Cycle 2: REQ_1 -> GNT_1 (request detected)
      @(posedge clk);
      #1;
      // Cycle 3: GNT_1 state active
      @(posedge clk);
      #1;
    end
  endtask
  
  // Task to grant master1 and check output
  task test_master1_grant;
    input [7:0] test_addr;
    input [7:0] test_data;
    input test_stb;
    input test_we;
    input [31:0] test_id;
    begin
      // Setup master1 inputs
      addr1_i = test_addr;
      data1_i = test_data;
      stb1_i = test_stb;
      we1_i = test_we;
      
      // Request bus access
      req1 = 1;
      // Wait for state machine to reach GNT_1
      wait_for_master1_grant();
      
      // Check grant and output
      if (gnt1 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test %0d: gnt1 not asserted", test_id);
      if (gnt0 !== 1'b0 || gnt2 !== 1'b0)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test %0d: Other grants asserted", test_id);
      
      check_master1_output(test_addr, test_data, test_stb, test_we, test_id);
      
      // Release request
      req1 = 0;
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
    
    // Test 1: mux_selects_master1 - Basic address/data forwarding
    test_master1_grant(8'hA5, 8'h5A, 1'b0, 1'b0, 1);
    
    // Test 2: mux_selects_master1_with_strobe - Strobe signal forwarding
    test_master1_grant(8'h3C, 8'hC3, 1'b1, 1'b0, 2);
    
    // Test 3: mux_selects_master1_write - Write enable forwarding
    test_master1_grant(8'hF0, 8'h0F, 1'b1, 1'b1, 3);
    
    // Test 4: distinct_master_data - Verify master1 data is distinct from others
    begin
      // Setup all masters with different data
      addr0_i = 8'h11; data0_i = 8'hAA; stb0_i = 0; we0_i = 0;
      addr1_i = 8'h22; data1_i = 8'hBB; stb1_i = 0; we1_i = 0;
      addr2_i = 8'h33; data2_i = 8'hCC; stb2_i = 0; we2_i = 0;
      
      // Request from master1 only
      req1 = 1;
      // Wait for state machine to reach GNT_1
      wait_for_master1_grant();
      
      // Check that master1's data is forwarded, not others
      if (gnt1 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 4: gnt1 not asserted");
      if (addr_o !== 8'h22)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 4: addr_o mismatch. Expected 22, got %h", addr_o);
      if (data_o !== 8'hBB)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 4: data_o mismatch. Expected BB, got %h", data_o);
      if (stb_o !== 1'b0)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 4: stb_o mismatch");
      if (we_o !== 1'b0)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 4: we_o mismatch");
      
      // Release request
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 5: Verify master1 output persists while request held
    begin
      addr1_i = 8'h77; data1_i = 8'h88; stb1_i = 1; we1_i = 1;
      req1 = 1;
      // Wait for grant
      wait_for_master1_grant();
      
      // Check output after first cycle
      check_master1_output(8'h77, 8'h88, 1'b1, 1'b1, 5);
      
      // Hold request for another cycle
      @(posedge clk);
      #1;
      
      // Check output still correct
      check_master1_output(8'h77, 8'h88, 1'b1, 1'b1, 5);
      
      // Release request
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 6: Verify master1 output after other masters request
    begin
      // Setup master1 with specific values
      addr1_i = 8'h99; data1_i = 8'h66; stb1_i = 1; we1_i = 0;
      
      // Request from all masters, master1 should win (priority)
      req0 = 0; req1 = 1; req2 = 0;
      // Wait for grant
      wait_for_master1_grant();
      
      // Check master1 granted and output correct
      if (gnt1 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 6: gnt1 not asserted");
      check_master1_output(8'h99, 8'h66, 1'b1, 1'b0, 6);
      
      // Release request
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 7: Verify master1 output after master0 and master2 requests
    begin
      // Setup master1 with specific values
      addr1_i = 8'h12; data1_i = 8'h34; stb1_i = 0; we1_i = 1;
      
      // Request from master1 and master2 (master1 has higher priority)
      req0 = 0; req1 = 1; req2 = 1;
      // Wait for grant
      wait_for_master1_grant();
      
      // Check master1 granted and output correct
      if (gnt1 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 7: gnt1 not asserted");
      check_master1_output(8'h12, 8'h34, 1'b0, 1'b1, 7);
      
      // Release request
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 8: Verify master1 output after master0 request (master0 has higher priority)
    begin
      // Setup master1 with specific values
      addr1_i = 8'hAB; data1_i = 8'hCD; stb1_i = 1; we1_i = 1;
      
      // Request from master0 and master1 (master0 should win)
      req0 = 1; req1 = 1; req2 = 0;
      // Wait for master0 grant (2 cycles from REQ_0)
      @(posedge clk);
      #1;
      @(posedge clk);
      #1;
      
      // Check master0 granted, not master1
      if (gnt0 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 8: gnt0 not asserted");
      if (gnt1 !== 1'b0)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 8: gnt1 should not be asserted");
      
      // Release master0 request
      req0 = 0;
      @(posedge clk);
      #1;
      
      // Now master1 should get grant (after state machine cycles)
      // Cycle 1: GNT_0 -> REQ_0 (no request)
      // Cycle 2: REQ_0 -> REQ_1 (request detected)
      // Cycle 3: REQ_1 -> GNT_1
      @(posedge clk);
      #1;
      @(posedge clk);
      #1;
      @(posedge clk);
      #1;
      
      if (gnt1 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 8: gnt1 not asserted after master0 release");
      check_master1_output(8'hAB, 8'hCD, 1'b1, 1'b1, 8);
      
      // Release request
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 9: Verify master1 output after reset
    begin
      // Setup master1 with specific values
      addr1_i = 8'h55; data1_i = 8'hAA; stb1_i = 1; we1_i = 1;
      
      // Request from master1
      req1 = 1;
      // Wait for grant
      wait_for_master1_grant();
      
      // Check master1 granted
      if (gnt1 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 9: gnt1 not asserted");
      check_master1_output(8'h55, 8'hAA, 1'b1, 1'b1, 9);
      
      // Apply reset
      rst = 1;
      @(posedge clk);
      #1;
      
      // Check grants deasserted
      if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 9: Grants not deasserted after reset");
      
      // Release reset
      rst = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 10: Verify master1 output with all signals high
    begin
      addr1_i = 8'hFF; data1_i = 8'hFF; stb1_i = 1; we1_i = 1;
      req1 = 1;
      // Wait for grant
      wait_for_master1_grant();
      
      check_master1_output(8'hFF, 8'hFF, 1'b1, 1'b1, 10);
      
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 11: Verify master1 output with all signals low
    begin
      addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0;
      req1 = 1;
      // Wait for grant
      wait_for_master1_grant();
      
      check_master1_output(8'h00, 8'h00, 1'b0, 1'b0, 11);
      
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 12: Verify master1 output with random values
    begin
      addr1_i = 8'h4D; data1_i = 8'hB2; stb1_i = 1; we1_i = 0;
      req1 = 1;
      // Wait for grant
      wait_for_master1_grant();
      
      check_master1_output(8'h4D, 8'hB2, 1'b1, 1'b0, 12);
      
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 13: Verify master1 output with alternating values
    begin
      // First grant
      addr1_i = 8'h01; data1_i = 8'h02; stb1_i = 0; we1_i = 1;
      req1 = 1;
      // Wait for grant
      wait_for_master1_grant();
      check_master1_output(8'h01, 8'h02, 1'b0, 1'b1, 13);
      
      // Change inputs while still granted
      addr1_i = 8'h03; data1_i = 8'h04; stb1_i = 1; we1_i = 0;
      @(posedge clk);
      #1;
      check_master1_output(8'h03, 8'h04, 1'b1, 1'b0, 13);
      
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 14: Verify master1 output after master2 grant
    begin
      // First grant master2
      addr2_i = 8'h10; data2_i = 8'h20; stb2_i = 1; we2_i = 1;
      req2 = 1;
      // Wait for master2 grant (3 cycles from REQ_0: REQ_0->REQ_1->REQ_2->GNT_2)
      @(posedge clk);
      #1;
      @(posedge clk);
      #1;
      @(posedge clk);
      #1;
      
      if (gnt2 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 14: gnt2 not asserted");
      
      // Release master2
      req2 = 0;
      @(posedge clk);
      #1;
      
      // Now request master1
      addr1_i = 8'h30; data1_i = 8'h40; stb1_i = 0; we1_i = 0;
      req1 = 1;
      // Wait for master1 grant (GNT_2->REQ_0->REQ_1->GNT_1)
      @(posedge clk);
      #1;
      @(posedge clk);
      #1;
      @(posedge clk);
      #1;
      
      check_master1_output(8'h30, 8'h40, 1'b0, 1'b0, 14);
      
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 15: Verify master1 output with multiple cycles of grant
    begin
      addr1_i = 8'hAA; data1_i = 8'h55; stb1_i = 1; we1_i = 1;
      req1 = 1;
      
      // Wait for grant
      wait_for_master1_grant();
      
      // Hold grant for 3 cycles
      repeat (3) begin
        @(posedge clk);
        #1;
        check_master1_output(8'hAA, 8'h55, 1'b1, 1'b1, 15);
      end
      
      req1 = 0;
      @(posedge clk);
      #1;
    end
    
    // All tests passed
    $display("PASS: [REQ_OUTPUT_MUX_MASTER1]");
    $finish;
  end
  
endmodule
