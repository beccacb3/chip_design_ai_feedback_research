`timescale 1ns/1ps

module tb_REQ_OUTPUT_MUX_MASTER2;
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
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: gnt2 not asserted", test_name);
      if (gnt0 !== 1'b0 || gnt1 !== 1'b0)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: other grants asserted", test_name);
      
      // Check outputs
      if (addr_o !== expected_addr)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: addr_o mismatch. Expected %0h, got %0h", test_name, expected_addr, addr_o);
      if (data_o !== expected_data)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: data_o mismatch. Expected %0h, got %0h", test_name, expected_data, data_o);
      if (stb_o !== expected_stb)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: stb_o mismatch. Expected %0b, got %0b", test_name, expected_stb, stb_o);
      if (we_o !== expected_we)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] %s: we_o mismatch. Expected %0b, got %0b", test_name, expected_we, we_o);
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
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] mux_selects_master2: gnt2 not asserted");
    if (gnt0 !== 1'b0 || gnt1 !== 1'b0)
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] mux_selects_master2: other grants asserted");
    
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
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] distinct_master_data: wrong address forwarded");
    if (data_o === 8'h22 || data_o === 8'h44)
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] distinct_master_data: wrong data forwarded");
    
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
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] grant not deasserted after request removal");
    
    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    $finish;
  end
  
endmodule
