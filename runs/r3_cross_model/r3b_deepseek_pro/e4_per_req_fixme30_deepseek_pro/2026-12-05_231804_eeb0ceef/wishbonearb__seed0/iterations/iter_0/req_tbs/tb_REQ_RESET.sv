module tb_REQ_RESET;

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
    $finish;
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
        $fatal(1, "FAIL: [REQ_RESET] %s: gnt0 is %b, expected 0", scenario, gnt0);
      end
      if (gnt1 !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_RESET] %s: gnt1 is %b, expected 0", scenario, gnt1);
      end
      if (gnt2 !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_RESET] %s: gnt2 is %b, expected 0", scenario, gnt2);
      end

      // 2. Mux selector should be 0 (master 0 selected by default)
      //    This means addr_o, data_o, stb_o, we_o should equal master0 inputs.
      if (addr_o !== addr0_i) begin
        $fatal(1, "FAIL: [REQ_RESET] %s: addr_o is %h, expected %h (master0)", scenario, addr_o, addr0_i);
      end
      if (data_o !== data0_i) begin
        $fatal(1, "FAIL: [REQ_RESET] %s: data_o is %h, expected %h (master0)", scenario, data_o, data0_i);
      end
      if (stb_o !== stb0_i) begin
        $fatal(1, "FAIL: [REQ_RESET] %s: stb_o is %b, expected %b (master0)", scenario, stb_o, stb0_i);
      end
      if (we_o !== we0_i) begin
        $fatal(1, "FAIL: [REQ_RESET] %s: we_o is %b, expected %b (master0)", scenario, we_o, we0_i);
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
