module tb_REQ_OUTPUT_MUX_MASTER0;

  // Parameters
  localparam ADDR_WIDTH = 8;
  localparam DATA_WIDTH = 8;

  // DUT signals
  reg clk;
  reg rst;
  reg [ADDR_WIDTH-1:0] addr0_i;
  reg [DATA_WIDTH-1:0] data0_i;
  reg stb0_i;
  reg we0_i;
  reg req0;
  wire gnt0;
  reg [ADDR_WIDTH-1:0] addr1_i;
  reg [DATA_WIDTH-1:0] data1_i;
  reg stb1_i;
  reg we1_i;
  reg req1;
  wire gnt1;
  reg [ADDR_WIDTH-1:0] addr2_i;
  reg [DATA_WIDTH-1:0] data2_i;
  reg stb2_i;
  reg we2_i;
  reg req2;
  wire gnt2;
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
    // Reset DUT
    rst = 1;
    #10;
    rst = 0;
    #10;

    // Test case 1: mux_selects_master0
    req0 = 1; req1 = 0; req2 = 0;
    addr0_i = 8'hAA; data0_i = 8'h55; stb0_i = 0; we0_i = 0;
    #10;

    if (!gnt0) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt0 should be asserted when req0 is high.");
    
    // Check outputs
    if (addr_o !== addr0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o should match addr0_i.");
    if (data_o !== data0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] data_o should match data0_i.");
    if (stb_o !== stb0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o should match stb0_i.");
    if (we_o !== we0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o should match we0_i.");

    // Test case 2: mux_selects_master0_with_strobe
    stb0_i = 1; // Enable strobe
    #10;

    if (!gnt0) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt0 should be asserted when req0 is high.");
    
    // Check outputs again
    if (addr_o !== addr0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o should match addr0_i.");
    if (data_o !== data0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] data_o should match data0_i.");
    if (stb_o !== stb0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o should match stb0_i.");
    if (we_o !== we0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o should match we0_i.");

    // Test case 3: mux_selects_master0_write
    we0_i = 1; // Set write enable
    #10;

    if (!gnt0) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt0 should be asserted when req0 is high.");
    
    // Check outputs for write
    if (addr_o !== addr0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o should match addr0_i.");
    if (data_o !== data0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] data_o should match data0_i.");
    if (stb_o !== stb0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o should match stb0_i.");
    if (we_o !== we0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o should match we0_i.");

    // Test case 4: distinct_master_data
    req0 = 0; req1 = 1; req2 = 0; // Switch to master 1
    addr1_i = 8'hBB; data1_i = 8'h66; stb1_i = 1; we1_i = 1;
    #10;

    if (gnt0) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt0 should not be asserted when req0 is low.");
    if (!gnt1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt1 should be asserted when req1 is high.");
    
    // Check outputs for master 1
    if (addr_o !== addr1_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o should match addr1_i.");
    if (data_o !== data1_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] data_o should match data1_i.");
    if (stb_o !== stb1_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o should match stb1_i.");
    if (we_o !== we1_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o should match we1_i.");

    // End of tests
    $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
    $finish;
  end

endmodule
