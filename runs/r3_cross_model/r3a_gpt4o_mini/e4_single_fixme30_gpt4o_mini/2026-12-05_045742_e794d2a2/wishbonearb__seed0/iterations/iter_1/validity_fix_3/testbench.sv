module tb_wishboneArb;

  // Parameters
  localparam NUM_MASTERS = 3;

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
    forever #5 clk = ~clk; // 10 time units clock period
  end

  // Testbench stimulus
  initial begin
    // Initialize signals
    rst = 1;
    addr0_i = 8'h00; addr1_i = 8'h01; addr2_i = 8'h02;
    data0_i = 8'hAA; data1_i = 8'hBB; data2_i = 8'hCC;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    req0 = 0; req1 = 0; req2 = 0;

    // Reset DUT
    #10 rst = 0; // Release reset
    #10 rst = 1; // Assert reset again

    // Test cases
    test_reset();
    test_request_state_transitions();
    test_grant_master0();
    test_grant_master1();
    test_grant_master2();
    test_output_mux_master0();
    test_output_mux_master1();
    test_output_mux_master2();

    $display("ALL TESTS PASSED");
    $finish;
  end

  // Task to test reset behavior
  task test_reset();
    // [REQ_RESET] Reset behavior
    rst = 1; #10;
    if (gnt0 || gnt1 || gnt2) $fatal(1, "[REQ_RESET] Grant signals should be deasserted on reset.");
    rst = 0; #10;
    if (gnt0 || gnt1 || gnt2) $fatal(1, "[REQ_RESET] Grant signals should remain deasserted after reset.");
  endtask

  // Task to test request state transitions
  task test_request_state_transitions();
    // [REQ_REQUEST_STATE_TRANSITIONS] Request state transitions
    req0 = 1; #10; // Assert request for Master 0
    @(posedge clk); // Wait for one clock cycle
    #1; // Additional delay to ensure DUT processes the request
    if (!gnt0) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] Master 0 should be granted access.");
    req0 = 0; #10; // Deassert request for Master 0
    @(posedge clk); // Wait for one clock cycle
    #1; // Additional delay to ensure DUT processes the deassertion
    if (gnt0) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] Master 0 should release access.");

    req1 = 1; #10; // Assert request for Master 1
    @(posedge clk); // Wait for one clock cycle
    #1; // Additional delay
    if (!gnt1) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] Master 1 should be granted access.");
    req1 = 0; #10; // Deassert request for Master 1
    @(posedge clk); // Wait for one clock cycle
    #1; // Additional delay
    if (gnt1) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] Master 1 should release access.");

    req2 = 1; #10; // Assert request for Master 2
    @(posedge clk); // Wait for one clock cycle
    #1; // Additional delay
    if (!gnt2) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] Master 2 should be granted access.");
    req2 = 0; #10; // Deassert request for Master 2
    @(posedge clk); // Wait for one clock cycle
    #1; // Additional delay
    if (gnt2) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] Master 2 should release access.");
  endtask

  // Task to test grant for master 0
  task test_grant_master0();
    // [REQ_GRANT_MASTER0] Grant behavior for master 0
    req0 = 1; #10; // Assert request for Master 0
    @(posedge clk); // Wait for one clock cycle
    #1; // Additional delay
    if (!gnt0) $fatal(1, "[REQ_GRANT_MASTER0] Master 0 should be granted access.");
    req0 = 0; #10; // Deassert request for Master 0
    @(posedge clk); // Wait for one clock cycle
    #1; // Additional delay
    if (gnt0) $fatal(1, "[REQ_GRANT_MASTER0] Master 0 should release access.");
  endtask

  // Task to test grant for master 1
  task test_grant_master1();
    // [REQ_GRANT_MASTER1] Grant behavior for master 1
    req1 = 1; #10; // Assert request for Master 1
    @(posedge clk); // Wait for one clock cycle
    #1; // Additional delay
    if (!gnt1) $fatal(1, "[REQ_GRANT_MASTER1] Master 1 should be granted access.");
    req1 = 0; #10; // Deassert request for Master 1
    @(posedge clk); // Wait for one clock cycle
    #1; // Additional delay
    if (gnt1) $fatal(1, "[REQ_GRANT_MASTER1] Master 1 should release access.");
  endtask

  // Task to test grant for master 2
  task test_grant_master2();
    // [REQ_GRANT_MASTER2] Grant behavior for master 2
    req2 = 1; #10; // Assert request for Master 2
    @(posedge clk); // Wait for one clock cycle
    #1; // Additional delay
    if (!gnt2) $fatal(1, "[REQ_GRANT_MASTER2] Master 2 should be granted access.");
    req2 = 0; #10; // Deassert request for Master 2
    @(posedge clk); // Wait for one clock cycle
    #1; // Additional delay
    if (gnt2) $fatal(1, "[REQ_GRANT_MASTER2] Master 2 should release access.");
  endtask

  // Task to test output mux for master 0
  task test_output_mux_master0();
    // [REQ_OUTPUT_MUX_MASTER0] Output mux behavior for master 0
    req0 = 1; #10; // Assert request for Master 0
    @(posedge clk); // Wait for one clock cycle
    #1; // Additional delay
    if (addr_o !== addr0_i || data_o !== data0_i || stb_o !== stb0_i || we_o !== we0_i)
      $fatal(1, "[REQ_OUTPUT_MUX_MASTER0] Outputs should match master 0's inputs.");
    req0 = 0; #10; // Deassert request for Master 0
  endtask

  // Task to test output mux for master 1
  task test_output_mux_master1();
    // [REQ_OUTPUT_MUX_MASTER1] Output mux behavior for master 1
    req1 = 1; #10; // Assert request for Master 1
    @(posedge clk); // Wait for one clock cycle
    #1; // Additional delay
    if (addr_o !== addr1_i || data_o !== data1_i || stb_o !== stb1_i || we_o !== we1_i)
      $fatal(1, "[REQ_OUTPUT_MUX_MASTER1] Outputs should match master 1's inputs.");
    req1 = 0; #10; // Deassert request for Master 1
  endtask

  // Task to test output mux for master 2
  task test_output_mux_master2();
    // [REQ_OUTPUT_MUX_MASTER2] Output mux behavior for master 2
    req2 = 1; #10; // Assert request for Master 2
    @(posedge clk); // Wait for one clock cycle
    #1; // Additional delay
    if (addr_o !== addr2_i || data_o !== data2_i || stb_o !== stb2_i || we_o !== we2_i)
      $fatal(1, "[REQ_OUTPUT_MUX_MASTER2] Outputs should match master 2's inputs.");
    req2 = 0; #10; // Deassert request for Master 2
  endtask

endmodule
