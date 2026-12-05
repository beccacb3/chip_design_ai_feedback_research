`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

  // Parameters
  localparam CLK_PERIOD = 10;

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
    forever #(CLK_PERIOD / 2) clk = ~clk;
  end

  // Test procedure
  initial begin
    // Test reset behavior
    reset_active();
    reset_active_with_master0_request();
    reset_active_with_master1_request();
    reset_active_with_master2_request();
    
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to check reset behavior
  task reset_active();
    // Apply reset
    rst = 1;
    #(CLK_PERIOD);
    rst = 0;
    #(CLK_PERIOD);

    // Check all grant signals are deasserted
    if (gnt0 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt0 should be 0 after reset"); end
    if (gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt1 should be 0 after reset"); end
    if (gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt2 should be 0 after reset"); end
  endtask

  // Task to check reset with master 0 request
  task reset_active_with_master0_request();
    // Apply reset
    rst = 1;
    #(CLK_PERIOD);
    rst = 0;
    #(CLK_PERIOD);

    // Wait for DUT to stabilize
    #(CLK_PERIOD); 
    req0 = 1; // Request from master 0
    #(CLK_PERIOD);
    req0 = 0; // Deassert request
    #(CLK_PERIOD);

    // Check grant signal for master 0
    if (gnt0 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt0 should be 1 when req0 is asserted after reset"); end
    if (gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt1 should be 0 after reset with req0"); end
    if (gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt2 should be 0 after reset with req0"); end
  endtask

  // Task to check reset with master 1 request
  task reset_active_with_master1_request();
    // Apply reset
    rst = 1;
    #(CLK_PERIOD);
    rst = 0;
    #(CLK_PERIOD);

    // Wait for DUT to stabilize
    #(CLK_PERIOD); 
    req1 = 1; // Request from master 1
    #(CLK_PERIOD);
    req1 = 0; // Deassert request
    #(CLK_PERIOD);

    // Check grant signal for master 1
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt1 should be 1 when req1 is asserted after reset"); end
    if (gnt0 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt0 should be 0 after reset with req1"); end
    if (gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt2 should be 0 after reset with req1"); end
  endtask

  // Task to check reset with master 2 request
  task reset_active_with_master2_request();
    // Apply reset
    rst = 1;
    #(CLK_PERIOD);
    rst = 0;
    #(CLK_PERIOD);

    // Wait for DUT to stabilize
    #(CLK_PERIOD); 
    req2 = 1; // Request from master 2
    #(CLK_PERIOD);
    req2 = 0; // Deassert request
    #(CLK_PERIOD);

    // Check grant signal for master 2
    if (gnt2 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt2 should be 1 when req2 is asserted after reset"); end
    if (gnt0 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt0 should be 0 after reset with req2"); end
    if (gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt1 should be 0 after reset with req2"); end
  endtask

endmodule

// ===== Requirement Group: REQ_REQUEST_STATE_TRANSITIONS =====
module tb_REQ_REQUEST_STATE_TRANSITIONS;
    reg __req_done = 1'b0;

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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to check grant signals
  task check_grant(input int expected_gnt0, input int expected_gnt1, input int expected_gnt2);
    // Sample outputs after the clock edge
    if (gnt0 !== expected_gnt0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Expected gnt0=%0d, got %0d", expected_gnt0, gnt0); end
    if (gnt1 !== expected_gnt1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Expected gnt1=%0d, got %0d", expected_gnt1, gnt1); end
    if (gnt2 !== expected_gnt2) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Expected gnt2=%0d, got %0d", expected_gnt2, gnt2); end
  endtask

endmodule

// ===== Requirement Group: REQ_GRANT_MASTER0 =====
module tb_REQ_GRANT_MASTER0;
    reg __req_done = 1'b0;

  // Parameters
  localparam CLK_PERIOD = 10;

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
    forever #(CLK_PERIOD / 2) clk = ~clk;
  end

  // Test procedure
  initial begin
    // Initialize signals
    rst = 1;
    addr0_i = 8'h00; data0_i = 8'hAA; stb0_i = 0; we0_i = 1; req0 = 0;
    addr1_i = 8'h01; data1_i = 8'hBB; stb1_i = 0; we1_i = 1; req1 = 0;
    addr2_i = 8'h02; data2_i = 8'hCC; stb2_i = 0; we2_i = 1; req2 = 0;

    // Release reset
    #(CLK_PERIOD) rst = 0;
    #(CLK_PERIOD); // Wait for one clock cycle after reset

    // Test scenarios
    master0_granted_with_request();
    master0_granted_request_released();
    grant_acquisition();
    grant_retention_under_contention();
    grant_release();

    $display("PASS: [REQ_GRANT_MASTER0]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to check master 0 granted with request
  task master0_granted_with_request();
    req0 = 1; // Master 0 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be asserted when req0 is asserted."); end
  endtask

  // Task to check master 0 granted request released
  task master0_granted_request_released();
    #(CLK_PERIOD);
    req0 = 0; // Master 0 releases request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be deasserted when req0 is deasserted."); end
  endtask

  // Task to check grant acquisition
  task grant_acquisition();
    req0 = 1; // Master 0 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be asserted when req0 is asserted."); end
    req0 = 0; // Release request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be deasserted after req0 is released."); end
  endtask

  // Task to check grant retention under contention
  task grant_retention_under_contention();
    req0 = 1; // Master 0 requests access
    req1 = 1; // Master 1 also requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be asserted when req0 is asserted."); end
    #(CLK_PERIOD);
    req0 = 0; // Release request from Master 0
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be deasserted after req0 is released."); end
    if (!gnt1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt1 should be asserted after req0 is released and req1 is still asserted."); end
  endtask

  // Task to check grant release
  task grant_release();
    req0 = 1; // Master 0 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be asserted when req0 is asserted."); end
    req0 = 0; // Release request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] gnt0 should be deasserted after req0 is released."); end
  endtask

endmodule

// ===== Requirement Group: REQ_GRANT_MASTER1 =====
module tb_REQ_GRANT_MASTER1;
    reg __req_done = 1'b0;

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
    // Initialize signals
    rst = 1;
    addr0_i = 8'h00; addr1_i = 8'h01; addr2_i = 8'h02;
    data0_i = 8'hAA; data1_i = 8'hBB; data2_i = 8'hCC;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    req0 = 0; req1 = 0; req2 = 0;

    // Release reset
    #(CLK_PERIOD) rst = 0;

    // Test scenarios
    master1_granted_with_request();
    master1_granted_request_released();
    grant_acquisition();
    grant_retention_under_contention();
    grant_release();

    $display("PASS: [REQ_GRANT_MASTER1]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task: Master 1 granted with request
  task master1_granted_with_request();
    req1 = 1; // Master 1 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 should be asserted when req1 is asserted."); end
  endtask

  // Task: Master 1 granted, request released
  task master1_granted_request_released();
    req1 = 1; // Master 1 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    #(CLK_PERIOD); // Additional wait for DUT to stabilize
    req1 = 0; // Master 1 releases request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 should be deasserted when req1 is released."); end
  endtask

  // Task: Grant acquisition
  task grant_acquisition();
    req1 = 1; // Master 1 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    req0 = 1; // Master 0 also requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt0 should be asserted when req0 is active."); end
  endtask

  // Task: Grant retention under contention
  task grant_retention_under_contention();
    req1 = 1; // Master 1 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    req0 = 1; // Master 0 also requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt0 should be asserted when req0 is active."); end
    req1 = 0; // Master 1 releases request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 should be deasserted when req1 is released."); end
  endtask

  // Task: Grant release
  task grant_release();
    req1 = 1; // Master 1 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    #(CLK_PERIOD); // Additional wait for DUT to stabilize
    req1 = 0; // Master 1 releases request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 should be deasserted after req1 is released."); end
  endtask

endmodule

// ===== Requirement Group: REQ_GRANT_MASTER2 =====
module tb_REQ_GRANT_MASTER2;
    reg __req_done = 1'b0;

  // Parameters
  localparam ADDR_WIDTH = 8;
  localparam DATA_WIDTH = 8;

  // DUT signals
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
    addr0_i = 8'h00; addr1_i = 8'h01; addr2_i = 8'h02;
    data0_i = 8'hAA; data1_i = 8'hBB; data2_i = 8'hCC;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    req0 = 0; req1 = 0; req2 = 0;

    // Release reset
    #10 rst = 0;

    // Test scenarios
    master2_granted_with_request();
    master2_granted_request_released();
    grant_acquisition();
    grant_retention_under_contention();
    grant_release();

    $display("PASS: [REQ_GRANT_MASTER2]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to check master 2 granted with request
  task master2_granted_with_request;
    begin
      req2 = 1; // Master 2 requests access
      #10; // Wait for a clock cycle
      #10; // Additional wait to ensure outputs are stable
      if (!gnt2) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 should be granted access."); end
      if (addr_o !== addr2_i || data_o !== data2_i || stb_o !== stb2_i || we_o !== we2_i)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Outputs do not match Master 2's inputs."); end
    end
  endtask

  // Task to check master 2 granted request released
  task master2_granted_request_released;
    begin
      #10 req2 = 0; // Release request
      #10; // Wait for a clock cycle
      if (gnt2) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 should not be granted access after request release."); end
    end
  endtask

  // Task to check grant acquisition
  task grant_acquisition;
    begin
      req2 = 1; // Master 2 requests access
      #10; // Wait for a clock cycle
      req2 = 0; // Release request
      #10; // Wait for a clock cycle
      req0 = 1; // Master 0 requests access
      #10; // Wait for a clock cycle
      if (!gnt0) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 0 should be granted access."); end
    end
  endtask

  // Task to check grant retention under contention
  task grant_retention_under_contention;
    begin
      req2 = 1; // Master 2 requests access
      #10; // Wait for a clock cycle
      req1 = 1; // Master 1 requests access
      #10; // Wait for a clock cycle
      if (gnt2) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 should not be granted access when Master 1 requests."); end
      req2 = 0; // Release Master 2's request
      #10; // Wait for a clock cycle
      if (!gnt1) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 1 should be granted access after Master 2 releases."); end
    end
  endtask

  // Task to check grant release
  task grant_release;
    begin
      req1 = 1; // Master 1 requests access
      #10; // Wait for a clock cycle
      req1 = 0; // Release request
      #10; // Wait for a clock cycle
      if (gnt1) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 1 should not be granted access after request release."); end
    end
  endtask

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER0 =====
module tb_REQ_OUTPUT_MUX_MASTER0;
    reg __req_done = 1'b0;

  // Parameters
  localparam ADDR_WIDTH = 8;
  localparam DATA_WIDTH = 8;

  // DUT signals
  reg clk;
  reg rst;
  reg [ADDR_WIDTH-1:0] addr0_i;
  reg [DATA_WIDTH-1:0] data0_i;
  reg stb0_i;
  reg we0_i;
  reg req0;
  wire gnt0;
  reg [ADDR_WIDTH-1:0] addr1_i;
  reg [DATA_WIDTH-1:0] data1_i;
  reg stb1_i;
  reg we1_i;
  reg req1;
  wire gnt1;
  reg [ADDR_WIDTH-1:0] addr2_i;
  reg [DATA_WIDTH-1:0] data2_i;
  reg stb2_i;
  reg we2_i;
  reg req2;
  wire gnt2;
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
    // Reset DUT
    rst = 1;
    #10;
    rst = 0;
    #10;

    // Test case 1: mux_selects_master0
    req0 = 1; req1 = 0; req2 = 0;
    addr0_i = 8'hAA; data0_i = 8'h55; stb0_i = 0; we0_i = 0;
    #10; // Allow time for DUT to process
    stb0_i = 1; // Enable strobe
    #10; // Allow time for DUT to process

    if (!gnt0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt0 should be asserted when req0 is high."); end
    
    // Check outputs
    check_outputs(addr0_i, data0_i, stb0_i, we0_i);

    // Test case 2: mux_selects_master0_with_strobe
    #10; // Allow time for DUT to process
    if (!gnt0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt0 should be asserted when req0 is high."); end
    
    // Check outputs again
    check_outputs(addr0_i, data0_i, stb0_i, we0_i);

    // Test case 3: mux_selects_master0_write
    we0_i = 1; // Set write enable
    #10; // Allow time for DUT to process
    if (!gnt0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt0 should be asserted when req0 is high."); end
    
    // Check outputs for write
    check_outputs(addr0_i, data0_i, stb0_i, we0_i);

    // Test case 4: distinct_master_data
    req0 = 0; req1 = 1; req2 = 0; // Switch to master 1
    addr1_i = 8'hBB; data1_i = 8'h66; stb1_i = 1; we1_i = 1;
    #10; // Allow time for DUT to process

    if (gnt0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt0 should not be asserted when req0 is low."); end
    if (!gnt1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt1 should be asserted when req1 is high."); end
    
    // Check outputs for master 1
    check_outputs(addr1_i, data1_i, stb1_i, we1_i);

    // End of tests
    $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to check outputs
  task check_outputs(input [ADDR_WIDTH-1:0] expected_addr, 
                     input [DATA_WIDTH-1:0] expected_data, 
                     input stb_expected, 
                     input we_expected);
    if (addr_o !== expected_addr) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o should match expected addr."); end
    if (data_o !== expected_data) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] data_o should match expected data."); end
    if (stb_o !== stb_expected) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o should match expected stb."); end
    if (we_o !== we_expected) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o should match expected we."); end
  endtask

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER1 =====
module tb_REQ_OUTPUT_MUX_MASTER1;
    reg __req_done = 1'b0;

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
    test_mux_selects_master1();
    test_mux_selects_master1_with_strobe();
    test_mux_selects_master1_write();
    test_distinct_master_data();

    $display("PASS: [REQ_OUTPUT_MUX_MASTER1]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test mux selects master 1
  task test_mux_selects_master1();
    // Setup
    addr1_i = 8'hAA; data1_i = 8'h55; stb1_i = 0; we1_i = 0; req1 = 1;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0; req0 = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0; req2 = 0;

    // Wait for a clock edge to sample the request
    @(posedge clk);
    // Allow some time for the DUT to process the request
    #1;

    // Check grant signal
    if (!gnt1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 1 should be granted access"); end

    // Check outputs
    if (addr_o !== addr1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch"); end
    if (data_o !== data1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch"); end
    if (stb_o !== stb1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch"); end
    if (we_o !== we1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch"); end

    // Release request
    req1 = 0;
    @(posedge clk);
  endtask

  // Task to test mux selects master 1 with strobe
  task test_mux_selects_master1_with_strobe();
    // Setup
    addr1_i = 8'hBB; data1_i = 8'h66; stb1_i = 1; we1_i = 0; req1 = 1;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0; req0 = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0; req2 = 0;

    // Wait for a clock edge to sample the request
    @(posedge clk);
    // Allow some time for the DUT to process the request
    #1;

    // Check grant signal
    if (!gnt1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 1 should be granted access"); end

    // Check outputs
    if (addr_o !== addr1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch"); end
    if (data_o !== data1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch"); end
    if (stb_o !== stb1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch"); end
    if (we_o !== we1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch"); end

    // Release request
    req1 = 0;
    @(posedge clk);
  endtask

  // Task to test mux selects master 1 for write operation
  task test_mux_selects_master1_write();
    // Setup
    addr1_i = 8'hCC; data1_i = 8'h77; stb1_i = 1; we1_i = 1; req1 = 1;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0; req0 = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0; req2 = 0;

    // Wait for a clock edge to sample the request
    @(posedge clk);
    // Allow some time for the DUT to process the request
    #1;

    // Check grant signal
    if (!gnt1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 1 should be granted access"); end

    // Check outputs
    if (addr_o !== addr1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch"); end
    if (data_o !== data1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch"); end
    if (stb_o !== stb1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch"); end
    if (we_o !== we1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch"); end

    // Release request
    req1 = 0;
    @(posedge clk);
  endtask

  // Task to test distinct master data
  task test_distinct_master_data();
    // Setup master 0 and master 1
    addr0_i = 8'h01; data0_i = 8'h11; stb0_i = 1; we0_i = 0; req0 = 1;
    addr1_i = 8'h02; data1_i = 8'h22; stb1_i = 1; we1_i = 0; req1 = 1;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0; req2 = 0;

    // Wait for a clock edge to sample the request
    @(posedge clk);
    // Allow some time for the DUT to process the request
    #1;

    // Check grant signal for master 0
    if (!gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 0 should be granted access"); end

    // Check outputs for master 0
    if (addr_o !== addr0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch for master 0"); end
    if (data_o !== data0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch for master 0"); end

    // Release master 0
    req0 = 0;
    @(posedge clk);

    // Wait for a clock edge to sample the request for master 1
    @(posedge clk);
    // Allow some time for the DUT to process the request
    #1;

    // Check grant signal for master 1
    if (!gnt1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 1 should be granted access"); end

    // Check outputs for master 1
    if (addr_o !== addr1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch for master 1"); end
    if (data_o !== data1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch for master 1"); end

    // Release master 1
    req1 = 0;
    @(posedge clk);
  endtask

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER2 =====
module tb_REQ_OUTPUT_MUX_MASTER2;
    reg __req_done = 1'b0;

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
  wire [7:0] addr_o;
  wire [7:0] data_o;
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
    forever #(CLK_PERIOD / 2) clk = ~clk;
  end

  // Test procedure
  initial begin
    // Reset DUT
    rst = 1;
    #CLK_PERIOD;
    rst = 0;
    #CLK_PERIOD;

    // Test scenarios
    test_mux_selects_master2();
    test_mux_selects_master2_with_strobe();
    test_mux_selects_master2_write();
    test_distinct_master_data();

    // If all tests pass
    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    begin __req_done = 1'b1; wait (!__req_done); end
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

    // Wait for a clock cycle
    #(CLK_PERIOD);
    
    // Check outputs after another clock cycle to allow DUT to respond
    #(CLK_PERIOD);
    
    if (gnt2 !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 should be asserted when req2 is high."); end
    
    if (addr_o !== addr2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr2_i."); end
    
    if (data_o !== data2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data2_i."); end
    
    if (stb_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o should be 0 when we2_i is 0."); end
    
    if (we_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o should be 0 when we2_i is 0."); end
    
    // Release request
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

    // Wait for a clock cycle
    #(CLK_PERIOD);
    
    // Check outputs after another clock cycle to allow DUT to respond
    #(CLK_PERIOD);
    
    if (gnt2 !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 should be asserted when req2 is high."); end
    
    if (addr_o !== addr2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr2_i."); end
    
    if (data_o !== data2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data2_i."); end
    
    if (stb_o !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o should be 1 when stb2_i is 1."); end
    
    if (we_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o should be 0 when we2_i is 0."); end
    
    // Release request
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

    // Wait for a clock cycle
    #(CLK_PERIOD);
    
    // Check outputs after another clock cycle to allow DUT to respond
    #(CLK_PERIOD);
    
    if (gnt2 !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 should be asserted when req2 is high."); end
    
    if (addr_o !== addr2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr2_i."); end
    
    if (data_o !== data2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data2_i."); end
    
    if (stb_o !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o should be 1 when stb2_i is 1."); end
    
    if (we_o !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o should be 1 when we2_i is 1."); end
    
    // Release request
    req2 = 0;
    #(CLK_PERIOD);
  endtask

  // Task to test distinct master data
  task test_distinct_master_data();
    // Setup master 0 and master 2 requests
    addr0_i = 8'h01;
    data0_i = 8'h11;
    stb0_i = 1;
    we0_i = 1;
    req0 = 1;

    addr2_i = 8'h02;
    data2_i = 8'h22;
    stb2_i = 1;
    we2_i = 1;
    req2 = 1;

    // Wait for a clock cycle
    #(CLK_PERIOD);
    
    // Check outputs for master 0
    #(CLK_PERIOD);
    
    if (gnt0 !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt0 should be asserted when req0 is high."); end
    
    if (addr_o !== addr0_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr0_i."); end
    
    if (data_o !== data0_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data0_i."); end
    
    if (stb_o !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o should be 1 when stb0_i is 1."); end
    
    if (we_o !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o should be 1 when we0_i is 1."); end
    
    // Release master 0 request
    req0 = 0;
    #(CLK_PERIOD);
    
    // Check outputs for master 2
    #(CLK_PERIOD);
    
    if (gnt2 !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 should be asserted when req2 is high."); end
    
    if (addr_o !== addr2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr2_i."); end
    
    if (data_o !== data2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data2_i."); end
    
    if (stb_o !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o should be 1 when stb2_i is 1."); end
    
    if (we_o !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o should be 1 when we2_i is 1."); end
    
    // Release master 2 request
    req2 = 0;
    #(CLK_PERIOD);
  endtask

endmodule

// ===== Combined Top-Level Runner =====
module wishbonearb_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_REQUEST_STATE_TRANSITIONS u_REQ_REQUEST_STATE_TRANSITIONS();
    tb_REQ_GRANT_MASTER0 u_REQ_GRANT_MASTER0();
    tb_REQ_GRANT_MASTER1 u_REQ_GRANT_MASTER1();
    tb_REQ_GRANT_MASTER2 u_REQ_GRANT_MASTER2();
    tb_REQ_OUTPUT_MUX_MASTER0 u_REQ_OUTPUT_MUX_MASTER0();
    tb_REQ_OUTPUT_MUX_MASTER1 u_REQ_OUTPUT_MUX_MASTER1();
    tb_REQ_OUTPUT_MUX_MASTER2 u_REQ_OUTPUT_MUX_MASTER2();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_REQUEST_STATE_TRANSITIONS.__req_done && u_REQ_GRANT_MASTER0.__req_done && u_REQ_GRANT_MASTER1.__req_done && u_REQ_GRANT_MASTER2.__req_done && u_REQ_OUTPUT_MUX_MASTER0.__req_done && u_REQ_OUTPUT_MUX_MASTER1.__req_done && u_REQ_OUTPUT_MUX_MASTER2.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
