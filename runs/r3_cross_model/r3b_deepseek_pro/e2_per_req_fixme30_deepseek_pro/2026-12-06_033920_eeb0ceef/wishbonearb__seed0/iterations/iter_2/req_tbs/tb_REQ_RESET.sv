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

  // Clock generation
  always #5 clk = ~clk;

  // Task to apply reset: assert reset, hold for one full cycle, then deassert
  task apply_reset();
    rst <= 1'b1;
    @(posedge clk);
    @(negedge clk);
  endtask

  // Task to release reset and wait for it to take effect
  task release_reset();
    rst <= 1'b0;
    @(posedge clk);  // Wait for posedge where rst is sampled low
    @(negedge clk);  // Align to negedge for safe stimulus driving
  endtask

  // Task to initialize all master inputs to idle
  task init_masters();
    addr0_i <= 8'h00; data0_i <= 8'h00; stb0_i <= 1'b0; we0_i <= 1'b0; req0 <= 1'b0;
    addr1_i <= 8'h00; data1_i <= 8'h00; stb1_i <= 1'b0; we1_i <= 1'b0; req1 <= 1'b0;
    addr2_i <= 8'h00; data2_i <= 8'h00; stb2_i <= 1'b0; we2_i <= 1'b0; req2 <= 1'b0;
  endtask

  // Task to check that all grants are deasserted and outputs are zero/idle
  task check_all_grants_deasserted();
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt0 expected 0, got %b", gnt0);
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt1 expected 0, got %b", gnt1);
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] gnt2 expected 0, got %b", gnt2);
    // According to spec, muxSel resets to master 0, so outputs should reflect master 0 inputs (which are idle)
    if (addr_o !== 8'h00) $fatal(1, "FAIL: [REQ_RESET] addr_o expected 0, got %h", addr_o);
    if (data_o !== 8'h00) $fatal(1, "FAIL: [REQ_RESET] data_o expected 0, got %h", data_o);
    if (stb_o  !== 1'b0)  $fatal(1, "FAIL: [REQ_RESET] stb_o expected 0, got %b", stb_o);
    if (we_o   !== 1'b0)  $fatal(1, "FAIL: [REQ_RESET] we_o expected 0, got %b", we_o);
  endtask

  // Task to check that muxSel is master 0 (outputs reflect master 0 inputs)
  task check_muxsel_master0();
    if (addr_o !== addr0_i) $fatal(1, "FAIL: [REQ_RESET] addr_o expected %h (master0), got %h", addr0_i, addr_o);
    if (data_o !== data0_i) $fatal(1, "FAIL: [REQ_RESET] data_o expected %h (master0), got %h", data0_i, data_o);
    if (stb_o  !== stb0_i)  $fatal(1, "FAIL: [REQ_RESET] stb_o expected %b (master0), got %b", stb0_i, stb_o);
    if (we_o   !== we0_i)   $fatal(1, "FAIL: [REQ_RESET] we_o expected %b (master0), got %b", we0_i, we_o);
  endtask

  // Task to drive a master's inputs
  task drive_master(int m, logic [7:0] addr, logic [7:0] data, logic stb, logic we, logic req);
    case (m)
      0: begin addr0_i <= addr; data0_i <= data; stb0_i <= stb; we0_i <= we; req0 <= req; end
      1: begin addr1_i <= addr; data1_i <= data; stb1_i <= stb; we1_i <= we; req1 <= req; end
      2: begin addr2_i <= addr; data2_i <= data; stb2_i <= stb; we2_i <= we; req2 <= req; end
      default: $fatal(1, "FAIL: [REQ_RESET] Invalid master index");
    endcase
  endtask

  // Task to wait for a specified number of full clock cycles (posedge to posedge)
  task wait_cycles(int n);
    for (int i = 0; i < n; i++) begin
      @(posedge clk);
      @(negedge clk);
    end
  endtask

  // ---------------------------------------------------------------------------
  // Test scenarios
  // ---------------------------------------------------------------------------
  initial begin
    clk = 1'b0;
    rst = 1'b0;
    init_masters();

    // Apply initial reset to start from known state
    apply_reset();
    release_reset();
    // After release_reset, we are at negedge. Arbiter is in REQ_0, muxSel=0, all grants deasserted.

    // ------------------------------------------------------------
    // Scenario: reset_active
    // Description: When rst is asserted, all grants deassert, muxSel resets to master 0, state REQ_0
    // ------------------------------------------------------------
    $display("Running: reset_active");
    // First, get into a non-idle state: grant master 1
    // Master 0 is idle, so arbiter will move from REQ_0 to REQ_1 in one cycle,
    // then to GNT_1 in the next cycle. Drive master 1 request, wait 2 cycles for grant to assert.
    drive_master(1, 8'hAA, 8'hBB, 1'b1, 1'b1, 1'b1);
    wait_cycles(2);
    // Check that master 1 is granted
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] reset_active: gnt1 expected 1 before reset");
    // Now assert reset
    apply_reset();
    // Check all grants deasserted and outputs reflect master 0 (idle)
    check_all_grants_deasserted();
    // Release reset and verify state is REQ_0 (muxSel master 0)
    release_reset();
    // After release_reset, arbiter is in REQ_0, muxSel=0
    // Master 0 should be selected (outputs reflect master 0 inputs, which are idle)
    check_muxsel_master0();
    // Clean up: deassert all requests
    init_masters();
    wait_cycles(1);

    // ------------------------------------------------------------
    // Scenario: reset_active_with_master0_request
    // Description: Reset asserted while master 0 is requesting. After reset, master 0 request still present.
    //              Arbiter should be in REQ_0, grants deasserted during reset, then after reset, master 0 should be granted.
    // ------------------------------------------------------------
    $display("Running: reset_active_with_master0_request");
    // Set master 0 requesting
    drive_master(0, 8'h11, 8'h22, 1'b1, 1'b0, 1'b1);
    wait_cycles(1);
    // Master 0 should be granted before reset (highest priority, immediate grant from REQ_0)
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt0 expected 1 before reset");
    // Assert reset
    apply_reset();
    // During reset, all grants deasserted, outputs reflect master 0 (which is requesting, but grant is 0)
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt0 expected 0 during reset");
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt1 expected 0 during reset");
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt2 expected 0 during reset");
    // Outputs should reflect master 0 inputs (muxSel reset to 0)
    check_muxsel_master0();
    // Release reset
    release_reset();
    // After reset, arbiter is in REQ_0. Master 0 request is still active, so it should grant immediately (next posedge).
    // Wait one cycle for grant to assert.
    wait_cycles(1);
    if (gnt0 !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt0 expected 1 after reset");
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt1 expected 0 after reset");
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request: gnt2 expected 0 after reset");
    check_muxsel_master0();
    // Clean up
    init_masters();
    wait_cycles(1);

    // ------------------------------------------------------------
    // Scenario: reset_active_with_master1_request
    // Description: Reset asserted while master 1 is requesting (and granted). After reset, master 1 request still present.
    //              Arbiter should reset to REQ_0, grants deasserted, then check master 0 first.
    // ------------------------------------------------------------
    $display("Running: reset_active_with_master1_request");
    // Set master 1 requesting (master 0 idle)
    drive_master(1, 8'h33, 8'h44, 1'b1, 1'b1, 1'b1);
    // Arbiter starts at REQ_0, moves to REQ_1 (1 cycle), then to GNT_1 (1 cycle)
    wait_cycles(2);
    // Master 1 should be granted before reset
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt1 expected 1 before reset");
    // Assert reset
    apply_reset();
    // During reset, all grants deasserted, outputs reflect master 0 (idle, since master 0 not requesting)
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt0 expected 0 during reset");
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt1 expected 0 during reset");
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt2 expected 0 during reset");
    // muxSel reset to master 0, outputs reflect master 0 inputs (idle)
    check_muxsel_master0();
    // Release reset
    release_reset();
    // After reset, arbiter starts at REQ_0. Master 0 is not requesting, so it should move to REQ_1 and grant master 1.
    // This takes 2 cycles: REQ_0 -> REQ_1 -> GNT_1
    wait_cycles(2);
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt0 expected 0 after reset");
    if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt1 expected 1 after reset");
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: gnt2 expected 0 after reset");
    // Outputs should reflect master 1
    if (addr_o !== addr1_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: addr_o mismatch");
    if (data_o !== data1_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: data_o mismatch");
    if (stb_o  !== stb1_i)  $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: stb_o mismatch");
    if (we_o   !== we1_i)   $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request: we_o mismatch");
    // Clean up
    init_masters();
    wait_cycles(1);

    // ------------------------------------------------------------
    // Scenario: reset_active_with_master2_request
    // Description: Reset asserted while master 2 is requesting (and granted). After reset, master 2 request still present.
    //              Arbiter should reset to REQ_0, grants deasserted, then check master 0, then master 1, then grant master 2.
    // ------------------------------------------------------------
    $display("Running: reset_active_with_master2_request");
    // Set master 2 requesting (masters 0 and 1 idle)
    drive_master(2, 8'h55, 8'h66, 1'b0, 1'b1, 1'b1);
    // Arbiter starts at REQ_0, moves to REQ_1 (1 cycle), REQ_2 (1 cycle), then GNT_2 (1 cycle)
    wait_cycles(3);
    // Master 2 should be granted before reset (assuming no other requests)
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt2 expected 1 before reset");
    // Assert reset
    apply_reset();
    // During reset, all grants deasserted, outputs reflect master 0 (idle)
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt0 expected 0 during reset");
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt1 expected 0 during reset");
    if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt2 expected 0 during reset");
    check_muxsel_master0();
    // Release reset
    release_reset();
    // After reset, arbiter starts at REQ_0. Master 0 not requesting -> REQ_1. Master 1 not requesting -> REQ_2. Grant master 2.
    // This takes 3 cycles: REQ_0 -> REQ_1 -> REQ_2 -> GNT_2
    wait_cycles(3);
    if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt0 expected 0 after reset");
    if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt1 expected 0 after reset");
    if (gnt2 !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: gnt2 expected 1 after reset");
    // Outputs should reflect master 2
    if (addr_o !== addr2_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: addr_o mismatch");
    if (data_o !== data2_i) $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: data_o mismatch");
    if (stb_o  !== stb2_i)  $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: stb_o mismatch");
    if (we_o   !== we2_i)   $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request: we_o mismatch");
    // Clean up
    init_masters();
    wait_cycles(1);

    // All scenarios passed
    $display("PASS: [REQ_RESET]");
    $finish;
  end

endmodule
