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

  // Task to initialize all master inputs to known values
  task automatic init_master_inputs();
    addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1'b1; we0_i = 1'b1; req0 = 1'b0;
    addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1'b0; we1_i = 1'b0; req1 = 1'b0;
    addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1'b0; we2_i = 1'b0; req2 = 1'b0;
  endtask

  // Task to apply a reset pulse and wait for state to settle
  task automatic apply_reset();
    rst = 1'b1;
    @(posedge clk);
    rst = 1'b0;
    @(posedge clk);
  endtask

  // Task to wait a specified number of posedge clock cycles
  task automatic wait_cycles(input int n);
    for (int i = 0; i < n; i++) begin
      @(posedge clk);
    end
  endtask

  // Task to check reset state: all grants deasserted, outputs reflect master 0
  task automatic check_reset_state();
    // After reset, all grants must be 0
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt0 not 0 after reset");
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt1 not 0 after reset");
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt2 not 0 after reset");

    // Outputs should reflect master 0 (muxSel = 0) when no grant is active
    // According to spec: muxSel selects master 0 after reset (REQ_0 state)
    if (addr_o !== addr0_i) $fatal(1, "FAIL: [REQ_RESET] addr_o does not reflect master 0 after reset");
    if (data_o !== data0_i) $fatal(1, "FAIL: [REQ_RESET] data_o does not reflect master 0 after reset");
    if (stb_o  !== stb0_i)  $fatal(1, "FAIL: [REQ_RESET] stb_o does not reflect master 0 after reset");
    if (we_o   !== we0_i)   $fatal(1, "FAIL: [REQ_RESET] we_o does not reflect master 0 after reset");
  endtask

  // Task to obtain a grant for a specific master by driving its request
  // and waiting for the state machine to reach the grant state.
  // The state machine cycles: REQ_0 -> REQ_1 -> REQ_2 -> REQ_0 -> ...
  // A grant is issued when the state machine is in REQ_X and reqX is active.
  task automatic obtain_grant(input int master);
    // Release all requests first to start from a clean state
    release_all_requests();
    wait_cycles(1);

    case (master)
      0: begin
        // Assert req0 and wait for state machine to reach REQ_0
        req0 = 1'b1;
        // State machine may be anywhere; wait up to 3 cycles to reach REQ_0
        // and then 1 more cycle to transition to GNT_0
        for (int i = 0; i < 10; i++) begin
          @(posedge clk);
          if (gnt0 === 1'b1) break;
        end
        if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] Precondition: gnt0 not asserted");
      end
      1: begin
        // Assert req1 and wait for state machine to reach REQ_1
        req1 = 1'b1;
        for (int i = 0; i < 10; i++) begin
          @(posedge clk);
          if (gnt1 === 1'b1) break;
        end
        if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] Precondition: gnt1 not asserted");
      end
      2: begin
        // Assert req2 and wait for state machine to reach REQ_2
        req2 = 1'b1;
        for (int i = 0; i < 10; i++) begin
          @(posedge clk);
          if (gnt2 === 1'b1) break;
        end
        if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] Precondition: gnt2 not asserted");
      end
    endcase
  endtask

  // Task to release all requests
  task automatic release_all_requests();
    req0 = 1'b0;
    req1 = 1'b0;
    req2 = 1'b0;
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
    wait_cycles(2);

    // =========================================================================
    // Scenario: reset_active
    // Description: When rst is asserted, the arbiter must deassert all grant
    // signals, reset the mux selector to master 0, and enter the REQ_0 state.
    // =========================================================================
    $display("Running: reset_active");

    // First, get a grant to master 1 to ensure we are not in default state
    obtain_grant(1);
    // Now assert reset while grant is active
    rst = 1'b1;
    @(posedge clk);
    check_reset_state();
    // Deassert reset
    rst = 1'b0;
    release_all_requests();
    wait_cycles(2);

    // =========================================================================
    // Scenario: reset_active_with_master0_request
    // Description: Assert reset while master 0 is requesting. After reset,
    // grants must be 0 and outputs reflect master 0 (muxSel=0).
    // =========================================================================
    $display("Running: reset_active_with_master0_request");

    init_master_inputs();
    apply_reset();
    wait_cycles(2);

    // Set master 0 request active
    req0 = 1'b1;
    wait_cycles(2);
    // Assert reset while request is active
    rst = 1'b1;
    @(posedge clk);
    check_reset_state();
    // Deassert reset
    rst = 1'b0;
    release_all_requests();
    wait_cycles(2);

    // =========================================================================
    // Scenario: reset_active_with_master1_request
    // Description: Assert reset while master 1 is requesting. After reset,
    // grants must be 0 and outputs reflect master 0 (muxSel=0).
    // =========================================================================
    $display("Running: reset_active_with_master1_request");

    init_master_inputs();
    apply_reset();
    wait_cycles(2);

    // Set master 1 request active
    req1 = 1'b1;
    wait_cycles(2);
    // Assert reset while request is active
    rst = 1'b1;
    @(posedge clk);
    check_reset_state();
    // Deassert reset
    rst = 1'b0;
    release_all_requests();
    wait_cycles(2);

    // =========================================================================
    // Scenario: reset_active_with_master2_request
    // Description: Assert reset while master 2 is requesting. After reset,
    // grants must be 0 and outputs reflect master 0 (muxSel=0).
    // =========================================================================
    $display("Running: reset_active_with_master2_request");

    init_master_inputs();
    apply_reset();
    wait_cycles(2);

    // Set master 2 request active
    req2 = 1'b1;
    wait_cycles(2);
    // Assert reset while request is active
    rst = 1'b1;
    @(posedge clk);
    check_reset_state();
    // Deassert reset
    rst = 1'b0;
    release_all_requests();
    wait_cycles(2);

    // All tests passed
    $display("PASS: [REQ_RESET]");
    $finish;
  end

endmodule
