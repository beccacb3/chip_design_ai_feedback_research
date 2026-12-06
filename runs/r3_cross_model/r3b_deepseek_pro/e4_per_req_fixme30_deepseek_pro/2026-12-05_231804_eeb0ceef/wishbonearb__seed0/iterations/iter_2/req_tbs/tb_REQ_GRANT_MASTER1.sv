module tb_REQ_GRANT_MASTER1;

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

  // Task: apply reset
  task automatic apply_reset();
    rst <= 1'b1;
    @(posedge clk);
    rst <= 1'b0;
    @(posedge clk);
  endtask

  // Task: initialize all master inputs to idle
  task automatic init_masters();
    addr0_i <= 8'h00; data0_i <= 8'h00; stb0_i <= 1'b0; we0_i <= 1'b0; req0 <= 1'b0;
    addr1_i <= 8'h00; data1_i <= 8'h00; stb1_i <= 1'b0; we1_i <= 1'b0; req1 <= 1'b0;
    addr2_i <= 8'h00; data2_i <= 8'h00; stb2_i <= 1'b0; we2_i <= 1'b0; req2 <= 1'b0;
  endtask

  // Task: drive master1 signals
  task automatic drive_master1(input logic [7:0] addr, input logic [7:0] data,
                               input logic stb, input logic we, input logic req);
    addr1_i <= addr;
    data1_i <= data;
    stb1_i  <= stb;
    we1_i   <= we;
    req1    <= req;
  endtask

  // Task: drive master0 signals
  task automatic drive_master0(input logic [7:0] addr, input logic [7:0] data,
                               input logic stb, input logic we, input logic req);
    addr0_i <= addr;
    data0_i <= data;
    stb0_i  <= stb;
    we0_i   <= we;
    req0    <= req;
  endtask

  // Task: drive master2 signals
  task automatic drive_master2(input logic [7:0] addr, input logic [7:0] data,
                               input logic stb, input logic we, input logic req);
    addr2_i <= addr;
    data2_i <= data;
    stb2_i  <= stb;
    we2_i   <= we;
    req2    <= req;
  endtask

  // Task: check that master1 is granted and its signals are selected
  task automatic check_master1_granted(input logic [7:0] exp_addr, input logic [7:0] exp_data,
                                       input logic exp_stb, input logic exp_we);
    if (gnt1 !== 1'b1)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Expected gnt1=1, got %b", gnt1);
    if (gnt0 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Expected gnt0=0, got %b", gnt0);
    if (gnt2 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Expected gnt2=0, got %b", gnt2);
    if (addr_o !== exp_addr)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Expected addr_o=%h, got %h", exp_addr, addr_o);
    if (data_o !== exp_data)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Expected data_o=%h, got %h", exp_data, data_o);
    if (stb_o !== exp_stb)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Expected stb_o=%b, got %b", exp_stb, stb_o);
    if (we_o !== exp_we)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Expected we_o=%b, got %b", exp_we, we_o);
  endtask

  // Task: check that no master is granted (all grants deasserted)
  task automatic check_no_grant();
    if (gnt0 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Expected gnt0=0, got %b", gnt0);
    if (gnt1 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Expected gnt1=0, got %b", gnt1);
    if (gnt2 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Expected gnt2=0, got %b", gnt2);
  endtask

  // Task: wait for a specified number of clock cycles
  task automatic wait_cycles(input int n);
    repeat (n) @(posedge clk);
  endtask

  // =========================================================================
  // Test scenarios
  // =========================================================================

  initial begin
    // Initialize
    clk = 1'b0;
    init_masters();
    apply_reset();

    // ---------------------------------------------------------------
    // Scenario: grant_acquisition
    // Description: After reset, arbiter is in REQ_0. With req0=0, it moves
    // to REQ_1. If req1=1, it should grant master1.
    // Timing: Cycle 0 (reset deassert) -> REQ_0
    //         Cycle 1: sample req0=0 -> REQ_1
    //         Cycle 2: sample req1=1 -> GNT_1
    //         Cycle 3: gnt1 asserted, outputs valid
    // ---------------------------------------------------------------
    $display("Running: grant_acquisition");
    // Ensure req0 and req2 are low, req1 high
    drive_master0(8'hAA, 8'hBB, 1'b1, 1'b1, 1'b0);
    drive_master1(8'h12, 8'h34, 1'b1, 1'b0, 1'b1);
    drive_master2(8'hCC, 8'hDD, 1'b0, 1'b0, 1'b0);
    // Wait 3 cycles: REQ_0 -> REQ_1 -> GNT_1 (gnt1 stable after 3rd edge)
    wait_cycles(3);
    check_master1_granted(8'h12, 8'h34, 1'b1, 1'b0);

    // ---------------------------------------------------------------
    // Scenario: master1_granted_with_request
    // Description: While in GNT_1, req1 remains asserted, gnt1 stays high
    // and master1 signals are continuously selected.
    // ---------------------------------------------------------------
    $display("Running: master1_granted_with_request");
    // Change master1 signals while req1 stays high
    drive_master1(8'h56, 8'h78, 1'b0, 1'b1, 1'b1);
    wait_cycles(1);
    check_master1_granted(8'h56, 8'h78, 1'b0, 1'b1);
    // Change again
    drive_master1(8'h9A, 8'hBC, 1'b1, 1'b1, 1'b1);
    wait_cycles(1);
    check_master1_granted(8'h9A, 8'hBC, 1'b1, 1'b1);

    // ---------------------------------------------------------------
    // Scenario: grant_retention_under_contention
    // Description: While master1 is granted (req1=1), other masters
    // assert requests. Arbiter must hold gnt1 and not switch.
    // ---------------------------------------------------------------
    $display("Running: grant_retention_under_contention");
    // Keep req1=1, assert req0 and req2
    drive_master0(8'hFF, 8'hEE, 1'b1, 1'b1, 1'b1);
    drive_master2(8'h11, 8'h22, 1'b1, 1'b0, 1'b1);
    wait_cycles(2);
    // Master1 should still be granted
    check_master1_granted(8'h9A, 8'hBC, 1'b1, 1'b1);
    // Deassert req0 and req2, keep req1
    drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
    drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
    wait_cycles(1);
    check_master1_granted(8'h9A, 8'hBC, 1'b1, 1'b1);

    // ---------------------------------------------------------------
    // Scenario: master1_granted_request_released
    // Description: When req1 deasserts, arbiter deasserts gnt1 and
    // transitions to REQ_2.
    // Timing: Cycle N:   drive req1=0
    //         Cycle N+1: DUT samples req1=0, transitions GNT_1 -> REQ_2
    //         Cycle N+2: gnt1 deasserted, outputs reflect REQ_2 state
    // ---------------------------------------------------------------
    $display("Running: master1_granted_request_released");
    // Deassert req1
    drive_master1(8'h9A, 8'hBC, 1'b1, 1'b1, 1'b0);
    // Wait 2 cycles for state machine to sample req1=0 and update gnt1
    wait_cycles(2);
    // gnt1 should be deasserted
    if (gnt1 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] After req1 deassert, gnt1 should be 0, got %b", gnt1);
    // Arbiter should now be in REQ_2. With req2=0, no grant should be active.
    check_no_grant();

    // ---------------------------------------------------------------
    // Scenario: grant_release
    // Description: After releasing master1, arbiter moves to REQ_2.
    // If req2 is asserted, it should grant master2 (not master1).
    // Then, when master2 releases, it cycles back to REQ_0.
    // This verifies the full release and transition sequence.
    // ---------------------------------------------------------------
    $display("Running: grant_release");
    // Assert req2
    drive_master2(8'h33, 8'h44, 1'b0, 1'b1, 1'b1);
    // Wait 2 cycles: REQ_2 -> GNT_2 (gnt2 stable after 2nd edge from REQ_2)
    wait_cycles(2);
    if (gnt2 !== 1'b1)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Expected gnt2=1 after req2, got %b", gnt2);
    if (gnt1 !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 should remain 0 when master2 granted, got %b", gnt1);
    // Release req2
    drive_master2(8'h33, 8'h44, 1'b0, 1'b1, 1'b0);
    // Wait 2 cycles for state machine to sample req2=0 and update gnt2
    wait_cycles(2);
    check_no_grant();
    // Now arbiter should be in REQ_0. Assert req0 to confirm cycle.
    drive_master0(8'hAA, 8'hBB, 1'b1, 1'b0, 1'b1);
    // Wait 2 cycles: REQ_0 -> GNT_0 (gnt0 stable after 2nd edge from REQ_0)
    wait_cycles(2);
    if (gnt0 !== 1'b1)
      $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Expected gnt0=1 after cycling back, got %b", gnt0);
    // Release req0
    drive_master0(8'hAA, 8'hBB, 1'b1, 1'b0, 1'b0);
    // Wait 2 cycles for state machine to sample req0=0 and update gnt0
    wait_cycles(2);
    check_no_grant();

    // All tests passed
    $display("PASS: [REQ_GRANT_MASTER1]");
    $finish;
  end

endmodule
