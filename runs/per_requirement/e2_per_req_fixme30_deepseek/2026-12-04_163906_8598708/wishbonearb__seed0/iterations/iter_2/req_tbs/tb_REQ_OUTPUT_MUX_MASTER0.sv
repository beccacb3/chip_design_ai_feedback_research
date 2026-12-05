`timescale 1ns/1ps

module tb_REQ_OUTPUT_MUX_MASTER0;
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
      @(posedge clk);
      #1;
      // Wait additional cycles for state machine to settle in REQ_0
      @(posedge clk);
      #1;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Task to wait for grant with timeout
  task wait_for_grant;
    input logic expected_gnt;
    input string test_name;
    begin
      integer wait_count;
      wait_count = 0;
      // Wait up to 10 clock cycles for grant
      while (wait_count < 10) begin
        @(posedge clk);
        #1;
        if (expected_gnt === 1'b1) begin
          if (gnt0 === 1'b1) return;
        end
        else if (expected_gnt === 1'b0) begin
          if (gnt0 === 1'b0) return;
        end
        wait_count = wait_count + 1;
      end
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: grant timeout", test_name);
    end
  endtask
  
  // Task to check master0 output mux
  task check_master0_output;
    input [7:0] expected_addr;
    input [7:0] expected_data;
    input expected_stb;
    input expected_we;
    input string test_name;
    begin
      if (addr_o !== expected_addr)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: addr_o mismatch. Expected %0h, got %0h", test_name, expected_addr, addr_o);
      if (data_o !== expected_data)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: data_o mismatch. Expected %0h, got %0h", test_name, expected_data, data_o);
      if (stb_o !== expected_stb)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: stb_o mismatch. Expected %0b, got %0b", test_name, expected_stb, stb_o);
      if (we_o !== expected_we)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: we_o mismatch. Expected %0b, got %0b", test_name, expected_we, we_o);
    end
  endtask
  
  // Test scenario: mux_selects_master0
  task test_mux_selects_master0;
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
      wait_for_grant(1'b1, "mux_selects_master0");
      
      if (gnt0 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] mux_selects_master0: gnt0 not asserted");
      
      check_master0_output(8'hA5, 8'h5A, 0, 0, "mux_selects_master0");
      
      // Release request
      req0 = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Test scenario: mux_selects_master0_with_strobe
  task test_mux_selects_master0_with_strobe;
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
      wait_for_grant(1'b1, "mux_selects_master0_with_strobe");
      
      if (gnt0 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] mux_selects_master0_with_strobe: gnt0 not asserted");
      
      check_master0_output(8'h3C, 8'hC3, 1, 0, "mux_selects_master0_with_strobe");
      
      // Release request
      req0 = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Test scenario: mux_selects_master0_write
  task test_mux_selects_master0_write;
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
      wait_for_grant(1'b1, "mux_selects_master0_write");
      
      if (gnt0 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] mux_selects_master0_write: gnt0 not asserted");
      
      check_master0_output(8'h7E, 8'hE7, 1, 1, "mux_selects_master0_write");
      
      // Release request
      req0 = 0;
      @(posedge clk);
      #1;
    end
  endtask
  
  // Test scenario: distinct_master_data
  task test_distinct_master_data;
    begin
      integer wait_count;
      logic found_grant;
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
      wait_for_grant(1'b1, "distinct_master_data");
      
      if (gnt0 !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] distinct_master_data: gnt0 not asserted");
      
      // Verify master0 data is forwarded, not others
      check_master0_output(8'h11, 8'hAA, 1, 1, "distinct_master_data");
      
      // Release master0 request
      req0 = 0;
      @(posedge clk);
      #1;
      
      // Wait for master1 grant
      wait_count = 0;
      found_grant = 0;
      while (wait_count < 10 && !found_grant) begin
        @(posedge clk);
        #1;
        if (gnt1 === 1'b1) found_grant = 1;
        wait_count = wait_count + 1;
      end
      if (!found_grant)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] distinct_master_data: gnt1 not asserted after master0 release");
      
      // Verify master1 data is forwarded
      if (addr_o !== 8'h22 || data_o !== 8'hBB || stb_o !== 1'b1 || we_o !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] distinct_master_data: master1 outputs incorrect");
      
      // Release master1 request
      req1 = 0;
      @(posedge clk);
      #1;
      
      // Wait for master2 grant
      wait_count = 0;
      found_grant = 0;
      while (wait_count < 10 && !found_grant) begin
        @(posedge clk);
        #1;
        if (gnt2 === 1'b1) found_grant = 1;
        wait_count = wait_count + 1;
      end
      if (!found_grant)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] distinct_master_data: gnt2 not asserted after master1 release");
      
      // Verify master2 data is forwarded
      if (addr_o !== 8'h33 || data_o !== 8'hCC || stb_o !== 1'b1 || we_o !== 1'b1)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] distinct_master_data: master2 outputs incorrect");
      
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
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #2000;
    $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] Testbench timeout");
  end

endmodule
