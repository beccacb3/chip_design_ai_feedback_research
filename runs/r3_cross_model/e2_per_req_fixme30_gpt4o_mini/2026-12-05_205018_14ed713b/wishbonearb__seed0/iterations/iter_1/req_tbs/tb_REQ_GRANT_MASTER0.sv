module tb_REQ_GRANT_MASTER0;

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
    addr0_i = 8'h00; data0_i = 8'hAA; stb0_i = 0; we0_i = 1; req0 = 0;
    addr1_i = 8'h01; data1_i = 8'hBB; stb1_i = 0; we1_i = 1; req1 = 0;
    addr2_i = 8'h02; data2_i = 8'hCC; stb2_i = 0; we2_i = 1; req2 = 0;

    // Release reset
    #(CLK_PERIOD) rst = 0;

    // Test scenarios
    master0_granted_with_request();
    master0_granted_request_released();
    grant_acquisition();
    grant_retention_under_contention();
    grant_release();

    $display("PASS: [REQ_GRANT_MASTER0]");
    $finish;
  end

  // Task: Master 0 granted with request
  task master0_granted_with_request;
    begin
      req0 = 1; // Master 0 requests access
      #(CLK_PERIOD); // Wait for one clock cycle
      #(CLK_PERIOD); // Additional wait for DUT to respond
      if (!gnt0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 should be granted access.");
      if (addr_o !== addr0_i || data_o !== data0_i || stb_o !== stb0_i || we_o !== we0_i)
        $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Outputs do not match Master 0's inputs.");
    end
  endtask

  // Task: Master 0 granted, request released
  task master0_granted_request_released;
    begin
      #(CLK_PERIOD);
      req0 = 0; // Master 0 releases request
      #(CLK_PERIOD); // Wait for DUT to process
      if (gnt0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 should not be granted access after request release.");
    end
  endtask

  // Task: Grant acquisition by Master 0
  task grant_acquisition;
    begin
      req0 = 1; // Master 0 requests access
      #(CLK_PERIOD);
      req1 = 1; // Master 1 also requests access
      #(CLK_PERIOD); // Wait for DUT to process
      if (!gnt0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 should be granted access over Master 1.");
    end
  endtask

  // Task: Grant retention under contention
  task grant_retention_under_contention;
    begin
      req0 = 1; // Master 0 requests access
      #(CLK_PERIOD);
      #(CLK_PERIOD); // Additional wait for DUT to respond
      if (!gnt0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 should be granted access.");
      req1 = 1; // Master 1 requests access
      #(CLK_PERIOD); // Wait for DUT to process
      if (!gnt0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 should retain access.");
    end
  endtask

  // Task: Grant release
  task grant_release;
    begin
      req0 = 0; // Master 0 releases request
      #(CLK_PERIOD); // Wait for DUT to process
      if (gnt0) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 should not be granted access after request release.");
    end
  endtask

endmodule
