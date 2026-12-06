module tb_REQ_GRANT_MASTER0;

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
    // Initialize signals
    rst = 1;
    addr0_i = 8'h00; data0_i = 8'hAA; stb0_i = 0; we0_i = 1; req0 = 0;
    addr1_i = 8'h01; data1_i = 8'hBB; stb1_i = 0; we1_i = 1; req1 = 0;
    addr2_i = 8'h02; data2_i = 8'hCC; stb2_i = 0; we2_i = 1; req2 = 0;

    // Release reset
    #(CLK_PERIOD) rst = 0;
    #(CLK_PERIOD); // Wait for one clock cycle after reset

    // Test scenarios
    master0_granted_with_request();
    master0_granted_request_released();
    grant_acquisition();
    grant_retention_under_contention();
    grant_release();

    $display("PASS: [REQ_GRANT_MASTER0]");
    $finish;
  end

  // Task to check master 0 granted with request
  task master0_granted_with_request();
    req0 = 1; // Master 0 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be asserted when req0 is asserted.");
  endtask

  // Task to check master 0 granted request released
  task master0_granted_request_released();
    #(CLK_PERIOD);
    req0 = 0; // Master 0 releases request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be deasserted when req0 is deasserted.");
  endtask

  // Task to check grant acquisition
  task grant_acquisition();
    req0 = 1; // Master 0 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be asserted when req0 is asserted.");
    req0 = 0; // Release request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be deasserted after req0 is released.");
  endtask

  // Task to check grant retention under contention
  task grant_retention_under_contention();
    req0 = 1; // Master 0 requests access
    req1 = 1; // Master 1 also requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be asserted when req0 is asserted.");
    #(CLK_PERIOD);
    req0 = 0; // Release request from Master 0
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be deasserted after req0 is released.");
    if (!gnt1) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt1 should be asserted after req0 is released and req1 is still asserted.");
  endtask

  // Task to check grant release
  task grant_release();
    req0 = 1; // Master 0 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be asserted when req0 is asserted.");
    req0 = 0; // Release request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be deasserted after req0 is released.");
  endtask

endmodule
