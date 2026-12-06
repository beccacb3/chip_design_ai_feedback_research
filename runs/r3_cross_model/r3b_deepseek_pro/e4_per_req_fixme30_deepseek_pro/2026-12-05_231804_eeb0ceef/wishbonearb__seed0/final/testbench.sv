`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

  // ============================================================
  // DUT interface signals
  // ============================================================
  reg         clk;
  reg         rst;
  reg  [7:0]  addr0_i, addr1_i, addr2_i;
  reg  [7:0]  data0_i, data1_i, data2_i;
  reg         stb0_i, stb1_i, stb2_i;
  reg         we0_i,  we1_i,  we2_i;
  reg         req0,   req1,   req2;
  wire        gnt0,   gnt1,   gnt2;
  wire [7:0]  addr_o;
  wire [7:0]  data_o;
  wire        stb_o;
  wire        we_o;

  // ============================================================
  // DUT instantiation
  // ============================================================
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

  // ============================================================
  // Clock generation
  // ============================================================
  localparam CLK_PERIOD = 10;
  initial clk = 1'b0;
  always #(CLK_PERIOD/2) clk = ~clk;

  // ============================================================
  // Test control
  // ============================================================
  integer test_phase;
  reg     test_done;

  initial begin
    test_done = 1'b0;
    test_phase = 0;

    // ----------------------------------------------------------
    // Initialize all inputs to inactive / known values
    // ----------------------------------------------------------
    rst     = 1'b0;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 1'b0; we0_i = 1'b0; req0 = 1'b0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 1'b0; we1_i = 1'b0; req1 = 1'b0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 1'b0; we2_i = 1'b0; req2 = 1'b0;

    // Wait a few cycles to ensure DUT is out of any unknown state
    repeat(5) @(posedge clk);

    // ----------------------------------------------------------
    // Scenario 1: reset_active
    // ----------------------------------------------------------
    test_phase = 1;
    $display("--- [REQ_RESET] Scenario: reset_active ---");
    apply_reset();
    check_reset_state("reset_active");

    // ----------------------------------------------------------
    // Scenario 2: reset_active_with_master0_request
    // ----------------------------------------------------------
    test_phase = 2;
    $display("--- [REQ_RESET] Scenario: reset_active_with_master0_request ---");
    // Drive master0 request before reset
    drive_master0(8'hAA, 8'h55, 1'b1, 1'b1, 1'b1);
    @(posedge clk);
    apply_reset();
    check_reset_state("reset_active_with_master0_request");

    // ----------------------------------------------------------
    // Scenario 3: reset_active_with_master1_request
    // ----------------------------------------------------------
    test_phase = 3;
    $display("--- [REQ_RESET] Scenario: reset_active_with_master1_request ---");
    // Drive master1 request before reset
    drive_master1(8'hBB, 8'h66, 1'b1, 1'b0, 1'b1);
    @(posedge clk);
    apply_reset();
    check_reset_state("reset_active_with_master1_request");

    // ----------------------------------------------------------
    // Scenario 4: reset_active_with_master2_request
    // ----------------------------------------------------------
    test_phase = 4;
    $display("--- [REQ_RESET] Scenario: reset_active_with_master2_request ---");
    // Drive master2 request before reset
    drive_master2(8'hCC, 8'h77, 1'b0, 1'b1, 1'b1);
    @(posedge clk);
    apply_reset();
    check_reset_state("reset_active_with_master2_request");

    // ----------------------------------------------------------
    // All scenarios passed
    // ----------------------------------------------------------
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  // ============================================================
  // Tasks
  // ============================================================

  // Apply reset: assert rst for 2 cycles, then deassert
  task apply_reset();
    begin
      rst = 1'b1;
      repeat(2) @(posedge clk);
      rst = 1'b0;
      @(posedge clk); // let DUT settle after reset deassertion
    end
  endtask

  // Check that after reset the arbiter is in the correct state:
  // - all grant signals deasserted
  // - mux selector points to master 0 (addr_o, data_o, stb_o, we_o reflect master0 inputs)
  // - state machine is in REQ_0 (implied by muxSel == 0)
  task check_reset_state(input string scenario);
    begin
      // 1. All grant signals must be 0
      if (gnt0 !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: gnt0 is %b, expected 0", scenario, gnt0); end
      end
      if (gnt1 !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: gnt1 is %b, expected 0", scenario, gnt1); end
      end
      if (gnt2 !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: gnt2 is %b, expected 0", scenario, gnt2); end
      end

      // 2. Mux selector should be 0 (master 0 selected by default)
      //    This means addr_o, data_o, stb_o, we_o should equal master0 inputs.
      if (addr_o !== addr0_i) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: addr_o is %h, expected %h (master0)", scenario, addr_o, addr0_i); end
      end
      if (data_o !== data0_i) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: data_o is %h, expected %h (master0)", scenario, data_o, data0_i); end
      end
      if (stb_o !== stb0_i) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: stb_o is %b, expected %b (master0)", scenario, stb_o, stb0_i); end
      end
      if (we_o !== we0_i) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: we_o is %b, expected %b (master0)", scenario, we_o, we0_i); end
      end
    end
  endtask

  // Drive master0 inputs
  task drive_master0(
    input [7:0] addr,
    input [7:0] data,
    input       stb,
    input       we,
    input       req
  );
    begin
      addr0_i = addr;
      data0_i = data;
      stb0_i  = stb;
      we0_i   = we;
      req0    = req;
    end
  endtask

  // Drive master1 inputs
  task drive_master1(
    input [7:0] addr,
    input [7:0] data,
    input       stb,
    input       we,
    input       req
  );
    begin
      addr1_i = addr;
      data1_i = data;
      stb1_i  = stb;
      we1_i   = we;
      req1    = req;
    end
  endtask

  // Drive master2 inputs
  task drive_master2(
    input [7:0] addr,
    input [7:0] data,
    input       stb,
    input       we,
    input       req
  );
    begin
      addr2_i = addr;
      data2_i = data;
      stb2_i  = stb;
      we2_i   = we;
      req2    = req;
    end
  endtask

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER1 =====
module tb_REQ_OUTPUT_MUX_MASTER1;
    reg __req_done = 1'b0;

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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch. Expected %h, got %h", exp_addr, addr_o); end
    end
    if (data_o !== exp_data) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch. Expected %h, got %h", exp_data, data_o); end
    end
    if (stb_o !== exp_stb) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch. Expected %b, got %b", exp_stb, stb_o); end
    end
    if (we_o !== exp_we) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch. Expected %b, got %b", exp_we, we_o); end
    end
    // Also verify gnt1 is asserted
    if (gnt1 !== 1'b1) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt1 not asserted when master1 selected"); end
    end
    // Verify other grants are deasserted
    if (gnt0 !== 1'b0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt0 asserted when master1 selected"); end
    end
    if (gnt2 !== 1'b0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt2 asserted when master1 selected"); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Timeout waiting for gnt1 assertion"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER2 =====
module tb_REQ_OUTPUT_MUX_MASTER2;
    reg __req_done = 1'b0;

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
        addr0_i <= 8'h00; data0_i <= 8'h00; stb0_i <= 1'b0; we0_i <= 1'b0; req0 <= 1'b0;
        addr1_i <= 8'h00; data1_i <= 8'h00; stb1_i <= 1'b0; we1_i <= 1'b0; req1 <= 1'b0;
        addr2_i <= 8'h00; data2_i <= 8'h00; stb2_i <= 1'b0; we2_i <= 1'b0; req2 <= 1'b0;
    endtask

    // Task to cycle the arbiter through higher-priority states until it
    // reaches REQ_2, so that master 2 can be granted immediately.
    task automatic advance_to_req2();
        integer cycle_count;
        // The arbiter starts in REQ_0 after reset.  We must let it see
        // req0=0, then req1=0 before it reaches REQ_2.  Each state
        // transition takes one clock cycle.
        // Cycle 1: REQ_0 -> REQ_1 (req0 is already 0)
        @(posedge clk);
        // Cycle 2: REQ_1 -> REQ_2 (req1 is already 0)
        @(posedge clk);
        // Now the arbiter should be in REQ_2
    endtask

    // Task to wait until master 2 is granted (with timeout)
    task automatic wait_for_gnt2();
        integer timeout;
        timeout = 0;
        while (gnt2 !== 1'b1 && timeout < 20) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (gnt2 !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Timeout waiting for gnt2 assertion"); end
        end
    endtask

    // Task to release master 2 request and wait for gnt2 deassertion
    task automatic release_master2();
        req2 <= 1'b0;
        // Wait for DUT to deassert grant.  The arbiter deasserts gnt2
        // in the cycle after req2 goes low, then transitions to REQ_0.
        @(posedge clk);
        if (gnt2 !== 1'b0) begin
            @(posedge clk);
            if (gnt2 !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 did not deassert after req2 deassertion"); end
            end
        end
    endtask

    // Task to drive master 2 signals, wait for grant, and check outputs
    task automatic drive_master2_and_check(
        input [7:0] addr_val,
        input [7:0] data_val,
        input       stb_val,
        input       we_val
    );
        // Drive master 2 inputs
        addr2_i <= addr_val;
        data2_i <= data_val;
        stb2_i  <= stb_val;
        we2_i   <= we_val;
        req2    <= 1'b1;

        // Wait for the arbiter to grant master 2
        wait_for_gnt2();

        // Now check that master 2's signals are forwarded to the bus outputs
        if (addr_o !== addr_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o expected 0x%h, got 0x%h", addr_val, addr_o); end
        end
        if (data_o !== data_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o expected 0x%h, got 0x%h", data_val, data_o); end
        end
        if (stb_o !== stb_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o expected %b, got %b", stb_val, stb_o); end
        end
        if (we_o !== we_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o expected %b, got %b", we_val, we_o); end
        end
    endtask

    // ============================================================
    // Test scenarios
    // ============================================================
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        init_masters();

        // Apply reset
        apply_reset();

        // Advance the arbiter to REQ_2 so that master 2 can be granted
        // without waiting for higher-priority masters to be skipped.
        advance_to_req2();

        // --------------------------------------------------------
        // Scenario: mux_selects_master2
        // Description: When muxSel selects master 2 (value 2'b10), the arbiter
        // forwards master 2's address, data, strobe, and write-enable signals
        // to the bus outputs.
        // --------------------------------------------------------
        $display("Running: mux_selects_master2");
        drive_master2_and_check(8'hA5, 8'h5A, 1'b1, 1'b0);
        release_master2();

        // --------------------------------------------------------
        // Scenario: mux_selects_master2_with_strobe
        // Description: Verify that strobe signal from master 2 is correctly
        // forwarded when master 2 is selected.
        // --------------------------------------------------------
        $display("Running: mux_selects_master2_with_strobe");
        // Test with strobe high
        drive_master2_and_check(8'h3C, 8'hC3, 1'b1, 1'b0);
        release_master2();
        // Test with strobe low
        drive_master2_and_check(8'h3C, 8'hC3, 1'b0, 1'b0);
        release_master2();

        // --------------------------------------------------------
        // Scenario: mux_selects_master2_write
        // Description: Verify that write-enable signal from master 2 is
        // correctly forwarded when master 2 is selected.
        // --------------------------------------------------------
        $display("Running: mux_selects_master2_write");
        // Test with write enable high
        drive_master2_and_check(8'hFF, 8'hAA, 1'b1, 1'b1);
        release_master2();
        // Test with write enable low
        drive_master2_and_check(8'hFF, 8'hAA, 1'b1, 1'b0);
        release_master2();

        // --------------------------------------------------------
        // Scenario: distinct_master_data
        // Description: Verify that when master 2 is selected, the outputs
        // reflect master 2's data and not data from other masters.
        // --------------------------------------------------------
        $display("Running: distinct_master_data");
        // Drive all masters with distinct values, but only master 2 requests
        addr0_i <= 8'h11; data0_i <= 8'h22; stb0_i <= 1'b1; we0_i <= 1'b1; req0 <= 1'b0;
        addr1_i <= 8'h33; data1_i <= 8'h44; stb1_i <= 1'b1; we1_i <= 1'b1; req1 <= 1'b0;
        addr2_i <= 8'h55; data2_i <= 8'h66; stb2_i <= 1'b1; we2_i <= 1'b1; req2 <= 1'b1;

        // Wait for master 2 grant
        wait_for_gnt2();

        // Check that outputs match master 2, not master 0 or 1
        if (addr_o !== 8'h55) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] distinct_master_data: addr_o expected 0x55, got 0x%h", addr_o); end
        end
        if (data_o !== 8'h66) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] distinct_master_data: data_o expected 0x66, got 0x%h", data_o); end
        end
        if (stb_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] distinct_master_data: stb_o expected 1, got %b", stb_o); end
        end
        if (we_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] distinct_master_data: we_o expected 1, got %b", we_o); end
        end

        // Release master 2
        release_master2();

        // All tests passed
        $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module wishbonearb_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OUTPUT_MUX_MASTER1 u_REQ_OUTPUT_MUX_MASTER1();
    tb_REQ_OUTPUT_MUX_MASTER2 u_REQ_OUTPUT_MUX_MASTER2();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OUTPUT_MUX_MASTER1.__req_done && u_REQ_OUTPUT_MUX_MASTER2.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
