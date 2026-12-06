`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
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

  // Task to check grant signals
  task check_grants(input logic expected_gnt0, input logic expected_gnt1, input logic expected_gnt2);
    @(posedge clk);
    if (gnt0 !== expected_gnt0 || gnt1 !== expected_gnt1 || gnt2 !== expected_gnt2) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Grant signals mismatch: gnt0=%b, gnt1=%b, gnt2=%b", gnt0, gnt1, gnt2); end
  endtask

  // Test procedure
  initial begin
    // Initialize signals
    rst = 1;
    addr0_i = 8'h00; addr1_i = 8'h00; addr2_i = 8'h00;
    data0_i = 8'h00; data1_i = 8'h00; data2_i = 8'h00;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    req0 = 0; req1 = 0; req2 = 0;

    // Test reset behavior
    @(posedge clk);
    rst = 1; // Assert reset
    @(posedge clk);
    rst = 0; // Deassert reset

    // Check all grant signals are deasserted
    check_grants(0, 0, 0);

    // Check Master 0 access after reset
    req0 = 1; // Request from master 0
    @(posedge clk);
    check_grants(1, 0, 0);

    // Reset with master 0 requesting
    rst = 1; // Assert reset
    @(posedge clk);
    rst = 0; // Deassert reset
    check_grants(0, 0, 0); // Check grants after reset

    // Check Master 0 access after reset
    req0 = 1; // Request from master 0
    @(posedge clk);
    check_grants(1, 0, 0);

    // Reset with master 1 requesting
    req1 = 1; // Request from master 1
    rst = 1; // Assert reset
    @(posedge clk);
    rst = 0; // Deassert reset
    check_grants(0, 0, 0); // Check grants after reset

    // Reset with master 2 requesting
    req2 = 1; // Request from master 2
    rst = 1; // Assert reset
    @(posedge clk);
    rst = 0; // Deassert reset
    check_grants(0, 0, 0); // Check grants after reset

    // If all checks pass
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] gnt0 mismatch"); end
      if (gnt1 !== (expected_grant == 1)) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] gnt1 mismatch"); end
      if (gnt2 !== (expected_grant == 2)) 
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] gnt2 mismatch"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_GRANT_MASTER0 =====
module tb_REQ_GRANT_MASTER0;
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
    addr0_i = 8'h00; data0_i = 8'hAA; stb0_i = 0; we0_i = 1; req0 = 0;
    addr1_i = 8'h01; data1_i = 8'hBB; stb1_i = 0; we1_i = 1; req1 = 0;
    addr2_i = 8'h02; data2_i = 8'hCC; stb2_i = 0; we2_i = 1; req2 = 0;

    // Release reset
    #(CLK_PERIOD) rst = 0;

    // Test scenarios
    master0_granted_with_request();
    master0_granted_request_released();
    grant_acquisition();
    grant_retention_under_contention();
    grant_release();

    $display("PASS: [REQ_GRANT_MASTER0]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task: Master 0 granted with request
  task master0_granted_with_request();
    req0 = 1; // Master 0 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 should be granted access."); end
    if (addr_o !== addr0_i || data_o !== data0_i || stb_o !== stb0_i || we_o !== we0_i)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Outputs do not match Master 0's inputs."); end
  endtask

  // Task: Master 0 granted, request released
  task master0_granted_request_released();
    #(CLK_PERIOD); // Wait for one clock cycle
    req0 = 0; // Master 0 releases request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 should not be granted access after request release."); end
  endtask

  // Task: Grant acquisition
  task grant_acquisition();
    req0 = 1; // Master 0 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 should be granted access."); end
    req0 = 0; // Release request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 should not be granted access after request release."); end
  endtask

  // Task: Grant retention under contention
  task grant_retention_under_contention();
    req0 = 1; // Master 0 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    req1 = 1; // Master 1 also requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 should still be granted access."); end
    req0 = 0; // Release Master 0's request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 0 should not be granted access after request release."); end
    if (!gnt1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 1 should be granted access after Master 0 releases."); end
  endtask

  // Task: Grant release
  task grant_release();
    req1 = 0; // Master 1 releases request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Master 1 should not be granted access after request release."); end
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

  // Task to check master 1 granted with request
  task master1_granted_with_request();
    req1 = 1; // Master 1 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 should be asserted when req1 is asserted."); end
    if (addr_o !== addr1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] addr_o should match addr1_i when gnt1 is asserted."); end
    if (data_o !== data1_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] data_o should match data1_i when gnt1 is asserted."); end
    if (!stb_o) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] stb_o should be asserted when gnt1 is asserted."); end
    if (!we_o) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] we_o should match we1_i when gnt1 is asserted."); end
  endtask

  // Task to check master 1 granted request released
  task master1_granted_request_released();
    #(CLK_PERIOD); // Wait for one clock cycle
    req1 = 0; // Master 1 releases request
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 should be deasserted when req1 is deasserted."); end
  endtask

  // Task to check grant acquisition
  task grant_acquisition();
    req1 = 1; // Master 1 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    req1 = 0; // Release request
    req2 = 1; // Master 2 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt2 should not be asserted when req1 was active."); end
  endtask

  // Task to check grant retention under contention
  task grant_retention_under_contention();
    req1 = 1; // Master 1 requests access
    req2 = 1; // Master 2 also requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 should be asserted when both req1 and req2 are asserted."); end
    req1 = 0; // Release request from Master 1
    #(CLK_PERIOD); // Wait for one clock cycle
    if (gnt1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 should be deasserted after req1 is released."); end
  endtask

  // Task to check grant release
  task grant_release();
    req1 = 1; // Master 1 requests access
    #(CLK_PERIOD); // Wait for one clock cycle
    req1 = 0; // Release request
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

  // Reset procedure
  task reset_dut;
    begin
      rst = 1;
      #10;
      rst = 0;
      #10;
    end
  endtask

  // Test procedure
  initial begin
    reset_dut();

    // Test 1: Master 2 granted with request
    req2 = 1;
    addr2_i = 8'hAA;
    data2_i = 8'h55;
    stb2_i = 1;
    we2_i = 1;
    #10; // Allow time for DUT to process

    if (!gnt2) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 should be granted access."); end
    end

    // Check outputs
    if (addr_o !== addr2_i) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] addr_o should match addr2_i."); end
    end
    if (data_o !== data2_i) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] data_o should match data2_i."); end
    end
    if (stb_o !== stb2_i) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] stb_o should match stb2_i."); end
    end
    if (we_o !== we2_i) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] we_o should match we2_i."); end
    end

    // Test 2: Master 2 granted request released
    req2 = 0;
    #10; // Allow time for DUT to process

    if (gnt2) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 2 should not be granted access after request release."); end
    end

    // Test 3: Grant acquisition under contention
    req0 = 1; // Request from master 0
    req1 = 1; // Request from master 1
    req2 = 1; // Request from master 2
    #10; // Allow time for DUT to process

    if (!gnt0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 0 should be granted access due to highest priority."); end
    end

    // Test 4: Grant retention under contention
    #10; // Allow time for DUT to process

    if (!gnt0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 0 should still be granted access."); end
    end

    // Test 5: Grant release
    req0 = 0; // Release master 0
    #10; // Allow time for DUT to process

    if (gnt0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 0 should not be granted access after request release."); end
    end

    // Final check: Ensure master 1 gets access next
    if (!gnt1) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master 1 should be granted access after Master 0 release."); end
    end

    $display("PASS: [REQ_GRANT_MASTER2]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER0 =====
module tb_REQ_OUTPUT_MUX_MASTER0;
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
    test_mux_selects_master0();
    test_mux_selects_master0_with_strobe();
    test_mux_selects_master0_write();
    test_distinct_master_data();

    // If all tests pass
    $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to test mux selects master 0
  task test_mux_selects_master0();
    // Setup
    addr0_i = 8'hAA; data0_i = 8'h55; stb0_i = 0; we0_i = 0; req0 = 1;
    addr1_i = 8'hBB; data1_i = 8'h66; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'hCC; data2_i = 8'h77; stb2_i = 0; we2_i = 0; req2 = 0;

    // Wait for a clock cycle
    @(posedge clk);
    // Wait for grant signal to stabilize
    wait(gnt0 === 1'b1);

    // Check outputs
    if (gnt0 !== 1'b1 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt signals incorrect"); end

    // Check address and data outputs
    if (addr_o !== addr0_i || data_o !== data0_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o or data_o incorrect"); end
  endtask

  // Task to test mux selects master 0 with strobe
  task test_mux_selects_master0_with_strobe();
    // Setup
    addr0_i = 8'hAA; data0_i = 8'h55; stb0_i = 1; we0_i = 0; req0 = 1;
    addr1_i = 8'hBB; data1_i = 8'h66; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'hCC; data2_i = 8'h77; stb2_i = 0; we2_i = 0; req2 = 0;

    // Wait for a clock cycle
    @(posedge clk);
    // Wait for grant signal to stabilize
    wait(gnt0 === 1'b1);

    // Check outputs
    if (gnt0 !== 1'b1 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt signals incorrect"); end

    // Check strobe output
    if (stb_o !== 1'b1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] stb_o incorrect"); end
  endtask

  // Task to test mux selects master 0 with write enable
  task test_mux_selects_master0_write();
    // Setup
    addr0_i = 8'hAA; data0_i = 8'h55; stb0_i = 1; we0_i = 1; req0 = 1;
    addr1_i = 8'hBB; data1_i = 8'h66; stb1_i = 0; we1_i = 0; req1 = 0;
    addr2_i = 8'hCC; data2_i = 8'h77; stb2_i = 0; we2_i = 0; req2 = 0;

    // Wait for a clock cycle
    @(posedge clk);
    // Wait for grant signal to stabilize
    wait(gnt0 === 1'b1);

    // Check outputs
    if (gnt0 !== 1'b1 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt signals incorrect"); end

    // Check write enable output
    if (we_o !== 1'b1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] we_o incorrect"); end
  endtask

  // Task to test distinct master data
  task test_distinct_master_data();
    // Setup
    addr0_i = 8'hAA; data0_i = 8'h55; stb0_i = 1; we0_i = 1; req0 = 1;
    addr1_i = 8'hBB; data1_i = 8'h66; stb1_i = 1; we1_i = 0; req1 = 1;
    addr2_i = 8'hCC; data2_i = 8'h77; stb2_i = 0; we2_i = 0; req2 = 0;

    // Wait for a clock cycle
    @(posedge clk);
    // Wait for grant signal to stabilize
    wait(gnt0 === 1'b1);

    // Check outputs for master 0
    if (gnt0 !== 1'b1 || gnt1 !== 1'b0 || gnt2 !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt signals incorrect for master 0"); end

    // Check address and data outputs for master 0
    if (addr_o !== addr0_i || data_o !== data0_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o or data_o incorrect for master 0"); end

    // Wait for another clock cycle
    @(posedge clk);
    // Wait for grant signal to stabilize for master 1
    wait(gnt1 === 1'b1);

    // Check outputs for master 1
    if (gnt1 !== 1'b1 || gnt0 !== 1'b0 || gnt2 !== 1'b0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] gnt signals incorrect for master 1"); end

    // Check address and data outputs for master 1
    if (addr_o !== addr1_i || data_o !== data1_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] addr_o or data_o incorrect for master 1"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // Task to check mux selects master 1
  task mux_selects_master1();
    req1 = 1; // Request from master 1
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 1 not granted access"); end

    // Check outputs
    if (addr_o !== addr1_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch"); end
    if (data_o !== data1_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch"); end
    if (stb_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o should be 0"); end
    if (we_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o should be 0"); end

    req1 = 0; // Release request
    #(CLK_PERIOD);
  endtask

  // Task to check mux selects master 1 with strobe
  task mux_selects_master1_with_strobe();
    req1 = 1; // Request from master 1
    stb1_i = 1; // Strobe from master 1
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 1 not granted access"); end

    // Check outputs
    if (addr_o !== addr1_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch"); end
    if (data_o !== data1_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch"); end
    if (stb_o !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o should be 1"); end
    if (we_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o should be 0"); end

    req1 = 0; // Release request
    stb1_i = 0; // Release strobe
    #(CLK_PERIOD);
  endtask

  // Task to check mux selects master 1 with write enable
  task mux_selects_master1_write();
    req1 = 1; // Request from master 1
    we1_i = 1; // Write enable from master 1
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 1 not granted access"); end

    // Check outputs
    if (addr_o !== addr1_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch"); end
    if (data_o !== data1_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch"); end
    if (stb_o !== 0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o should be 0"); end
    if (we_o !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o should be 1"); end

    req1 = 0; // Release request
    we1_i = 0; // Release write enable
    #(CLK_PERIOD);
  endtask

  // Task to check distinct master data
  task distinct_master_data();
    req0 = 1; // Request from master 0
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt0) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 0 not granted access"); end

    // Check outputs
    if (addr_o !== addr0_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch for master 0"); end
    if (data_o !== data0_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch for master 0"); end

    req0 = 0; // Release request
    #(CLK_PERIOD);

    req1 = 1; // Request from master 1
    #(CLK_PERIOD); // Wait for one clock cycle
    if (!gnt1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Master 1 not granted access"); end

    // Check outputs
    if (addr_o !== addr1_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch for master 1"); end
    if (data_o !== data1_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch for master 1"); end

    req1 = 0; // Release request
    #(CLK_PERIOD);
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
    test_mux_selects_master2();
    test_mux_selects_master2_with_strobe();
    test_mux_selects_master2_write();
    test_distinct_master_data();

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

    // Wait for one clock cycle
    #(CLK_PERIOD);
    
    // Check outputs after another clock cycle to allow DUT processing
    #(CLK_PERIOD);
    
    if (gnt2 !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 should be asserted when req2 is high."); end
    
    if (addr_o !== addr2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr2_i when master 2 is granted."); end
    
    if (data_o !== data2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data2_i when master 2 is granted."); end
    
    // Deassert request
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

    // Wait for one clock cycle
    #(CLK_PERIOD);
    
    // Check outputs after another clock cycle to allow DUT processing
    #(CLK_PERIOD);
    
    if (gnt2 !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 should be asserted when req2 is high with strobe."); end
    
    if (addr_o !== addr2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr2_i when master 2 is granted with strobe."); end
    
    if (data_o !== data2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data2_i when master 2 is granted with strobe."); end
    
    if (stb_o !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o should be asserted when master 2 is granted with strobe."); end
    
    // Deassert request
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

    // Wait for one clock cycle
    #(CLK_PERIOD);
    
    // Check outputs after another clock cycle to allow DUT processing
    #(CLK_PERIOD);
    
    if (gnt2 !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 should be asserted when req2 is high with write enable."); end
    
    if (addr_o !== addr2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr2_i when master 2 is granted with write enable."); end
    
    if (data_o !== data2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data2_i when master 2 is granted with write enable."); end
    
    if (we_o !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o should be asserted when master 2 is granted with write enable."); end
    
    // Deassert request
    req2 = 0;
    #(CLK_PERIOD);
  endtask

  // Task to test distinct master data
  task test_distinct_master_data();
    // Setup requests from all masters
    addr0_i = 8'h01; data0_i = 8'h11; stb0_i = 1; we0_i = 0; req0 = 1;
    addr1_i = 8'h02; data1_i = 8'h22; stb1_i = 1; we1_i = 0; req1 = 1;
    addr2_i = 8'h03; data2_i = 8'h33; stb2_i = 1; we2_i = 0; req2 = 1;

    // Wait for one clock cycle
    #(CLK_PERIOD);
    
    // Check outputs for master 0
    #(CLK_PERIOD);
    if (gnt0 !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt0 should be asserted when req0 is high."); end
    
    if (addr_o !== addr0_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr0_i when master 0 is granted."); end
    
    if (data_o !== data0_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data0_i when master 0 is granted."); end
    
    // Deassert request for master 0
    req0 = 0;
    #(CLK_PERIOD);

    // Check outputs for master 1
    #(CLK_PERIOD);
    if (gnt1 !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt1 should be asserted when req1 is high."); end
    
    if (addr_o !== addr1_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr1_i when master 1 is granted."); end
    
    if (data_o !== data1_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data1_i when master 1 is granted."); end
    
    // Deassert request for master 1
    req1 = 0;
    #(CLK_PERIOD);

    // Check outputs for master 2
    #(CLK_PERIOD);
    if (gnt2 !== 1) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 should be asserted when req2 is high."); end
    
    if (addr_o !== addr2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o should match addr2_i when master 2 is granted."); end
    
    if (data_o !== data2_i) 
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o should match data2_i when master 2 is granted."); end
    
    // Deassert request for master 2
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
