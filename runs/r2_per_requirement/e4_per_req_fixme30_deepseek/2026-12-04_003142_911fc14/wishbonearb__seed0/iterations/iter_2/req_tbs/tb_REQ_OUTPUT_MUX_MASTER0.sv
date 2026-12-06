`timescale 1ns/1ps

module tb_REQ_OUTPUT_MUX_MASTER0;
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

  // Task to check master0 mux outputs
  task check_master0_mux;
    input [7:0] expected_addr;
    input [7:0] expected_data;
    input expected_stb;
    input expected_we;
    begin
      if (addr_o !== expected_addr)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o mismatch: expected %0h, got %0h", expected_addr, addr_o);
      if (data_o !== expected_data)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] data_o mismatch: expected %0h, got %0h", expected_data, data_o);
      if (stb_o !== expected_stb)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o mismatch: expected %0b, got %0b", expected_stb, stb_o);
      if (we_o !== expected_we)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o mismatch: expected %0b, got %0b", expected_we, we_o);
    end
  endtask

  // Task to wait for grant with timeout and check mux outputs
  task wait_for_grant_and_check;
    input [7:0] expected_addr;
    input [7:0] expected_data;
    input expected_stb;
    input expected_we;
    integer wait_count;
    begin
      wait_count = 0;
      // Poll for grant with timeout (max 10 clock cycles)
      while (!gnt0 && wait_count < 10) begin
        @(posedge clk);
        #1;
        wait_count = wait_count + 1;
      end
      if (!gnt0)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] Master0 not granted after %0d cycles", wait_count);
      check_master0_mux(expected_addr, expected_data, expected_stb, expected_we);
    end
  endtask

  // Task to release master0 and wait for deassertion
  task release_master0;
    begin
      req0 = 0;
      @(posedge clk);
      #1;
      if (gnt0)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] Grant not deasserted after request release");
    end
  endtask

  // Test procedure
  initial begin
    // Initialize all inputs
    rst = 1;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0; req0 = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0; req2 = 0;

    // Reset
    @(posedge clk);
    #1;
    if (gnt0 || gnt1 || gnt2)
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] Grants not deasserted after reset");
    rst = 0;
    @(negedge clk);
    #1;

    // Test 1: mux_selects_master0 - basic address/data forwarding
    addr0_i = 8'hA5; data0_i = 8'h5A; stb0_i = 1; we0_i = 0;
    addr1_i = 8'h11; data1_i = 8'h22; stb1_i = 0; we1_i = 0;
    addr2_i = 8'h33; data2_i = 8'h44; stb2_i = 0; we2_i = 0;
    req0 = 1; req1 = 0; req2 = 0;
    wait_for_grant_and_check(8'hA5, 8'h5A, 1'b1, 1'b0);
    release_master0;

    // Test 2: mux_selects_master0_with_strobe - strobe forwarding
    @(negedge clk);
    #1;
    addr0_i = 8'hC3; data0_i = 8'h3C; stb0_i = 1; we0_i = 0;
    req0 = 1;
    wait_for_grant_and_check(8'hC3, 8'h3C, 1'b1, 1'b0);
    release_master0;

    // Test 3: mux_selects_master0_write - write enable forwarding
    @(negedge clk);
    #1;
    addr0_i = 8'hF0; data0_i = 8'h0F; stb0_i = 1; we0_i = 1;
    req0 = 1;
    wait_for_grant_and_check(8'hF0, 8'h0F, 1'b1, 1'b1);
    release_master0;

    // Test 4: distinct_master_data - verify master0 data distinct from others
    @(negedge clk);
    #1;
    addr0_i = 8'hDE; data0_i = 8'hAD; stb0_i = 1; we0_i = 0;
    addr1_i = 8'hBE; data1_i = 8'hEF; stb1_i = 1; we1_i = 1;
    addr2_i = 8'hCA; data2_i = 8'hFE; stb2_i = 1; we2_i = 1;
    req0 = 1; req1 = 1; req2 = 1;
    wait_for_grant_and_check(8'hDE, 8'hAD, 1'b1, 1'b0);
    release_master0;

    $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
    $finish;
  end

endmodule
