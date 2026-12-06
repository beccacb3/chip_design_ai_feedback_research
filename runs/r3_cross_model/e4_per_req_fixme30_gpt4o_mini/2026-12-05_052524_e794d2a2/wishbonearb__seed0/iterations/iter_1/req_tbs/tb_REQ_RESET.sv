module tb_REQ_RESET;

  // Parameters
  localparam CLK_PERIOD = 10;

  // DUT Signals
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

  // Test procedure
  initial begin
    // Test reset behavior
    reset_active();
    reset_active_with_master0_request();
    reset_active_with_master1_request();
    reset_active_with_master2_request();
    
    $display("PASS: [REQ_RESET]");
    $finish;
  end

  // Task to check reset behavior
  task reset_active();
    // Apply reset
    rst = 1;
    #(CLK_PERIOD);
    rst = 0;
    #(CLK_PERIOD);

    // Check all grant signals are deasserted
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt0 should be 0 after reset");
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt1 should be 0 after reset");
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt2 should be 0 after reset");
  endtask

  // Task to check reset with master 0 request
  task reset_active_with_master0_request();
    // Apply reset
    rst = 1;
    #(CLK_PERIOD);
    rst = 0;
    #(CLK_PERIOD);

    // Request from master 0 after a delay to ensure DUT is stable
    #(CLK_PERIOD); // Wait for DUT to stabilize
    req0 = 1;
    #(CLK_PERIOD);
    req0 = 0;
    #(CLK_PERIOD);

    // Check grant signal for master 0
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] gnt0 should be 1 when req0 is asserted after reset");
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt1 should be 0 after reset with req0");
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt2 should be 0 after reset with req0");
  endtask

  // Task to check reset with master 1 request
  task reset_active_with_master1_request();
    // Apply reset
    rst = 1;
    #(CLK_PERIOD);
    rst = 0;
    #(CLK_PERIOD);

    // Request from master 1 after a delay to ensure DUT is stable
    #(CLK_PERIOD); // Wait for DUT to stabilize
    req1 = 1;
    #(CLK_PERIOD);
    req1 = 0;
    #(CLK_PERIOD);

    // Check grant signal for master 1
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] gnt1 should be 1 when req1 is asserted after reset");
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt0 should be 0 after reset with req1");
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt2 should be 0 after reset with req1");
  endtask

  // Task to check reset with master 2 request
  task reset_active_with_master2_request();
    // Apply reset
    rst = 1;
    #(CLK_PERIOD);
    rst = 0;
    #(CLK_PERIOD);

    // Request from master 2 after a delay to ensure DUT is stable
    #(CLK_PERIOD); // Wait for DUT to stabilize
    req2 = 1;
    #(CLK_PERIOD);
    req2 = 0;
    #(CLK_PERIOD);

    // Check grant signal for master 2
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] gnt2 should be 1 when req2 is asserted after reset");
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt0 should be 0 after reset with req2");
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt1 should be 0 after reset with req2");
  endtask

endmodule
