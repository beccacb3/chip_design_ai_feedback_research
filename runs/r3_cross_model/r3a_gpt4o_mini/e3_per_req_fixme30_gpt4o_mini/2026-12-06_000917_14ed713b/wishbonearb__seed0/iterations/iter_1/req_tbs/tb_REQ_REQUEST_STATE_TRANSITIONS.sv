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

  // Reset procedure
  task reset_dut;
    begin
      rst = 1;
      #10;
      rst = 0;
      #10;
    end
  endtask

  // Check grant signals
  task check_grant(input int expected_grant);
    begin
      if (gnt0 !== (expected_grant == 0)) 
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] gnt0 mismatch");
      if (gnt1 !== (expected_grant == 1)) 
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] gnt1 mismatch");
      if (gnt2 !== (expected_grant == 2)) 
        $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] gnt2 mismatch");
    end
  endtask

  // Test scenarios
  initial begin
    reset_dut;

    // Scenario 1: req0 active in REQ_0
    req0 = 1; req1 = 0; req2 = 0;
    #10; // Allow time for DUT to process
    check_grant(0); // gnt0 should be high

    // Scenario 2: req0 inactive in REQ_0
    req0 = 0; req1 = 1; req2 = 0;
    #10; // Allow time for DUT to process
    check_grant(1); // gnt1 should be high

    // Scenario 3: req1 active in REQ_1
    req0 = 0; req1 = 1; req2 = 0;
    #10; // Allow time for DUT to process
    check_grant(1); // gnt1 should still be high

    // Scenario 4: req1 inactive in REQ_1
    req0 = 0; req1 = 0; req2 = 1;
    #10; // Allow time for DUT to process
    check_grant(2); // gnt2 should be high

    // Scenario 5: req2 active in REQ_2
    req0 = 0; req1 = 0; req2 = 1;
    #10; // Allow time for DUT to process
    check_grant(2); // gnt2 should still be high

    // Scenario 6: req2 inactive in REQ_2
    req0 = 1; req1 = 1; req2 = 0;
    #10; // Allow time for DUT to process
    check_grant(0); // gnt0 should be high

    // Scenario 7: All masters requesting
    req0 = 1; req1 = 1; req2 = 1;
    #10; // Allow time for DUT to process
    check_grant(0); // gnt0 should be high

    // Scenario 8: No master requesting
    req0 = 0; req1 = 0; req2 = 0;
    #10; // Allow time for DUT to process
    check_grant(0); // gnt0 should be low

    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
    $finish;
  end

endmodule
