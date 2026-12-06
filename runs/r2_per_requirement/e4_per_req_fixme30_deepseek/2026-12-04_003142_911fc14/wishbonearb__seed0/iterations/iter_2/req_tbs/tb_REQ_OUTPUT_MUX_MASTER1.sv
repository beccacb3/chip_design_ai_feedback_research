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
  
  // Task to apply reset and wait for DUT to settle into REQ_0 state
  task apply_reset;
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
      // Wait for DUT to enter REQ_0 state after reset deassertion
      @(posedge clk);
      #1;
      // Additional cycle to ensure state machine is in REQ_0
      @(posedge clk);
      #1;
    end
  endtask
  
  // Task to check master1 output mux
  task check_master1_mux;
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
  
  // Task to request master1 and wait for grant
  task request_master1;
    input [7:0] addr_val;
    input [7:0] data_val;
    input stb_val;
    input we_val;
    input [31:0] test_id;
    begin
      addr1_i = addr_val;
      data1_i = data_val;
      stb1_i = stb_val;
      we1_i = we_val;
      req1 = 1;
      // Wait for state machine to transition through REQ_0, REQ_1 to GNT_1
      // Need two clock edges: one to move from REQ_0 to REQ_1, another to GNT_1
      @(posedge clk);
      #1;
      @(posedge clk);
      #1;
      if (gnt1 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test %0d: gnt1 not asserted", test_id);
      check_master1_mux(addr_val, data_val, stb_val, we_val, test_id);
    end
  endtask
  
  // Test sequence
  initial begin
    // Initialize all signals
    clk = 0;
    rst = 0;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 0; addr1_i = 0; addr2_i = 0;
    data0_i = 0; data1_i = 0; data2_i = 0;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    
    // Test 1: mux_selects_master1 - basic address/data forwarding
    apply_reset();
    request_master1(8'hA5, 8'h3C, 1'b0, 1'b0, 1);
    
    // Test 2: mux_selects_master1_with_strobe - strobe forwarding
    // Change strobe while still granted
    stb1_i = 1;
    @(posedge clk);
    #1;
    check_master1_mux(8'hA5, 8'h3C, 1'b1, 1'b0, 2);
    
    // Test 3: mux_selects_master1_write - write enable forwarding
    we1_i = 1;
    @(posedge clk);
    #1;
    check_master1_mux(8'hA5, 8'h3C, 1'b1, 1'b1, 3);
    
    // Test 4: distinct_master_data - verify different data values
    // Change data and address while still granted
    addr1_i = 8'h5A;
    data1_i = 8'hC3;
    @(posedge clk);
    #1;
    check_master1_mux(8'h5A, 8'hC3, 1'b1, 1'b1, 4);
    
    // Test 5: Verify master1 outputs are not affected by other masters
    // Change other master inputs while master1 still granted
    addr0_i = 8'h11;
    data0_i = 8'h22;
    stb0_i = 1;
    we0_i = 1;
    addr2_i = 8'h33;
    data2_i = 8'h44;
    stb2_i = 1;
    we2_i = 1;
    @(posedge clk);
    #1;
    check_master1_mux(8'h5A, 8'hC3, 1'b1, 1'b1, 5);
    
    // Test 6: Verify outputs remain stable while request held
    // Keep master1 request active and check outputs remain
    @(posedge clk);
    #1;
    check_master1_mux(8'h5A, 8'hC3, 1'b1, 1'b1, 6);
    
    // Test 7: Verify deassertion of grant when request removed
    req1 = 0;
    @(posedge clk);
    #1;
    if (gnt1 !== 1'b0)
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Test 7: gnt1 not deasserted after request removal");
    
    // Test 8: Verify master1 can be re-granted with new data
    // Set new master1 data and request again
    request_master1(8'hDE, 8'hAD, 1'b0, 1'b0, 8);
    
    // Test 9: Verify output mux with all signals high
    addr1_i = 8'hFF;
    data1_i = 8'hFF;
    stb1_i = 1;
    we1_i = 1;
    @(posedge clk);
    #1;
    check_master1_mux(8'hFF, 8'hFF, 1'b1, 1'b1, 9);
    
    // Test 10: Verify output mux with all signals low
    addr1_i = 8'h00;
    data1_i = 8'h00;
    stb1_i = 0;
    we1_i = 0;
    @(posedge clk);
    #1;
    check_master1_mux(8'h00, 8'h00, 1'b0, 1'b0, 10);
    
    // Cleanup
    req1 = 0;
    @(posedge clk);
    #1;
    
    $display("PASS: [REQ_OUTPUT_MUX_MASTER1]");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Simulation timeout");
  end

endmodule
