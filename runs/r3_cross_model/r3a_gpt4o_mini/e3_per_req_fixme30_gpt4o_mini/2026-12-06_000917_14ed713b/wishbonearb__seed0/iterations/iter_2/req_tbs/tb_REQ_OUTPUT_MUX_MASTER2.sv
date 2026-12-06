module tb_REQ_OUTPUT_MUX_MASTER2;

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
    // Reset DUT
    rst = 1;
    #CLK_PERIOD;
    rst = 0;
    #CLK_PERIOD;

    // Test cases
    test_mux_selects_master2();
    test_mux_selects_master2_with_strobe();
    test_mux_selects_master2_write();
    test_distinct_master_data();

    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    $finish;
  end

  // Task to test mux selects master 2
  task test_mux_selects_master2();
    // Setup master 2 request
    addr2_i = 8'hAA;
    data2_i = 8'h55;
    stb2_i = 0;
    we2_i = 0;
    req2 = 1;
    req0 = 0;
    req1 = 0;

    // Wait for one clock cycle
    #(CLK_PERIOD);
    
    // Check outputs after another clock cycle to allow DUT processing
    #(CLK_PERIOD);
    
    if (gnt2 !== 1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 should be asserted when req2 is high.");
    
    if (addr_o !== addr2_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr2_i when master 2 is granted.");
    
    if (data_o !== data2_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data2_i when master 2 is granted.");
    
    // Deassert request
    req2 = 0;
    #(CLK_PERIOD);
  endtask

  // Task to test mux selects master 2 with strobe
  task test_mux_selects_master2_with_strobe();
    // Setup master 2 request with strobe
    addr2_i = 8'hBB;
    data2_i = 8'h66;
    stb2_i = 1;
    we2_i = 0;
    req2 = 1;
    req0 = 0;
    req1 = 0;

    // Wait for one clock cycle
    #(CLK_PERIOD);
    
    // Check outputs after another clock cycle to allow DUT processing
    #(CLK_PERIOD);
    
    if (gnt2 !== 1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 should be asserted when req2 is high with strobe.");
    
    if (addr_o !== addr2_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr2_i when master 2 is granted with strobe.");
    
    if (data_o !== data2_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data2_i when master 2 is granted with strobe.");
    
    if (stb_o !== 1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o should be asserted when master 2 is granted with strobe.");
    
    // Deassert request
    req2 = 0;
    #(CLK_PERIOD);
  endtask

  // Task to test mux selects master 2 with write enable
  task test_mux_selects_master2_write();
    // Setup master 2 request with write enable
    addr2_i = 8'hCC;
    data2_i = 8'h77;
    stb2_i = 1;
    we2_i = 1;
    req2 = 1;
    req0 = 0;
    req1 = 0;

    // Wait for one clock cycle
    #(CLK_PERIOD);
    
    // Check outputs after another clock cycle to allow DUT processing
    #(CLK_PERIOD);
    
    if (gnt2 !== 1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 should be asserted when req2 is high with write enable.");
    
    if (addr_o !== addr2_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr2_i when master 2 is granted with write enable.");
    
    if (data_o !== data2_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data2_i when master 2 is granted with write enable.");
    
    if (we_o !== 1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o should be asserted when master 2 is granted with write enable.");
    
    // Deassert request
    req2 = 0;
    #(CLK_PERIOD);
  endtask

  // Task to test distinct master data
  task test_distinct_master_data();
    // Setup requests from all masters
    addr0_i = 8'h01; data0_i = 8'h11; stb0_i = 1; we0_i = 0; req0 = 1;
    addr1_i = 8'h02; data1_i = 8'h22; stb1_i = 1; we1_i = 0; req1 = 1;
    addr2_i = 8'h03; data2_i = 8'h33; stb2_i = 1; we2_i = 0; req2 = 1;

    // Wait for one clock cycle
    #(CLK_PERIOD);
    
    // Check outputs for master 0
    #(CLK_PERIOD);
    if (gnt0 !== 1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt0 should be asserted when req0 is high.");
    
    if (addr_o !== addr0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr0_i when master 0 is granted.");
    
    if (data_o !== data0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data0_i when master 0 is granted.");
    
    // Deassert request for master 0
    req0 = 0;
    #(CLK_PERIOD);

    // Check outputs for master 1
    #(CLK_PERIOD);
    if (gnt1 !== 1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt1 should be asserted when req1 is high.");
    
    if (addr_o !== addr1_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr1_i when master 1 is granted.");
    
    if (data_o !== data1_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data1_i when master 1 is granted.");
    
    // Deassert request for master 1
    req1 = 0;
    #(CLK_PERIOD);

    // Check outputs for master 2
    #(CLK_PERIOD);
    if (gnt2 !== 1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 should be asserted when req2 is high.");
    
    if (addr_o !== addr2_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr2_i when master 2 is granted.");
    
    if (data_o !== data2_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data2_i when master 2 is granted.");
    
    // Deassert request for master 2
    req2 = 0;
    #(CLK_PERIOD);
  endtask

endmodule
