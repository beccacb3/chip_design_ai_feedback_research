module tb_REQ_OUTPUT_MUX_MASTER0;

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
    test_mux_selects_master0();
    test_mux_selects_master0_with_strobe();
    test_mux_selects_master0_write();
    test_distinct_master_data();

    // If all tests pass
    $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
    $finish;
  end

  // Task to test mux selects master 0
  task test_mux_selects_master0();
    // Setup
    reset_signals();
    addr0_i = 8'hAA; data0_i = 8'h55; stb0_i = 0; we0_i = 0; req0 = 1;
    addr1_i = 8'hBB; data1_i = 8'h66; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'hCC; data2_i = 8'h77; stb2_i = 0; we2_i = 0; req2 = 0;

    // Wait for a clock cycle
    @(posedge clk);
    // Wait for grant signal to stabilize
    wait(gnt0 === 1'b1);
    #1; // Allow time for outputs to stabilize

    // Check outputs
    if (gnt0 !== 1'b1 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt signals incorrect");

    // Check address and data outputs
    if (addr_o !== addr0_i || data_o !== data0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o or data_o incorrect");
  endtask

  // Task to test mux selects master 0 with strobe
  task test_mux_selects_master0_with_strobe();
    // Setup
    reset_signals();
    addr0_i = 8'hAA; data0_i = 8'h55; stb0_i = 1; we0_i = 0; req0 = 1;
    addr1_i = 8'hBB; data1_i = 8'h66; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'hCC; data2_i = 8'h77; stb2_i = 0; we2_i = 0; req2 = 0;

    // Wait for a clock cycle
    @(posedge clk);
    // Wait for grant signal to stabilize
    wait(gnt0 === 1'b1);
    #1; // Allow time for outputs to stabilize

    // Check outputs
    if (gnt0 !== 1'b1 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt signals incorrect");

    // Check strobe output
    if (stb_o !== 1'b1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o incorrect");
  endtask

  // Task to test mux selects master 0 with write enable
  task test_mux_selects_master0_write();
    // Setup
    reset_signals();
    addr0_i = 8'hAA; data0_i = 8'h55; stb0_i = 1; we0_i = 1; req0 = 1;
    addr1_i = 8'hBB; data1_i = 8'h66; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'hCC; data2_i = 8'h77; stb2_i = 0; we2_i = 0; req2 = 0;

    // Wait for a clock cycle
    @(posedge clk);
    // Wait for grant signal to stabilize
    wait(gnt0 === 1'b1);
    #1; // Allow time for outputs to stabilize

    // Check outputs
    if (gnt0 !== 1'b1 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt signals incorrect");

    // Check write enable output
    if (we_o !== 1'b1) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o incorrect");
  endtask

  // Task to test distinct master data
  task test_distinct_master_data();
    // Setup for master 0
    reset_signals();
    addr0_i = 8'hAA; data0_i = 8'h55; stb0_i = 1; we0_i = 1; req0 = 1;

    // Wait for a clock cycle
    @(posedge clk);
    // Wait for grant signal to stabilize
    wait(gnt0 === 1'b1);
    #1; // Allow time for outputs to stabilize

    // Check outputs for master 0
    if (gnt0 !== 1'b1 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt signals incorrect for master 0");

    // Check address and data outputs for master 0
    if (addr_o !== addr0_i || data_o !== data0_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o or data_o incorrect for master 0");

    // Setup for master 1
    reset_signals();
    addr1_i = 8'hBB; data1_i = 8'h66; stb1_i = 1; we1_i = 0; req1 = 1;

    // Wait for a clock cycle
    @(posedge clk);
    // Wait for grant signal to stabilize for master 1
    wait(gnt1 === 1'b1);
    #1; // Allow time for outputs to stabilize

    // Check outputs for master 1
    if (gnt1 !== 1'b1 || gnt0 !== 1'b0 || gnt2 !== 1'b0) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt signals incorrect for master 1");

    // Check address and data outputs for master 1
    if (addr_o !== addr1_i || data_o !== data1_i) 
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o or data_o incorrect for master 1");
  endtask

  // Task to reset signals
  task reset_signals();
    addr0_i = 8'b0; addr1_i = 8'b0; addr2_i = 8'b0;
    data0_i = 8'b0; data1_i = 8'b0; data2_i = 8'b0;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    req0 = 0; req1 = 0; req2 = 0;
  endtask

endmodule
