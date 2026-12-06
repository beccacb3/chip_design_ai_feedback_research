module tb_REQ_OUTPUT_MUX_MASTER1;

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
    addr0_i = 8'h00; addr1_i = 8'h01; addr2_i = 8'h02;
    data0_i = 8'hAA; data1_i = 8'hBB; data2_i = 8'hCC;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    req0 = 0; req1 = 0; req2 = 0;
    #(CLK_PERIOD) rst = 0; // Release reset
    #(CLK_PERIOD);

    // Test cases
    mux_selects_master1();
    mux_selects_master1_with_strobe();
    mux_selects_master1_write();
    distinct_master_data();

    $display("PASS: [REQ_OUTPUT_MUX_MASTER1]");
    $finish;
  end

  // Task to check mux selects master 1
  task mux_selects_master1();
    req0 = 0; // Ensure master 0 is not requesting
    req1 = 1; // Request from master 1
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 1 not granted access");

    // Check outputs
    if (addr_o !== addr1_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch");
    if (data_o !== data1_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch");
    if (stb_o !== 0) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o should be 0");
    if (we_o !== 0) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o should be 0");

    req1 = 0; // Release request
    #(CLK_PERIOD);
  endtask

  // Task to check mux selects master 1 with strobe
  task mux_selects_master1_with_strobe();
    req0 = 0; // Ensure master 0 is not requesting
    req1 = 1; // Request from master 1
    stb1_i = 1; // Strobe from master 1
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 1 not granted access");

    // Check outputs
    if (addr_o !== addr1_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch");
    if (data_o !== data1_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch");
    if (stb_o !== 1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o should be 1");
    if (we_o !== 0) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o should be 0");

    req1 = 0; // Release request
    stb1_i = 0; // Release strobe
    #(CLK_PERIOD);
  endtask

  // Task to check mux selects master 1 with write enable
  task mux_selects_master1_write();
    req0 = 0; // Ensure master 0 is not requesting
    req1 = 1; // Request from master 1
    we1_i = 1; // Write enable from master 1
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 1 not granted access");

    // Check outputs
    if (addr_o !== addr1_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch");
    if (data_o !== data1_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch");
    if (stb_o !== 0) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o should be 0");
    if (we_o !== 1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o should be 1");

    req1 = 0; // Release request
    we1_i = 0; // Release write enable
    #(CLK_PERIOD);
  endtask

  // Task to check distinct master data
  task distinct_master_data();
    req0 = 1; // Request from master 0
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt0) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 0 not granted access");

    // Check outputs
    if (addr_o !== addr0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch for master 0");
    if (data_o !== data0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch for master 0");

    req0 = 0; // Release request
    #(CLK_PERIOD);

    req1 = 1; // Request from master 1
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 1 not granted access");

    // Check outputs
    if (addr_o !== addr1_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch for master 1");
    if (data_o !== data1_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch for master 1");

    req1 = 0; // Release request
    #(CLK_PERIOD);
  endtask

endmodule
