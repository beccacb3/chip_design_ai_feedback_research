`timescale 1ns/1ps

module tb_REQ_OUTPUT_MUX_MASTER1;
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
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master1 not granted within timeout");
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
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch: expected %h, got %h", exp_addr, addr_o);
      if (data_o !== exp_data)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch: expected %h, got %h", exp_data, data_o);
      if (stb_o !== exp_stb)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch: expected %b, got %b", exp_stb, stb_o);
      if (we_o !== exp_we)
        $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch: expected %b, got %b", exp_we, we_o);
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
    $finish;
  end

endmodule
