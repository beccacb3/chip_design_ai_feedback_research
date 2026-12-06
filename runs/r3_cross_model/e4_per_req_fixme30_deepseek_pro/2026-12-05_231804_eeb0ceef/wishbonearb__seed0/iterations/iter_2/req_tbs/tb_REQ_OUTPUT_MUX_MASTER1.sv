module tb_REQ_OUTPUT_MUX_MASTER1;

  // DUT signals
  logic        clk;
  logic        rst;
  logic [7:0]  addr0_i;
  logic [7:0]  data0_i;
  logic        stb0_i;
  logic        we0_i;
  logic        req0;
  logic        gnt0;
  logic [7:0]  addr1_i;
  logic [7:0]  data1_i;
  logic        stb1_i;
  logic        we1_i;
  logic        req1;
  logic        gnt1;
  logic [7:0]  addr2_i;
  logic [7:0]  data2_i;
  logic        stb2_i;
  logic        we2_i;
  logic        req2;
  logic        gnt2;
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
    rst <= 1'b0;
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

  // Task to drive master 1 signals and check outputs
  task automatic check_master1_outputs(
    input [7:0] exp_addr,
    input [7:0] exp_data,
    input       exp_stb,
    input       exp_we
  );
    @(negedge clk); // sample after DUT updates
    if (addr_o !== exp_addr) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch. Expected %h, got %h", exp_addr, addr_o);
    end
    if (data_o !== exp_data) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch. Expected %h, got %h", exp_data, data_o);
    end
    if (stb_o !== exp_stb) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch. Expected %b, got %b", exp_stb, stb_o);
    end
    if (we_o !== exp_we) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch. Expected %b, got %b", exp_we, we_o);
    end
    // Also verify gnt1 is asserted
    if (gnt1 !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt1 not asserted when master1 selected");
    end
    // Verify other grants are deasserted
    if (gnt0 !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt0 asserted when master1 selected");
    end
    if (gnt2 !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt2 asserted when master1 selected");
    end
  endtask

  // Task to wait for master 1 grant
  task automatic wait_for_gnt1();
    int timeout;
    timeout = 0;
    while (gnt1 !== 1'b1 && timeout < 20) begin
      @(posedge clk);
      timeout++;
    end
    if (gnt1 !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Timeout waiting for gnt1 assertion");
    end
  endtask

  // Main test sequence
  initial begin
    clk = 1'b0;
    init_masters();
    apply_reset();

    // ------------------------------------------------------------
    // Scenario: mux_selects_master1
    // Description: When muxSel selects master 1 (value 2'b01), the arbiter
    // forwards master 1's address, data, strobe, and write-enable signals
    // to the bus outputs.
    // ------------------------------------------------------------
    $display("Running: mux_selects_master1");
    // Drive master 1 with known values, no other requests
    addr1_i <= 8'hA5;
    data1_i <= 8'h5A;
    stb1_i  <= 1'b1;
    we1_i   <= 1'b0;
    req1    <= 1'b1;
    @(posedge clk);
    wait_for_gnt1();
    check_master1_outputs(8'hA5, 8'h5A, 1'b1, 1'b0);
    // Release request
    req1 <= 1'b0;
    @(posedge clk);

    // ------------------------------------------------------------
    // Scenario: mux_selects_master1_with_strobe
    // Description: Verify that stb_o follows stb1_i when master 1 is selected.
    // ------------------------------------------------------------
    $display("Running: mux_selects_master1_with_strobe");
    // Drive master 1 with strobe low
    addr1_i <= 8'h3C;
    data1_i <= 8'hC3;
    stb1_i  <= 1'b0;
    we1_i   <= 1'b0;
    req1    <= 1'b1;
    @(posedge clk);
    wait_for_gnt1();
    check_master1_outputs(8'h3C, 8'hC3, 1'b0, 1'b0);
    // Toggle strobe high while request is held
    stb1_i <= 1'b1;
    @(posedge clk);
    check_master1_outputs(8'h3C, 8'hC3, 1'b1, 1'b0);
    // Toggle strobe low again
    stb1_i <= 1'b0;
    @(posedge clk);
    check_master1_outputs(8'h3C, 8'hC3, 1'b0, 1'b0);
    // Release request
    req1 <= 1'b0;
    @(posedge clk);

    // ------------------------------------------------------------
    // Scenario: mux_selects_master1_write
    // Description: Verify that we_o follows we1_i when master 1 is selected
    // and performing a write transaction.
    // ------------------------------------------------------------
    $display("Running: mux_selects_master1_write");
    addr1_i <= 8'hFF;
    data1_i <= 8'hAA;
    stb1_i  <= 1'b1;
    we1_i   <= 1'b1;
    req1    <= 1'b1;
    @(posedge clk);
    wait_for_gnt1();
    check_master1_outputs(8'hFF, 8'hAA, 1'b1, 1'b1);
    // Toggle we low while request held
    we1_i <= 1'b0;
    @(posedge clk);
    check_master1_outputs(8'hFF, 8'hAA, 1'b1, 1'b0);
    // Release request
    req1 <= 1'b0;
    @(posedge clk);

    // ------------------------------------------------------------
    // Scenario: distinct_master_data
    // Description: Verify that when master 1 is selected, the outputs
    // reflect master 1's signals and not those of other masters, even
    // when other masters are driving different values.
    // ------------------------------------------------------------
    $display("Running: distinct_master_data");
    // Drive all masters with distinct values
    addr0_i <= 8'h11;
    data0_i <= 8'h22;
    stb0_i  <= 1'b1;
    we0_i   <= 1'b1;
    req0    <= 1'b0; // master 0 not requesting

    addr1_i <= 8'h33;
    data1_i <= 8'h44;
    stb1_i  <= 1'b1;
    we1_i   <= 1'b0;
    req1    <= 1'b1; // master 1 requesting

    addr2_i <= 8'h55;
    data2_i <= 8'h66;
    stb2_i  <= 1'b1;
    we2_i   <= 1'b1;
    req2    <= 1'b0; // master 2 not requesting

    @(posedge clk);
    wait_for_gnt1();
    // Check that outputs match master 1, not master 0 or 2
    check_master1_outputs(8'h33, 8'h44, 1'b1, 1'b0);

    // Now assert req0 and req2 while master 1 still holds request
    // Master 1 should retain grant due to fixed priority and request held
    req0 <= 1'b1;
    req2 <= 1'b1;
    @(posedge clk);
    check_master1_outputs(8'h33, 8'h44, 1'b1, 1'b0);

    // Change master 1 data while other requests are active
    addr1_i <= 8'h77;
    data1_i <= 8'h88;
    stb1_i  <= 1'b0;
    we1_i   <= 1'b1;
    @(posedge clk);
    check_master1_outputs(8'h77, 8'h88, 1'b0, 1'b1);

    // Release master 1 request
    req1 <= 1'b0;
    @(posedge clk);
    // Now master 0 should get grant (higher priority)
    // Not checking master 0 here as this test focuses on master 1

    // Release all requests
    req0 <= 1'b0;
    req2 <= 1'b0;
    @(posedge clk);

    // ------------------------------------------------------------
    // Additional check: master 1 re-acquisition after release
    // ------------------------------------------------------------
    $display("Running: master1_reacquire");
    addr1_i <= 8'h99;
    data1_i <= 8'hEE;
    stb1_i  <= 1'b1;
    we1_i   <= 1'b0;
    req1    <= 1'b1;
    @(posedge clk);
    wait_for_gnt1();
    check_master1_outputs(8'h99, 8'hEE, 1'b1, 1'b0);
    req1 <= 1'b0;
    @(posedge clk);

    // All checks passed
    $display("PASS: [REQ_OUTPUT_MUX_MASTER1]");
    $finish;
  end

endmodule
