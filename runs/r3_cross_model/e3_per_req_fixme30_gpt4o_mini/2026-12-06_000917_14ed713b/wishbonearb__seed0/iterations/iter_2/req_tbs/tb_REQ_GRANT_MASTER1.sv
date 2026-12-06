module tb_REQ_GRANT_MASTER1;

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

  // Test procedure
  initial begin
    // Initialize signals
    rst = 1;
    addr0_i = 8'h00; addr1_i = 8'h01; addr2_i = 8'h02;
    data0_i = 8'hAA; data1_i = 8'hBB; data2_i = 8'hCC;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    req0 = 0; req1 = 0; req2 = 0;

    // Release reset
    #(CLK_PERIOD) rst = 0;

    // Test scenarios
    master1_granted_with_request();
    master1_granted_request_released();
    grant_acquisition();
    grant_retention_under_contention();
    grant_release();

    $display("PASS: [REQ_GRANT_MASTER1]");
    $finish;
  end

  // Task to check master 1 granted with request
  task master1_granted_with_request();
    req1 = 1; // Master 1 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    #(CLK_PERIOD); // Additional wait to allow DUT to respond
    if (!gnt1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 should be asserted when req1 is asserted.");
    if (addr_o !== addr1_i) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] addr_o should match addr1_i when gnt1 is asserted.");
    if (data_o !== data1_i) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] data_o should match data1_i when gnt1 is asserted.");
    if (!stb_o) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] stb_o should be asserted when gnt1 is asserted.");
    if (!we_o) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] we_o should match we1_i when gnt1 is asserted.");
  endtask

  // Task to check master 1 granted request released
  task master1_granted_request_released();
    #(CLK_PERIOD); // Wait for one clock cycle
    req1 = 0; // Master 1 releases request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 should be deasserted when req1 is deasserted.");
  endtask

  // Task to check grant acquisition
  task grant_acquisition();
    req1 = 1; // Master 1 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    req1 = 0; // Release request
    req2 = 1; // Master 2 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt2) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt2 should not be asserted when req1 was active.");
  endtask

  // Task to check grant retention under contention
  task grant_retention_under_contention();
    req1 = 1; // Master 1 requests access
    req2 = 1; // Master 2 also requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 should be asserted when both req1 and req2 are asserted.");
    req1 = 0; // Release request from Master 1
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 should be deasserted after req1 is released.");
  endtask

  // Task to check grant release
  task grant_release();
    req1 = 1; // Master 1 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    req1 = 0; // Release request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 should be deasserted after req1 is released.");
  endtask

endmodule
