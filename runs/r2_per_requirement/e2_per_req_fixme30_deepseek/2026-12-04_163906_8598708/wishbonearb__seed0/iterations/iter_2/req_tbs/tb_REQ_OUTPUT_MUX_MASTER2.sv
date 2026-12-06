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
  
  // Task to check master2 output mux
  task check_master2_output;
    input [7:0] expected_addr;
    input [7:0] expected_data;
    input expected_stb;
    input expected_we;
    input [7:0] test_id;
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
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: gnt2 not asserted after %0d cycles", test_id, wait_count);
      if (gnt0 !== 1'b0 || gnt1 !== 1'b0)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test %0d: Other grants asserted", test_id);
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
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test 09: gnt2 not asserted before release");
      
      req2 = 0;
      @(posedge clk);
      #1;
      
      if (gnt2 !== 1'b0)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Test 09: gnt2 not deasserted after request release");
    end
    
    // All tests passed
    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    $finish;
  end
  
endmodule
