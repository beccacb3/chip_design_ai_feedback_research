module tb_REQ_RESET;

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
      $fatal(1, "FAIL: [REQ_RESET] Grant signals mismatch: gnt0=%b, gnt1=%b, gnt2=%b", gnt0, gnt1, gnt2);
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
    @(posedge clk); // Wait for one more clock cycle for DUT to stabilize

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
    @(posedge clk); // Wait for one more clock cycle for DUT to stabilize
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
    @(posedge clk); // Wait for one more clock cycle for DUT to stabilize
    check_grants(0, 0, 0); // Check grants after reset

    // Reset with master 2 requesting
    req2 = 1; // Request from master 2
    rst = 1; // Assert reset
    @(posedge clk);
    rst = 0; // Deassert reset
    @(posedge clk); // Wait for one more clock cycle for DUT to stabilize
    check_grants(0, 0, 0); // Check grants after reset

    // If all checks pass
    $display("PASS: [REQ_RESET]");
    $finish;
  end

endmodule
