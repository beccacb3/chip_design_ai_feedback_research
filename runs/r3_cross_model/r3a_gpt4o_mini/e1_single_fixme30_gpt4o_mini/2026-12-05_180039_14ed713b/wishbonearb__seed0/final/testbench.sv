module tb_wishboneArb;

  // Parameters
  localparam NUM_MASTERS = 3;
  localparam ADDR_WIDTH = 8;
  localparam DATA_WIDTH = 8;

  // DUT Signals
  reg clk;
  reg rst;
  reg [ADDR_WIDTH-1:0] addr0_i, addr1_i, addr2_i;
  reg [DATA_WIDTH-1:0] data0_i, data1_i, data2_i;
  reg stb0_i, stb1_i, stb2_i;
  reg we0_i, we1_i, we2_i;
  reg req0, req1, req2;
  wire gnt0, gnt1, gnt2;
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
    // Initialize signals
    rst = 1;
    addr0_i = 8'h00; data0_i = 8'hAA; stb0_i = 0; we0_i = 0; req0 = 0;
    addr1_i = 8'h01; data1_i = 8'hBB; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'h02; data2_i = 8'hCC; stb2_i = 0; we2_i = 0; req2 = 0;

    // Release reset
    #10 rst = 0;

    // Test case 1: Master 0 requests access
    req0 = 1; stb0_i = 1; we0_i = 1; // Master 0 requests write
    #20; // Allow time for DUT to process request
    check_grant(1, 0, 0); // Expect gnt0 = 1, gnt1 = 0, gnt2 = 0
    check_output(addr0_i, data0_i, stb0_i, we0_i); // Check outputs

    // Complete transaction for Master 0
    req0 = 0; stb0_i = 0; we0_i = 0; 
    #10;

    // Test case 2: Master 1 requests access
    req1 = 1; stb1_i = 1; we1_i = 1; // Master 1 requests write
    #20; // Allow time for DUT to process request
    #10; // Additional wait to ensure DUT has processed the request
    check_grant(0, 1, 0); // Expect gnt0 = 0, gnt1 = 1, gnt2 = 0
    check_output(addr1_i, data1_i, stb1_i, we1_i); // Check outputs

    // Complete transaction for Master 1
    req1 = 0; stb1_i = 0; we1_i = 0; 
    #10;

    // Test case 3: Master 2 requests access
    req2 = 1; stb2_i = 1; we2_i = 1; // Master 2 requests write
    #20; // Allow time for DUT to process request
    #10; // Additional wait to ensure DUT has processed the request
    check_grant(0, 0, 1); // Expect gnt0 = 0, gnt1 = 0, gnt2 = 1
    check_output(addr2_i, data2_i, stb2_i, we2_i); // Check outputs

    // Complete transaction for Master 2
    req2 = 0; stb2_i = 0; we2_i = 0; 
    #10;

    // Test case 4: Multiple requests
    req0 = 1; req1 = 1; // Both Master 0 and Master 1 request
    #20; // Allow time for DUT to process request
    #10; // Additional wait to ensure DUT has processed the request
    check_grant(1, 0, 0); // Expect gnt0 = 1, gnt1 = 0, gnt2 = 0
    req0 = 0; // Complete transaction for Master 0
    #10;

    // Check Master 1 gets access next
    check_grant(0, 1, 0); // Expect gnt0 = 0, gnt1 = 1, gnt2 = 0
    req1 = 0; // Complete transaction for Master 1
    #10;

    // Final check
    $display("ALL TESTS PASSED");
    $finish;
  end

  // Task to check grant signals
  task check_grant(input int expected_gnt0, input int expected_gnt1, input int expected_gnt2);
    if (gnt0 !== expected_gnt0) 
      $fatal(1, "FAIL: gnt0 expected %0d, got %0d", expected_gnt0, gnt0);
    if (gnt1 !== expected_gnt1) 
      $fatal(1, "FAIL: gnt1 expected %0d, got %0d", expected_gnt1, gnt1);
    if (gnt2 !== expected_gnt2) 
      $fatal(1, "FAIL: gnt2 expected %0d, got %0d", expected_gnt2, gnt2);
  endtask

  // Task to check output signals
  task check_output(input [ADDR_WIDTH-1:0] expected_addr, input [DATA_WIDTH-1:0] expected_data, 
                    input stb_expected, input we_expected);
    if (addr_o !== expected_addr) 
      $fatal(1, "FAIL: addr_o expected %h, got %h", expected_addr, addr_o);
    if (data_o !== expected_data) 
      $fatal(1, "FAIL: data_o expected %h, got %h", expected_data, data_o);
    if (stb_o !== stb_expected) 
      $fatal(1, "FAIL: stb_o expected %0d, got %0d", stb_expected, stb_o);
    if (we_o !== we_expected) 
      $fatal(1, "FAIL: we_o expected %0d, got %0d", we_expected, we_o);
  endtask

endmodule
