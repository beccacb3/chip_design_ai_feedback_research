module tb_REQ_RESET;

  // DUT signals
  logic        clk;
  logic        rst;
  logic [7:0]  addr0_i, addr1_i, addr2_i;
  logic [7:0]  data0_i, data1_i, data2_i;
  logic        stb0_i, stb1_i, stb2_i;
  logic        we0_i,  we1_i,  we2_i;
  logic        req0,   req1,   req2;
  logic        gnt0,   gnt1,   gnt2;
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

  // Clock generation: 10 time units period
  always #5 clk = ~clk;

  // Task to apply reset and check initial state
  task automatic check_reset_state();
    // After reset, all grants must be 0
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt0 not 0 after reset");
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt1 not 0 after reset");
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt2 not 0 after reset");

    // Outputs should reflect master 0 (muxSel = 0) when no grant is active
    // According to spec: muxSel selects master 0 after reset (REQ_0 state)
    // The combinational logic maps master 0 inputs to outputs when muxSel=0
    if (addr_o !== addr0_i) $fatal(1, "FAIL: [REQ_RESET] addr_o does not reflect master 0 after reset");
    if (data_o !== data0_i) $fatal(1, "FAIL: [REQ_RESET] data_o does not reflect master 0 after reset");
    if (stb_o  !== stb0_i)  $fatal(1, "FAIL: [REQ_RESET] stb_o does not reflect master 0 after reset");
    if (we_o   !== we0_i)   $fatal(1, "FAIL: [REQ_RESET] we_o does not reflect master 0 after reset");
  endtask

  // Task to initialize all master inputs to known values
  task automatic init_master_inputs();
    addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1'b1; we0_i = 1'b1; req0 = 1'b0;
    addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1'b0; we1_i = 1'b0; req1 = 1'b0;
    addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1'b0; we2_i = 1'b0; req2 = 1'b0;
  endtask

  // Task to apply a reset pulse
  task automatic apply_reset();
    rst = 1'b1;
    @(posedge clk);
    rst = 1'b0;
  endtask

  // ---------------------------------------------------------------------------
  // Test scenarios
  // ---------------------------------------------------------------------------
  initial begin
    // Initialize
    clk = 1'b0;
    rst = 1'b0;
    init_master_inputs();

    // Apply initial reset to bring DUT to known state
    apply_reset();
    @(negedge clk); // wait for state to settle

    // =========================================================================
    // Scenario: reset_active
    // Description: When rst is asserted, the arbiter must deassert all grant
    // signals, reset the mux selector to master 0, and enter the REQ_0 state.
    // =========================================================================
    $display("Running: reset_active");

    // First, get a grant to master 1 to ensure we are not in default state
    req1 = 1'b1;
    @(posedge clk);
    @(negedge clk); // wait for grant to be asserted
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] Precondition: gnt1 not asserted before reset test");
    // Now assert reset
    rst = 1'b1;
    @(posedge clk);
    @(negedge clk); // sample after reset is active
    check_reset_state();
    // Deassert reset
    rst = 1'b0;
    req1 = 1'b0;
    @(posedge clk);
    @(negedge clk);

    // =========================================================================
    // Scenario: reset_active_with_master0_request
    // Description: Assert reset while master 0 is requesting. After reset,
    // grants must be 0 and outputs reflect master 0 (muxSel=0).
    // =========================================================================
    $display("Running: reset_active_with_master0_request");

    init_master_inputs();
    apply_reset();
    @(negedge clk);

    // Set master 0 request active
    req0 = 1'b1;
    @(posedge clk);
    @(negedge clk);
    // Assert reset while request is active
    rst = 1'b1;
    @(posedge clk);
    @(negedge clk);
    check_reset_state();
    // Deassert reset
    rst = 1'b0;
    req0 = 1'b0;
    @(posedge clk);
    @(negedge clk);

    // =========================================================================
    // Scenario: reset_active_with_master1_request
    // Description: Assert reset while master 1 is requesting. After reset,
    // grants must be 0 and outputs reflect master 0 (muxSel=0).
    // =========================================================================
    $display("Running: reset_active_with_master1_request");

    init_master_inputs();
    apply_reset();
    @(negedge clk);

    // Set master 1 request active
    req1 = 1'b1;
    @(posedge clk);
    @(negedge clk);
    // Assert reset while request is active
    rst = 1'b1;
    @(posedge clk);
    @(negedge clk);
    check_reset_state();
    // Deassert reset
    rst = 1'b0;
    req1 = 1'b0;
    @(posedge clk);
    @(negedge clk);

    // =========================================================================
    // Scenario: reset_active_with_master2_request
    // Description: Assert reset while master 2 is requesting. After reset,
    // grants must be 0 and outputs reflect master 0 (muxSel=0).
    // =========================================================================
    $display("Running: reset_active_with_master2_request");

    init_master_inputs();
    apply_reset();
    @(negedge clk);

    // Set master 2 request active
    req2 = 1'b1;
    @(posedge clk);
    @(negedge clk);
    // Assert reset while request is active
    rst = 1'b1;
    @(posedge clk);
    @(negedge clk);
    check_reset_state();
    // Deassert reset
    rst = 1'b0;
    req2 = 1'b0;
    @(posedge clk);
    @(negedge clk);

    // All tests passed
    $display("PASS: [REQ_RESET]");
    $finish;
  end

endmodule
