module tb_REQ_GRANT_MASTER2;

  // Parameters
  localparam ADDR_WIDTH = 8;
  localparam DATA_WIDTH = 8;

  // DUT signals
  reg clk;
  reg rst;
  reg [ADDR_WIDTH-1:0] addr0_i, addr1_i, addr2_i;
  reg [DATA_WIDTH-1:0] data0_i, data1_i, data2_i;
  reg stb0_i, stb1_i, stb2_i;
  reg we0_i, we1_i, we2_i;
  reg req0, req1, req2;
  wire gnt0, gnt1, gnt2;
  wire [ADDR_WIDTH-1:0] addr_o;
  wire [DATA_WIDTH-1:0] data_o;
  wire stb_o;
  wire we_o;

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
    forever #5 clk = ~clk; // 10 time units clock period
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
    #10 rst = 0;

    // Test scenarios
    master2_granted_with_request();
    master2_granted_request_released();
    grant_acquisition();
    grant_retention_under_contention();
    grant_release();

    $display("PASS: [REQ_GRANT_MASTER2]");
    $finish;
  end

  // Task to check master 2 granted with request
  task master2_granted_with_request;
    begin
      req2 = 1; // Master 2 requests access
      #10; // Wait for a clock cycle
      if (!gnt2) 
        $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 should be granted access.");
      #10; // Additional wait to ensure outputs are stable
      if (addr_o !== addr2_i || data_o !== data2_i || stb_o !== stb2_i || we_o !== we2_i)
        $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Outputs do not match Master 2's inputs.");
    end
  endtask

  // Task to check master 2 granted request released
  task master2_granted_request_released;
    begin
      #10 req2 = 0; // Release request
      #10; // Wait for a clock cycle
      if (gnt2) 
        $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 should not be granted access after request release.");
    end
  endtask

  // Task to check grant acquisition
  task grant_acquisition;
    begin
      req2 = 1; // Master 2 requests access
      #10; // Wait for a clock cycle
      req2 = 0; // Release request
      #10; // Wait for a clock cycle
      req0 = 1; // Master 0 requests access
      #10; // Wait for a clock cycle
      if (!gnt0) 
        $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 0 should be granted access.");
    end
  endtask

  // Task to check grant retention under contention
  task grant_retention_under_contention;
    begin
      req2 = 1; // Master 2 requests access
      #10; // Wait for a clock cycle
      req1 = 1; // Master 1 requests access
      #10; // Wait for a clock cycle
      if (gnt2) 
        $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 should not be granted access when Master 1 requests.");
      req2 = 0; // Release Master 2's request
      #10; // Wait for a clock cycle
      if (!gnt1) 
        $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 1 should be granted access after Master 2 releases.");
    end
  endtask

  // Task to check grant release
  task grant_release;
    begin
      req1 = 1; // Master 1 requests access
      #10; // Wait for a clock cycle
      req1 = 0; // Release request
      #10; // Wait for a clock cycle
      if (gnt1) 
        $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 1 should not be granted access after request release.");
    end
  endtask

endmodule
