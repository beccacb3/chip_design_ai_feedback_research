module tb_wishboneArb;

  // Parameters
  localparam NUM_MASTERS = 3;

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
    forever #5 clk = ~clk; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Reset DUT
    rst = 1;
    #10;
    rst = 0;
    #10;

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
    // Reset active
    rst = 1;
    #10;
    if (gnt0 || gnt1 || gnt2) 
      $fatal(1, "[REQ_RESET] FAIL: Grant signals should be deasserted on reset.");
    
    // Reset with master 0 request
    rst = 1;
    req0 = 1;
    #10;
    rst = 0;
    #10;
    if (gnt0 || gnt1 || gnt2) 
      $fatal(1, "[REQ_RESET] FAIL: Grant signals should be deasserted on reset.");
    
    // Reset with master 1 request
    rst = 1;
    req1 = 1;
    #10;
    rst = 0;
    #10;
    if (gnt0 || gnt1 || gnt2) 
      $fatal(1, "[REQ_RESET] FAIL: Grant signals should be deasserted on reset.");
    
    // Reset with master 2 request
    rst = 1;
    req2 = 1;
    #10;
    rst = 0;
    #10;
    if (gnt0 || gnt1 || gnt2) 
      $fatal(1, "[REQ_RESET] FAIL: Grant signals should be deasserted on reset.");
  endtask

  // Task to test request state transitions
  task test_request_state_transitions();
    // req0 active in REQ_0
    req0 = 1;
    #10;
    if (!gnt0) 
      $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Master 0 should be granted access.");

    // req0 inactive in REQ_0
    req0 = 0;
    #10;
    if (gnt0) 
      $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Master 0 should not be granted access.");

    // req1 active in REQ_1
    req1 = 1;
    #15; // Increased delay for DUT processing
    if (!gnt1) 
      $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Master 1 should be granted access.");

    // req1 inactive in REQ_1
    req1 = 0;
    #10; // Allow time for DUT to process
    if (gnt1) 
      $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Master 1 should not be granted access.");

    // req2 active in REQ_2
    req2 = 1;
    #10; // Allow time for DUT to process
    if (!gnt2) 
      $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Master 2 should be granted access.");

    // req2 inactive in REQ_2
    req2 = 0;
    #10; // Allow time for DUT to process
    if (gnt2) 
      $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Master 2 should not be granted access.");

    // All masters requesting
    req0 = 1; req1 = 1; req2 = 1;
    #10; // Allow time for DUT to process
    if (!gnt0) 
      $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Master 0 should be granted access first.");

    // No master requesting
    req0 = 0; req1 = 0; req2 = 0;
    #10; // Allow time for DUT to process
    if (gnt0 || gnt1 || gnt2) 
      $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: No grants should be active.");
  endtask

  // Task to test grant behavior for master 0
  task test_grant_master0();
    req0 = 1;
    #10;
    if (!gnt0) 
      $fatal(1, "[REQ_GRANT_MASTER0] FAIL: Master 0 should be granted access.");

    // Grant retention
    #10;
    if (!gnt0) 
      $fatal(1, "[REQ_GRANT_MASTER0] FAIL: Master 0 should still be granted access.");

    // Release grant
    req0 = 0;
    #10;
    if (gnt0) 
      $fatal(1, "[REQ_GRANT_MASTER0] FAIL: Master 0 should not be granted access after request release.");
  endtask

  // Task to test grant behavior for master 1
  task test_grant_master1();
    req1 = 1;
    #10;
    if (!gnt1) 
      $fatal(1, "[REQ_GRANT_MASTER1] FAIL: Master 1 should be granted access.");

    // Grant retention
    #10;
    if (!gnt1) 
      $fatal(1, "[REQ_GRANT_MASTER1] FAIL: Master 1 should still be granted access.");

    // Release grant
    req1 = 0;
    #10;
    if (gnt1) 
      $fatal(1, "[REQ_GRANT_MASTER1] FAIL: Master 1 should not be granted access after request release.");
  endtask

  // Task to test grant behavior for master 2
  task test_grant_master2();
    req2 = 1;
    #10;
    if (!gnt2) 
      $fatal(1, "[REQ_GRANT_MASTER2] FAIL: Master 2 should be granted access.");

    // Grant retention
    #10;
    if (!gnt2) 
      $fatal(1, "[REQ_GRANT_MASTER2] FAIL: Master 2 should still be granted access.");

    // Release grant
    req2 = 0;
    #10;
    if (gnt2) 
      $fatal(1, "[REQ_GRANT_MASTER2] FAIL: Master 2 should not be granted access after request release.");
  endtask

  // Task to test output mux for master 0
  task test_output_mux_master0();
    addr0_i = 8'hAA; data0_i = 8'h55; stb0_i = 1; we0_i = 1; req0 = 1;
    #10;
    if (addr_o !== addr0_i || data_o !== data0_i || stb_o !== stb0_i || we_o !== we0_i) 
      $fatal(1, "[REQ_OUTPUT_MUX_MASTER0] FAIL: Mux should select master 0's signals.");
  endtask

  // Task to test output mux for master 1
  task test_output_mux_master1();
    addr1_i = 8'hBB; data1_i = 8'h66; stb1_i = 1; we1_i = 1; req1 = 1;
    #10;
    if (addr_o !== addr1_i || data_o !== data1_i || stb_o !== stb1_i || we_o !== we1_i) 
      $fatal(1, "[REQ_OUTPUT_MUX_MASTER1] FAIL: Mux should select master 1's signals.");
  endtask

  // Task to test output mux for master 2
  task test_output_mux_master2();
    addr2_i = 8'hCC; data2_i = 8'h77; stb2_i = 1; we2_i = 1; req2 = 1;
    #10;
    if (addr_o !== addr2_i || data_o !== data2_i || stb_o !== stb2_i || we_o !== we2_i) 
      $fatal(1, "[REQ_OUTPUT_MUX_MASTER2] FAIL: Mux should select master 2's signals.");
  endtask

endmodule
