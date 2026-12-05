module tb_REQ_OUTPUT_MUX_MASTER0;
  // DUT signals
  logic clk, rst;
  logic [7:0] addr0_i, data0_i, addr1_i, data1_i, addr2_i, data2_i;
  logic stb0_i, we0_i, req0, gnt0;
  logic stb1_i, we1_i, req1, gnt1;
  logic stb2_i, we2_i, req2, gnt2;
  logic [7:0] addr_o, data_o;
  logic stb_o, we_o;

  // DUT instantiation
  wishboneArb dut (
    .clk(clk), .rst(rst),
    .addr0_i(addr0_i), .data0_i(data0_i), .stb0_i(stb0_i), .we0_i(we0_i), .req0(req0), .gnt0(gnt0),
    .addr1_i(addr1_i), .data1_i(data1_i), .stb1_i(stb1_i), .we1_i(we1_i), .req1(req1), .gnt1(gnt1),
    .addr2_i(addr2_i), .data2_i(data2_i), .stb2_i(stb2_i), .we2_i(we2_i), .req2(req2), .gnt2(gnt2),
    .addr_o(addr_o), .data_o(data_o), .stb_o(stb_o), .we_o(we_o)
  );

  // Clock generation
  localparam CLK_PERIOD = 10;
  initial clk = 0;
  always #(CLK_PERIOD/2) clk = ~clk;

  // Task to apply reset
  task apply_reset();
    rst = 1;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 0; data0_i = 0; stb0_i = 0; we0_i = 0;
    addr1_i = 0; data1_i = 0; stb1_i = 0; we1_i = 0;
    addr2_i = 0; data2_i = 0; stb2_i = 0; we2_i = 0;
    @(posedge clk);
    #1;
    rst = 0;
    // Wait for reset to propagate and state machine to settle
    @(posedge clk);
    #1;
    @(posedge clk);
    #1;
  endtask

  // Task to wait for grant with timeout
  task wait_for_grant(input logic [1:0] master);
    int timeout_count;
    logic grant_found;
    timeout_count = 0;
    grant_found = 0;
    // Wait until the corresponding grant is asserted or timeout
    while (timeout_count < 20 && !grant_found) begin
      case (master)
        2'b00: if (gnt0 == 1) grant_found = 1;
        2'b01: if (gnt1 == 1) grant_found = 1;
        2'b10: if (gnt2 == 1) grant_found = 1;
      endcase
      if (!grant_found) begin
        @(posedge clk);
        #1;
        timeout_count++;
      end
    end
    // Check if timeout occurred
    if (!grant_found) begin
      case (master)
        2'b00: $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] Timeout waiting for gnt0");
        2'b01: $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] Timeout waiting for gnt1");
        2'b10: $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] Timeout waiting for gnt2");
      endcase
    end
    #1; // settle
  endtask

  // Task to check master0 output mux
  task check_master0_mux(input [7:0] exp_addr, input [7:0] exp_data, input exp_stb, input exp_we);
    if (addr_o !== exp_addr)
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o mismatch: expected %0h, got %0h", exp_addr, addr_o);
    if (data_o !== exp_data)
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] data_o mismatch: expected %0h, got %0h", exp_data, data_o);
    if (stb_o !== exp_stb)
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o mismatch: expected %0b, got %0b", exp_stb, stb_o);
    if (we_o !== exp_we)
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o mismatch: expected %0b, got %0b", exp_we, we_o);
  endtask

  // Test scenarios
  initial begin
    // Scenario: mux_selects_master0
    apply_reset();
    // Set master0 request with distinct values
    addr0_i = 8'hA5; data0_i = 8'h5A; stb0_i = 0; we0_i = 0;
    req0 = 1;
    @(posedge clk); #1;
    wait_for_grant(2'b00);
    check_master0_mux(8'hA5, 8'h5A, 0, 0);
    // Release request
    req0 = 0;
    @(posedge clk); #1;
    @(posedge clk); #1;

    // Scenario: mux_selects_master0_with_strobe
    apply_reset();
    addr0_i = 8'h33; data0_i = 8'hCC; stb0_i = 1; we0_i = 0;
    req0 = 1;
    @(posedge clk); #1;
    wait_for_grant(2'b00);
    check_master0_mux(8'h33, 8'hCC, 1, 0);
    req0 = 0;
    @(posedge clk); #1;
    @(posedge clk); #1;

    // Scenario: mux_selects_master0_write
    apply_reset();
    addr0_i = 8'h12; data0_i = 8'h34; stb0_i = 1; we0_i = 1;
    req0 = 1;
    @(posedge clk); #1;
    wait_for_grant(2'b00);
    check_master0_mux(8'h12, 8'h34, 1, 1);
    req0 = 0;
    @(posedge clk); #1;
    @(posedge clk); #1;

    // Scenario: distinct_master_data
    // Verify that when master0 is granted, its data is forwarded even if other masters have different data
    apply_reset();
    addr0_i = 8'h01; data0_i = 8'h02; stb0_i = 0; we0_i = 0;
    addr1_i = 8'hFF; data1_i = 8'hEE; stb1_i = 1; we1_i = 1;
    addr2_i = 8'h11; data2_i = 8'h22; stb2_i = 1; we2_i = 1;
    req0 = 1; req1 = 1; req2 = 1;
    @(posedge clk); #1;
    wait_for_grant(2'b00);
    check_master0_mux(8'h01, 8'h02, 0, 0);
    // Ensure only gnt0 is asserted
    if (gnt1 !== 0 || gnt2 !== 0)
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] Multiple grants asserted when master0 should be selected");
    req0 = 0; req1 = 0; req2 = 0;
    @(posedge clk); #1;
    @(posedge clk); #1;

    $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
    $finish;
  end

endmodule
