module tb_REQ_REQUEST_STATE_TRANSITIONS;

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

  // Reset and stimulus generation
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
    test_req0_active_in_req0();
    test_req0_inactive_in_req0();
    test_req1_active_in_req1();
    test_req1_inactive_in_req1();
    test_req2_active_in_req2();
    test_req2_inactive_in_req2();
    test_all_masters_requesting();
    test_no_master_requesting();

    // End simulation
    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
    $finish;
  end

  // Task to check state transition when req0 is active in REQ_0
  task test_req0_active_in_req0();
    req0 = 1;
    #15; // Increased wait time for DUT to respond
    if (!gnt0) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req0 should be granted in REQ_0");
    req0 = 0; // Deassert req0
    #10;
  endtask

  // Task to check state transition when req0 is inactive in REQ_0
  task test_req0_inactive_in_req0();
    req1 = 1; // Assert req1
    #15; // Increased wait time for DUT to respond
    if (gnt0) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] gnt0 should not be granted when req1 is active");
    req1 = 0; // Deassert req1
    #10;
  endtask

  // Task to check state transition when req1 is active in REQ_1
  task test_req1_active_in_req1();
    req0 = 1; // Assert req0
    #15; // Increased wait time for DUT to respond
    req0 = 0; // Deassert req0
    req1 = 1; // Assert req1
    #15; // Increased wait time for DUT to respond
    if (!gnt1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req1 should be granted in REQ_1");
    req1 = 0; // Deassert req1
    #10;
  endtask

  // Task to check state transition when req1 is inactive in REQ_1
  task test_req1_inactive_in_req1();
    req2 = 1; // Assert req2
    #15; // Increased wait time for DUT to respond
    if (gnt1) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] gnt1 should not be granted when req2 is active");
    req2 = 0; // Deassert req2
    #10;
  endtask

  // Task to check state transition when req2 is active in REQ_2
  task test_req2_active_in_req2();
    req1 = 1; // Assert req1
    #15; // Increased wait time for DUT to respond
    req1 = 0; // Deassert req1
    req2 = 1; // Assert req2
    #15; // Increased wait time for DUT to respond
    if (!gnt2) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req2 should be granted in REQ_2");
    req2 = 0; // Deassert req2
    #10;
  endtask

  // Task to check state transition when req2 is inactive in REQ_2
  task test_req2_inactive_in_req2();
    req0 = 1; // Assert req0
    #15; // Increased wait time for DUT to respond
    if (gnt2) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] gnt2 should not be granted when req0 is active");
    req0 = 0; // Deassert req0
    #10;
  endtask

  // Task to check state transition when all masters are requesting
  task test_all_masters_requesting();
    req0 = 1; req1 = 1; req2 = 1; // Assert all requests
    #15; // Increased wait time for DUT to respond
    if (!gnt0) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] req0 should be granted when all masters request");
    req0 = 0; // Deassert req0
    #10;
  endtask

  // Task to check state transition when no master is requesting
  task test_no_master_requesting();
    req0 = 0; req1 = 0; req2 = 0; // Deassert all requests
    #15; // Increased wait time for DUT to respond
    if (gnt0 || gnt1 || gnt2) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] No grants should be active when no masters request");
    #10;
  endtask

endmodule
