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

  // Test procedure
  initial begin
    // Reset DUT
    rst = 1;
    #10;
    rst = 0;
    #10;

    // Test cases
    req0 = 1; req1 = 0; req2 = 0; // req0_active_in_req0
    #5; @(posedge clk); // Wait for clock edge
    check_grant(1, 0, 0);
    
    req0 = 0; req1 = 0; req2 = 0; // no_master_requesting
    #5; @(posedge clk); // Wait for clock edge
    check_grant(0, 0, 0);
    
    req0 = 0; req1 = 1; req2 = 0; // req1_active_in_req1
    #5; @(posedge clk); // Wait for clock edge
    check_grant(0, 1, 0);
    
    req0 = 0; req1 = 0; req2 = 0; // no_master_requesting
    #5; @(posedge clk); // Wait for clock edge
    check_grant(0, 0, 0);
    
    req0 = 0; req1 = 0; req2 = 1; // req2_active_in_req2
    #5; @(posedge clk); // Wait for clock edge
    check_grant(0, 0, 1);
    
    req0 = 0; req1 = 0; req2 = 0; // no_master_requesting
    #5; @(posedge clk); // Wait for clock edge
    check_grant(0, 0, 0);
    
    req0 = 1; req1 = 1; req2 = 1; // all_masters_requesting
    #5; @(posedge clk); // Wait for clock edge
    check_grant(1, 0, 0); // Master 0 should be granted first

    req0 = 0; req1 = 1; req2 = 1; // req1_active_in_req1
    #5; @(posedge clk); // Wait for clock edge
    check_grant(0, 1, 0);
    
    req0 = 0; req1 = 0; req2 = 1; // req2_active_in_req2
    #5; @(posedge clk); // Wait for clock edge
    check_grant(0, 0, 1);
    
    req0 = 0; req1 = 0; req2 = 0; // no_master_requesting
    #5; @(posedge clk); // Wait for clock edge
    check_grant(0, 0, 0);

    // End of tests
    $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
    $finish;
  end

  // Task to check grant signals
  task check_grant(input int expected_gnt0, input int expected_gnt1, input int expected_gnt2);
    // Sample outputs after the clock edge
    if (gnt0 !== expected_gnt0) 
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Expected gnt0=%0d, got %0d", expected_gnt0, gnt0);
    if (gnt1 !== expected_gnt1) 
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Expected gnt1=%0d, got %0d", expected_gnt1, gnt1);
    if (gnt2 !== expected_gnt2) 
      $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Expected gnt2=%0d, got %0d", expected_gnt2, gnt2);
  endtask

endmodule
