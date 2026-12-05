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

    // Reset the DUT
    #10 rst = 0; // Release reset
    @(posedge clk); // Wait for a clock cycle after releasing reset
    #10 rst = 1; // Assert reset again to check reset behavior

    // Wait for a clock cycle to allow DUT to stabilize
    @(posedge clk);

    // Test reset behavior
    check_reset();

    // Test request state transitions
    test_request_state_transitions();

    // Test grant behavior for each master
    test_grant_behavior();

    // Finish simulation
    $display("ALL TESTS PASSED");
    $finish;
  end

  // Check reset behavior
  task check_reset();
    if (gnt0 || gnt1 || gnt2) 
      $fatal(1, "[REQ_RESET] FAIL: Grant signals should be deasserted on reset.");
    if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o || we_o) 
      $fatal(1, "[REQ_RESET] FAIL: Outputs should be zero on reset.");
  endtask

  // Test request state transitions
  task test_request_state_transitions();
    // Scenario: req0 active in REQ_0
    req0 = 1; @(posedge clk);
    if (!gnt0) 
      $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Master 0 should be granted.");
    
    // Scenario: req0 inactive in REQ_0
    req0 = 0; @(posedge clk);
    if (gnt0) 
      $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Master 0 should not be granted.");

    // Scenario: req1 active in REQ_1
    req1 = 1; @(posedge clk);
    if (!gnt1) 
      $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Master 1 should be granted.");

    // Scenario: req1 inactive in REQ_1
    req1 = 0; @(posedge clk);
    if (gnt1) 
      $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Master 1 should not be granted.");

    // Scenario: req2 active in REQ_2
    req2 = 1; @(posedge clk);
    if (!gnt2) 
      $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Master 2 should be granted.");

    // Scenario: no master requesting
    req2 = 0; @(posedge clk);
    if (gnt2) 
      $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: No master should be granted.");
  endtask

  // Test grant behavior for each master
  task test_grant_behavior();
    // Master 0 grant tests
    req0 = 1; @(posedge clk);
    if (!gnt0) 
      $fatal(1, "[REQ_GRANT_MASTER0] FAIL: Master 0 should be granted.");
    if (addr_o !== addr0_i || data_o !== data0_i || stb_o !== stb0_i || we_o !== we0_i) 
      $fatal(1, "[REQ_OUTPUT_MUX_MASTER0] FAIL: Outputs should match Master 0's inputs.");
    
    req0 = 0; @(posedge clk);
    if (gnt0) 
      $fatal(1, "[REQ_GRANT_MASTER0] FAIL: Master 0 should not be granted after request release.");

    // Master 1 grant tests
    req1 = 1; @(posedge clk);
    if (!gnt1) 
      $fatal(1, "[REQ_GRANT_MASTER1] FAIL: Master 1 should be granted.");
    if (addr_o !== addr1_i || data_o !== data1_i || stb_o !== stb1_i || we_o !== we1_i) 
      $fatal(1, "[REQ_OUTPUT_MUX_MASTER1] FAIL: Outputs should match Master 1's inputs.");
    
    req1 = 0; @(posedge clk);
    if (gnt1) 
      $fatal(1, "[REQ_GRANT_MASTER1] FAIL: Master 1 should not be granted after request release.");

    // Master 2 grant tests
    req2 = 1; @(posedge clk);
    if (!gnt2) 
      $fatal(1, "[REQ_GRANT_MASTER2] FAIL: Master 2 should be granted.");
    if (addr_o !== addr2_i || data_o !== data2_i || stb_o !== stb2_i || we_o !== we2_i) 
      $fatal(1, "[REQ_OUTPUT_MUX_MASTER2] FAIL: Outputs should match Master 2's inputs.");
    
    req2 = 0; @(posedge clk);
    if (gnt2) 
      $fatal(1, "[REQ_GRANT_MASTER2] FAIL: Master 2 should not be granted after request release.");
  endtask

endmodule
