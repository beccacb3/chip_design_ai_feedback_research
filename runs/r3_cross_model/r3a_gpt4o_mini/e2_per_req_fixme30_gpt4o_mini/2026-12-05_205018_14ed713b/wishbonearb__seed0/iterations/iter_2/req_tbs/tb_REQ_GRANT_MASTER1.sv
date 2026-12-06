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
    #(CLK_PERIOD); // Allow time for DUT to process
    #(CLK_PERIOD); // Additional time for grant assertion
    if (!gnt1) 
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 should be granted access.");
    if (addr_o !== addr1_i || data_o !== data1_i || stb_o !== stb1_i || we_o !== we1_i)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Outputs do not match Master 1's inputs.");
  endtask

  // Task to check master 1 granted request released
  task master1_granted_request_released();
    #(CLK_PERIOD);
    req1 = 0; // Master 1 releases access
    #(CLK_PERIOD); // Allow time for DUT to process
    if (gnt1) 
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 should not be granted access after release.");
  endtask

  // Task to check grant acquisition
  task grant_acquisition();
    req1 = 1; // Master 1 requests access
    #(CLK_PERIOD);
    req2 = 1; // Master 2 also requests access
    #(CLK_PERIOD); // Allow time for DUT to process
    #(CLK_PERIOD); // Additional time for grant assertion
    if (!gnt1) 
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 should be granted access over Master 2.");
  endtask

  // Task to check grant retention under contention
  task grant_retention_under_contention();
    #(CLK_PERIOD);
    req1 = 1; // Keep Master 1's request active
    req2 = 1; // Master 2 requests access
    #(CLK_PERIOD); // Allow time for DUT to process
    #(CLK_PERIOD); // Additional time for grant assertion
    if (!gnt1) 
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 should retain access over Master 2.");
  endtask

  // Task to check grant release
  task grant_release();
    req1 = 0; // Master 1 releases access
    #(CLK_PERIOD); // Allow time for DUT to process
    if (gnt1) 
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 should not be granted access after release.");
    req2 = 0; // Release Master 2's request
    #(CLK_PERIOD); // Allow time for DUT to process
    if (gnt1) 
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Master 1 should not be granted access after both releases.");
  endtask

endmodule
