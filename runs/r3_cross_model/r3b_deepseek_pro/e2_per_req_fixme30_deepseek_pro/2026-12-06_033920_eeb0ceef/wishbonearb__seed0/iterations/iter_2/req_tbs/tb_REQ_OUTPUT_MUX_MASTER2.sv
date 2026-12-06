module tb_REQ_OUTPUT_MUX_MASTER2;

  // DUT signals
  logic        clk;
  logic        rst;
  logic [7:0]  addr0_i;
  logic [7:0]  data0_i;
  logic        stb0_i;
  logic        we0_i;
  logic        req0;
  wire         gnt0;
  logic [7:0]  addr1_i;
  logic [7:0]  data1_i;
  logic        stb1_i;
  logic        we1_i;
  logic        req1;
  wire         gnt1;
  logic [7:0]  addr2_i;
  logic [7:0]  data2_i;
  logic        stb2_i;
  logic        we2_i;
  logic        req2;
  wire         gnt2;
  logic [7:0]  addr_o;
  logic [7:0]  data_o;
  logic        stb_o;
  logic        we_o;

  // DUT instantiation
  wishboneArb dut (
    .clk     (clk),
    .rst     (rst),
    .addr0_i (addr0_i),
    .data0_i (data0_i),
    .stb0_i  (stb0_i),
    .we0_i   (we0_i),
    .req0    (req0),
    .gnt0    (gnt0),
    .addr1_i (addr1_i),
    .data1_i (data1_i),
    .stb1_i  (stb1_i),
    .we1_i   (we1_i),
    .req1    (req1),
    .gnt1    (gnt1),
    .addr2_i (addr2_i),
    .data2_i (data2_i),
    .stb2_i  (stb2_i),
    .we2_i   (we2_i),
    .req2    (req2),
    .gnt2    (gnt2),
    .addr_o  (addr_o),
    .data_o  (data_o),
    .stb_o   (stb_o),
    .we_o    (we_o)
  );

  // Clock generation
  always #5 clk = ~clk;

  // Task to apply reset
  task automatic apply_reset();
    rst <= 1'b1;
    @(posedge clk);
    @(posedge clk);
    rst <= 1'b0;
    @(posedge clk);
    @(posedge clk);
  endtask

  // Task to initialize all master inputs to idle
  task automatic init_masters();
    addr0_i <= 8'h00;
    data0_i <= 8'h00;
    stb0_i  <= 1'b0;
    we0_i   <= 1'b0;
    req0    <= 1'b0;

    addr1_i <= 8'h00;
    data1_i <= 8'h00;
    stb1_i  <= 1'b0;
    we1_i   <= 1'b0;
    req1    <= 1'b0;

    addr2_i <= 8'h00;
    data2_i <= 8'h00;
    stb2_i  <= 1'b0;
    we2_i   <= 1'b0;
    req2    <= 1'b0;
  endtask

  // Task to drive master 2 signals and check outputs
  task automatic check_master2_outputs(
    input [7:0] exp_addr,
    input [7:0] exp_data,
    input       exp_stb,
    input       exp_we
  );
    // Sample outputs after posedge to allow propagation
    @(posedge clk);
    if (addr_o !== exp_addr) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o mismatch. Expected %h, got %h", exp_addr, addr_o);
    end
    if (data_o !== exp_data) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o mismatch. Expected %h, got %h", exp_data, data_o);
    end
    if (stb_o !== exp_stb) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o mismatch. Expected %b, got %b", exp_stb, stb_o);
    end
    if (we_o !== exp_we) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o mismatch. Expected %b, got %b", exp_we, we_o);
    end
  endtask

  // Task to wait for master 2 grant
  task automatic wait_for_gnt2();
    int timeout;
    timeout = 0;
    while (gnt2 !== 1'b1 && timeout < 50) begin
      @(posedge clk);
      timeout = timeout + 1;
    end
    if (gnt2 !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Timeout waiting for gnt2 assertion");
    end
  endtask

  // Task to release master 2 and wait for grant deassertion
  task automatic release_master2();
    req2 <= 1'b0;
    @(posedge clk);
    @(posedge clk);
    if (gnt2 !== 1'b0) begin
      @(posedge clk);
    end
  endtask

  // Task to wait for a specific grant signal (input only, no driving)
  task automatic wait_for_grant(input logic gnt_sig, input int master_id);
    int timeout;
    timeout = 0;
    while (gnt_sig !== 1'b1 && timeout < 50) begin
      @(posedge clk);
      timeout = timeout + 1;
    end
    if (gnt_sig !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Timeout waiting for gnt%d assertion", master_id);
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize
    clk = 1'b0;
    init_masters();
    apply_reset();

    // ------------------------------------------------------------
    // Scenario: mux_selects_master2
    // Description: When muxSel selects master 2 (value 2'b10), the arbiter
    // forwards master 2's address, data, strobe, and write-enable signals
    // to the bus outputs.
    // ------------------------------------------------------------
    $display("Running: mux_selects_master2");
    // Ensure no other master is requesting
    req0 <= 1'b0;
    req1 <= 1'b0;
    // Drive master 2 signals with non-blocking assignments after reset
    @(posedge clk);
    addr2_i <= 8'hA5;
    data2_i <= 8'h5A;
    stb2_i  <= 1'b1;
    we2_i   <= 1'b0;
    req2    <= 1'b1;

    wait_for_gnt2();
    check_master2_outputs(8'hA5, 8'h5A, 1'b1, 1'b0);
    release_master2();

    // ------------------------------------------------------------
    // Scenario: mux_selects_master2_with_strobe
    // Description: Verify that when master 2 is selected, the strobe
    // signal is correctly forwarded. Test with strobe high and low.
    // ------------------------------------------------------------
    $display("Running: mux_selects_master2_with_strobe");
    // Test with strobe low
    @(posedge clk);
    addr2_i <= 8'h3C;
    data2_i <= 8'hC3;
    stb2_i  <= 1'b0;
    we2_i   <= 1'b0;
    req2    <= 1'b1;

    wait_for_gnt2();
    check_master2_outputs(8'h3C, 8'hC3, 1'b0, 1'b0);
    release_master2();

    // Test with strobe high again
    @(posedge clk);
    addr2_i <= 8'hFF;
    data2_i <= 8'h00;
    stb2_i  <= 1'b1;
    we2_i   <= 1'b0;
    req2    <= 1'b1;

    wait_for_gnt2();
    check_master2_outputs(8'hFF, 8'h00, 1'b1, 1'b0);
    release_master2();

    // ------------------------------------------------------------
    // Scenario: mux_selects_master2_write
    // Description: Verify that when master 2 is selected and we2_i is
    // asserted, the write enable output is correctly forwarded.
    // ------------------------------------------------------------
    $display("Running: mux_selects_master2_write");
    // Write transaction
    @(posedge clk);
    addr2_i <= 8'hAB;
    data2_i <= 8'hCD;
    stb2_i  <= 1'b1;
    we2_i   <= 1'b1;
    req2    <= 1'b1;

    wait_for_gnt2();
    check_master2_outputs(8'hAB, 8'hCD, 1'b1, 1'b1);
    release_master2();

    // Read transaction (we low) to contrast
    @(posedge clk);
    addr2_i <= 8'h12;
    data2_i <= 8'h34;
    stb2_i  <= 1'b1;
    we2_i   <= 1'b0;
    req2    <= 1'b1;

    wait_for_gnt2();
    check_master2_outputs(8'h12, 8'h34, 1'b1, 1'b0);
    release_master2();

    // ------------------------------------------------------------
    // Scenario: distinct_master_data
    // Description: Verify that when master 2 is selected, the outputs
    // reflect master 2's signals and not those of other masters.
    // Drive all masters with distinct values and ensure only master 2
    // values appear on outputs when master 2 is granted.
    // ------------------------------------------------------------
    $display("Running: distinct_master_data");
    // Drive all masters with distinct values
    @(posedge clk);
    addr0_i <= 8'h00;
    data0_i <= 8'h11;
    stb0_i  <= 1'b1;
    we0_i   <= 1'b1;
    req0    <= 1'b1;  // Master 0 also requests (higher priority)

    addr1_i <= 8'h22;
    data1_i <= 8'h33;
    stb1_i  <= 1'b0;
    we1_i   <= 1'b0;
    req1    <= 1'b1;  // Master 1 also requests

    addr2_i <= 8'h44;
    data2_i <= 8'h55;
    stb2_i  <= 1'b1;
    we2_i   <= 1'b0;
    req2    <= 1'b1;  // Master 2 requests

    // Since master 0 has highest priority, it will be granted first.
    // Wait for gnt0, then release master 0
    wait_for_grant(gnt0, 0);
    @(posedge clk);
    req0 <= 1'b0;
    @(posedge clk);
    @(posedge clk);

    // Wait for gnt1, then release master 1
    wait_for_grant(gnt1, 1);
    @(posedge clk);
    req1 <= 1'b0;
    @(posedge clk);
    @(posedge clk);

    // Now master 2 should be granted
    wait_for_gnt2();
    // Check that outputs match master 2, not master 0 or master 1
    check_master2_outputs(8'h44, 8'h55, 1'b1, 1'b0);
    release_master2();

    // Clean up: release all masters
    @(posedge clk);
    req0 <= 1'b0;
    req1 <= 1'b0;
    req2 <= 1'b0;
    @(posedge clk);
    @(posedge clk);

    // ------------------------------------------------------------
    // All tests passed
    // ------------------------------------------------------------
    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    $finish;
  end

endmodule
