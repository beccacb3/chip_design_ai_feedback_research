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

  // Reset procedure
  task reset_dut;
    begin
      rst = 1;
      #10;
      rst = 0;
      #10; // Allow time for DUT to stabilize after reset
    end
  endtask

  // Test procedure
  initial begin
    reset_dut();

    // Test 1: Master 2 granted with request
    req2 = 1;
    addr2_i = 8'hAA;
    data2_i = 8'h55;
    stb2_i = 1;
    we2_i = 1;
    #10; // Allow time for DUT to process

    if (!gnt2) begin
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 should be granted access.");
    end

    // Check outputs
    if (addr_o !== addr2_i) begin
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] addr_o should match addr2_i.");
    end
    if (data_o !== data2_i) begin
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] data_o should match data2_i.");
    end
    if (stb_o !== stb2_i) begin
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] stb_o should match stb2_i.");
    end
    if (we_o !== we2_i) begin
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] we_o should match we2_i.");
    end

    // Test 2: Master 2 granted request released
    req2 = 0;
    #10; // Allow time for DUT to process

    if (gnt2) begin
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 should not be granted access after request release.");
    end

    // Test 3: Grant acquisition under contention
    req0 = 1; // Request from master 0
    req1 = 1; // Request from master 1
    req2 = 1; // Request from master 2
    #10; // Allow time for DUT to process

    if (!gnt0) begin
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 0 should be granted access due to highest priority.");
    end

    // Test 4: Grant retention under contention
    #10; // Allow time for DUT to process

    if (!gnt0) begin
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 0 should still be granted access.");
    end

    // Test 5: Grant release
    req0 = 0; // Release master 0
    #10; // Allow time for DUT to process

    if (gnt0) begin
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 0 should not be granted access after request release.");
    end

    // Final check: Ensure master 1 gets access next
    if (!gnt1) begin
      $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 1 should be granted access after Master 0 release.");
    end

    $display("PASS: [REQ_GRANT_MASTER2]");
    $finish;
  end

endmodule
