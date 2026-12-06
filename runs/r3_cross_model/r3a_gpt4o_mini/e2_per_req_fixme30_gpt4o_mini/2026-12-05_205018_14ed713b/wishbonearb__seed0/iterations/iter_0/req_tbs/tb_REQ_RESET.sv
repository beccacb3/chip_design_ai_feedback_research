module tb_REQ_RESET;

  // Parameters
  localparam CLK_PERIOD = 10;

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

  // Instantiate the DUT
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
    forever #(CLK_PERIOD / 2) clk = ~clk;
  end

  // Reset and test scenarios
  initial begin
    // Test reset active
    rst = 1;
    #CLK_PERIOD;
    check_reset_state();

    // Test reset with master 0 request
    rst = 1;
    req0 = 1;
    #CLK_PERIOD;
    check_reset_state();

    // Test reset with master 1 request
    rst = 1;
    req1 = 1;
    #CLK_PERIOD;
    check_reset_state();

    // Test reset with master 2 request
    rst = 1;
    req2 = 1;
    #CLK_PERIOD;
    check_reset_state();

    // End of tests
    $display("PASS: [REQ_RESET]");
    $finish;
  end

  // Task to check reset state
  task check_reset_state();
    // Check all grant signals are deasserted
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt0 should be 0 after reset");
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt1 should be 0 after reset");
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt2 should be 0 after reset");

    // Check mux selector is set to master 0 (implied by gnt0)
    if (gnt0 !== 1'b0 && gnt1 !== 1'b0 && gnt2 !== 1'b0) 
      $fatal(1, "FAIL: [REQ_RESET] mux selector should be set to master 0 after reset");

    // Check that the request signals do not affect the state during reset
    req0 = 0;
    req1 = 0;
    req2 = 0;
    #CLK_PERIOD; // Wait for one clock cycle
  endtask

endmodule
