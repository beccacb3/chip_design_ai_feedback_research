`timescale 1ns/1ps

module tb_REQ_OUTPUT_MUX_MASTER2;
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
  
  // Task to check master2 mux output
  task check_master2_mux;
    input [7:0] expected_addr;
    input [7:0] expected_data;
    input expected_stb;
    input expected_we;
    input [31:0] test_id;
    begin
      if (addr_o !== expected_addr)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: addr_o mismatch. Expected %h, got %h", test_id, expected_addr, addr_o);
      if (data_o !== expected_data)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: data_o mismatch. Expected %h, got %h", test_id, expected_data, data_o);
      if (stb_o !== expected_stb)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: stb_o mismatch. Expected %b, got %b", test_id, expected_stb, stb_o);
      if (we_o !== expected_we)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: we_o mismatch. Expected %b, got %b", test_id, expected_we, we_o);
    end
  endtask
  
  // Task to reset DUT
  task reset_dut;
    begin
      rst = 1;
      req0 = 0; req1 = 0; req2 = 0;
      addr0_i = 8'h00; addr1_i = 8'h00; addr2_i = 8'h00;
      data0_i = 8'h00; data1_i = 8'h00; data2_i = 8'h00;
      stb0_i = 0; stb1_i = 0; stb2_i = 0;
      we0_i = 0; we1_i = 0; we2_i = 0;
      @(posedge clk);
      #1;
      rst = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Task to wait for a specific grant with timeout
  task wait_for_grant;
    input [31:0] master_id;
    input [31:0] test_id;
    begin
      integer wait_count;
      wait_count = 0;
      while (wait_count < 10) begin
        @(posedge clk);
        #1;
        if ((master_id == 0 && gnt0 === 1'b1) ||
            (master_id == 1 && gnt1 === 1'b1) ||
            (master_id == 2 && gnt2 === 1'b1))
          break;
        wait_count = wait_count + 1;
      end
      
      if (master_id == 0 && gnt0 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: gnt0 not asserted after timeout", test_id);
      if (master_id == 1 && gnt1 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: gnt1 not asserted after timeout", test_id);
      if (master_id == 2 && gnt2 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: gnt2 not asserted after timeout", test_id);
      
      // Check only one grant is asserted
      if (gnt0 + gnt1 + gnt2 !== 1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: Multiple grants asserted", test_id);
    end
  endtask
  
  // Task to grant master2 and check mux
  task grant_master2_and_check;
    input [7:0] test_addr;
    input [7:0] test_data;
    input test_stb;
    input test_we;
    input [31:0] test_id;
    begin
      // Set master2 inputs
      addr2_i = test_addr;
      data2_i = test_data;
      stb2_i = test_stb;
      we2_i = test_we;
      
      // Request master2
      req2 = 1;
      
      // Wait for grant
      wait_for_grant(2, test_id);
      
      // Check mux outputs
      check_master2_mux(test_addr, test_data, test_stb, test_we, test_id);
      
      // Release request
      req2 = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize all signals
    rst = 0;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 8'h00; addr1_i = 8'h00; addr2_i = 8'h00;
    data0_i = 8'h00; data1_i = 8'h00; data2_i = 8'h00;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    
    // Reset DUT
    reset_dut();
    
    // Test 1: mux_selects_master2 - basic address/data forwarding
    grant_master2_and_check(8'hA5, 8'h5A, 1'b0, 1'b0, 1);
    
    // Test 2: mux_selects_master2_with_strobe - strobe signal forwarding
    grant_master2_and_check(8'h3C, 8'hC3, 1'b1, 1'b0, 2);
    
    // Test 3: mux_selects_master2_write - write enable forwarding
    grant_master2_and_check(8'hF0, 8'h0F, 1'b1, 1'b1, 3);
    
    // Test 4: distinct_master_data - verify master2 data is distinct from others
    begin
      // Set different data for all masters
      addr0_i = 8'h11; data0_i = 8'hAA;
      addr1_i = 8'h22; data1_i = 8'hBB;
      addr2_i = 8'h33; data2_i = 8'hCC;
      stb0_i = 0; stb1_i = 0; stb2_i = 1;
      we0_i = 0; we1_i = 0; we2_i = 1;
      
      // Request master2
      req2 = 1;
      
      // Wait for grant
      wait_for_grant(2, 4);
      
      // Check mux outputs - should be master2's values
      check_master2_mux(8'h33, 8'hCC, 1'b1, 1'b1, 4);
      
      // Release request
      req2 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 5: Verify master2 mux after other masters have been serviced
    begin
      // First service master0
      addr0_i = 8'h10; data0_i = 8'h01;
      stb0_i = 1; we0_i = 0;
      req0 = 1;
      
      // Wait for master0 grant
      wait_for_grant(0, 5);
      
      // Check master0 mux briefly
      if (addr_o !== 8'h10 || data_o !== 8'h01 || stb_o !== 1'b1 || we_o !== 1'b0)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test 5: master0 mux incorrect");
      
      req0 = 0;
      @(posedge clk);
      #1;
      
      // Then service master2
      addr2_i = 8'h99; data2_i = 8'h66;
      stb2_i = 1; we2_i = 1;
      req2 = 1;
      
      // Wait for grant
      wait_for_grant(2, 5);
      
      // Check mux outputs
      check_master2_mux(8'h99, 8'h66, 1'b1, 1'b1, 5);
      
      req2 = 0;
      @(posedge clk);
      #1;
    end
    
    // Test 6: Verify master2 mux with all zeros
    grant_master2_and_check(8'h00, 8'h00, 1'b0, 1'b0, 6);
    
    // Test 7: Verify master2 mux with all ones
    grant_master2_and_check(8'hFF, 8'hFF, 1'b1, 1'b1, 7);
    
    // Test 8: Verify master2 mux with alternating pattern
    grant_master2_and_check(8'hAA, 8'h55, 1'b1, 1'b0, 8);
    
    // Test 9: Verify master2 mux with different strobe/we combinations
    grant_master2_and_check(8'h12, 8'h34, 1'b0, 1'b1, 9);
    grant_master2_and_check(8'h56, 8'h78, 1'b1, 1'b0, 10);
    grant_master2_and_check(8'h9A, 8'hBC, 1'b1, 1'b1, 11);
    
    // Test 10: Verify master2 mux after reset
    reset_dut();
    grant_master2_and_check(8'hDE, 8'hAD, 1'b1, 1'b1, 12);
    
    // All tests passed
    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #10000;
    $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Simulation timeout");
  end

endmodule
