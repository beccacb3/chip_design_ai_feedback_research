`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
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

  // Clock generation: 10 time units period
  always #5 clk = ~clk;

  // Task to apply reset and check initial state
  task automatic check_reset_state();
    // After reset, all grants must be 0
    if (gnt0 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt0 not 0 after reset"); end
    if (gnt1 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt1 not 0 after reset"); end
    if (gnt2 !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gnt2 not 0 after reset"); end

    // Outputs should reflect master 0 (muxSel = 0) when no grant is active
    // According to spec: muxSel selects master 0 after reset (REQ_0 state)
    // The combinational logic maps master 0 inputs to outputs when muxSel=0
    if (addr_o !== addr0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] addr_o does not reflect master 0 after reset"); end
    if (data_o !== data0_i) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] data_o does not reflect master 0 after reset"); end
    if (stb_o  !== stb0_i)  begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] stb_o does not reflect master 0 after reset"); end
    if (we_o   !== we0_i)   begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] we_o does not reflect master 0 after reset"); end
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
    if (gnt1 !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Precondition: gnt1 not asserted before reset test"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_GRANT_MASTER0 =====
module tb_REQ_GRANT_MASTER0;
    reg __req_done = 1'b0;

    // DUT signals
    logic        clk;
    logic        rst;
    logic [7:0]  addr0_i, addr1_i, addr2_i;
    logic [7:0]  data0_i, data1_i, data2_i;
    logic        stb0_i, stb1_i, stb2_i;
    logic        we0_i, we1_i, we2_i;
    logic        req0, req1, req2;
    logic        gnt0, gnt1, gnt2;
    logic [7:0]  addr_o;
    logic [7:0]  data_o;
    logic        stb_o;
    logic        we_o;

    // DUT instantiation
    wishboneArb dut (
        .clk    (clk),
        .rst    (rst),
        .addr0_i(addr0_i),
        .data0_i(data0_i),
        .stb0_i (stb0_i),
        .we0_i  (we0_i),
        .req0   (req0),
        .gnt0   (gnt0),
        .addr1_i(addr1_i),
        .data1_i(data1_i),
        .stb1_i (stb1_i),
        .we1_i  (we1_i),
        .req1   (req1),
        .gnt1   (gnt1),
        .addr2_i(addr2_i),
        .data2_i(data2_i),
        .stb2_i (stb2_i),
        .we2_i  (we2_i),
        .req2   (req2),
        .gnt2   (gnt2),
        .addr_o (addr_o),
        .data_o (data_o),
        .stb_o  (stb_o),
        .we_o   (we_o)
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

    // Task to drive master0 signals
    task automatic drive_master0(input logic [7:0] addr, input logic [7:0] data,
                                 input logic stb, input logic we, input logic req);
        addr0_i <= addr;
        data0_i <= data;
        stb0_i  <= stb;
        we0_i   <= we;
        req0    <= req;
    endtask

    // Task to drive master1 signals
    task automatic drive_master1(input logic [7:0] addr, input logic [7:0] data,
                                 input logic stb, input logic we, input logic req);
        addr1_i <= addr;
        data1_i <= data;
        stb1_i  <= stb;
        we1_i   <= we;
        req1    <= req;
    endtask

    // Task to drive master2 signals
    task automatic drive_master2(input logic [7:0] addr, input logic [7:0] data,
                                 input logic stb, input logic we, input logic req);
        addr2_i <= addr;
        data2_i <= data;
        stb2_i  <= stb;
        we2_i   <= we;
        req2    <= req;
    endtask

    // Task to check DUT outputs against expected values
    task automatic check_outputs(input logic        exp_gnt0, exp_gnt1, exp_gnt2,
                                 input logic [7:0]  exp_addr,
                                 input logic [7:0]  exp_data,
                                 input logic        exp_stb,
                                 input logic        exp_we,
                                 input string        check_name);
        if (gnt0 !== exp_gnt0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt0 mismatch. Expected %b, got %b",
                   check_name, exp_gnt0, gnt0); end
        if (gnt1 !== exp_gnt1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt1 mismatch. Expected %b, got %b",
                   check_name, exp_gnt1, gnt1); end
        if (gnt2 !== exp_gnt2)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt2 mismatch. Expected %b, got %b",
                   check_name, exp_gnt2, gnt2); end
        if (addr_o !== exp_addr)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: addr_o mismatch. Expected 0x%h, got 0x%h",
                   check_name, exp_addr, addr_o); end
        if (data_o !== exp_data)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: data_o mismatch. Expected 0x%h, got 0x%h",
                   check_name, exp_data, data_o); end
        if (stb_o !== exp_stb)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: stb_o mismatch. Expected %b, got %b",
                   check_name, exp_stb, stb_o); end
        if (we_o !== exp_we)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: we_o mismatch. Expected %b, got %b",
                   check_name, exp_we, we_o); end
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // --------------------------------------------------------
    // Test scenarios
    // --------------------------------------------------------
    initial begin
        // Initialize
        clk = 1'b0;
        init_masters();
        apply_reset();

        // After reset, all grants should be deasserted
        check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "post_reset");

        // ====================================================
        // Scenario: master0_granted_with_request
        // Description: When master0 requests, it should be granted
        //              and its inputs should appear on outputs.
        // ====================================================
        $display("Running: master0_granted_with_request");
        // Drive master0 with known values
        drive_master0(8'hAA, 8'h55, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        // After one cycle, gnt0 should be asserted and outputs reflect master0
        check_outputs(1'b1, 1'b0, 1'b0, 8'hAA, 8'h55, 1'b1, 1'b1, "master0_granted_with_request");
        // Deassert request to clean up for next test
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        wait_cycles(2);

        // ====================================================
        // Scenario: master0_granted_request_released
        // Description: When req0 deasserts, gnt0 deasserts and
        //              arbiter moves to REQ_1.
        // ====================================================
        $display("Running: master0_granted_request_released");
        // First, get grant for master0
        drive_master0(8'hBB, 8'hCC, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        check_outputs(1'b1, 1'b0, 1'b0, 8'hBB, 8'hCC, 1'b1, 1'b0, "master0_granted_request_released_granted");
        // Now deassert req0
        drive_master0(8'hBB, 8'hCC, 1'b1, 1'b0, 1'b0);
        @(posedge clk);
        // gnt0 should deassert, outputs should go to default (all zeros)
        check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "master0_granted_request_released_released");
        wait_cycles(1);

        // ====================================================
        // Scenario: grant_acquisition
        // Description: From idle, master0 request immediately
        //              results in grant and correct output selection.
        // ====================================================
        $display("Running: grant_acquisition");
        // Ensure idle
        init_masters();
        wait_cycles(2);
        // Request from master0
        drive_master0(8'h11, 8'h22, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        check_outputs(1'b1, 1'b0, 1'b0, 8'h11, 8'h22, 1'b1, 1'b1, "grant_acquisition");
        // Cleanup
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        wait_cycles(2);

        // ====================================================
        // Scenario: grant_retention_under_contention
        // Description: While master0 holds grant, other masters
        //              request but master0 retains grant until
        //              req0 deasserts.
        // ====================================================
        $display("Running: grant_retention_under_contention");
        // Start with master0 request
        drive_master0(8'h33, 8'h44, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        check_outputs(1'b1, 1'b0, 1'b0, 8'h33, 8'h44, 1'b1, 1'b0, "grant_retention_under_contention_granted");
        // Now assert requests from master1 and master2
        drive_master1(8'h55, 8'h66, 1'b1, 1'b1, 1'b1);
        drive_master2(8'h77, 8'h88, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        // Master0 should still hold grant
        check_outputs(1'b1, 1'b0, 1'b0, 8'h33, 8'h44, 1'b1, 1'b0, "grant_retention_under_contention_held");
        // Deassert master0 request
        drive_master0(8'h33, 8'h44, 1'b1, 1'b0, 1'b0);
        @(posedge clk);
        // Now master0 should release grant, and arbiter moves to REQ_1
        // Since master1 is requesting, it should be granted next
        check_outputs(1'b0, 1'b1, 1'b0, 8'h55, 8'h66, 1'b1, 1'b1, "grant_retention_under_contention_released_to_master1");
        // Cleanup
        drive_master1(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        wait_cycles(2);

        // ====================================================
        // Scenario: grant_release
        // Description: Verify that after master0 releases request,
        //              gnt0 deasserts and outputs return to idle.
        // ====================================================
        $display("Running: grant_release");
        // Get grant for master0
        drive_master0(8'h99, 8'hAA, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        check_outputs(1'b1, 1'b0, 1'b0, 8'h99, 8'hAA, 1'b1, 1'b1, "grant_release_granted");
        // Release request
        drive_master0(8'h99, 8'hAA, 1'b1, 1'b1, 1'b0);
        @(posedge clk);
        // Check that grant is deasserted and outputs are idle
        check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "grant_release_released");
        wait_cycles(1);

        // ====================================================
        // Additional corner: master0 request during reset
        // ====================================================
        $display("Running: master0_request_during_reset");
        init_masters();
        apply_reset();
        // During reset, drive master0 request
        drive_master0(8'hFF, 8'hEE, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        // While reset is high, grants should be 0
        if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER0] master0_request_during_reset: grants not zero during reset"); end
        // Release reset
        rst <= 1'b0;
        @(posedge clk);
        // Now master0 should be granted
        check_outputs(1'b1, 1'b0, 1'b0, 8'hFF, 8'hEE, 1'b1, 1'b1, "master0_request_during_reset_after_reset");
        // Cleanup
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        wait_cycles(2);

        // ====================================================
        // Additional corner: master0 re-request after release
        // ====================================================
        $display("Running: master0_re_request");
        init_masters();
        wait_cycles(2);
        // Request, grant, release
        drive_master0(8'h12, 8'h34, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        check_outputs(1'b1, 1'b0, 1'b0, 8'h12, 8'h34, 1'b1, 1'b0, "master0_re_request_first_grant");
        drive_master0(8'h12, 8'h34, 1'b1, 1'b0, 1'b0);
        @(posedge clk);
        check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "master0_re_request_release");
        // Wait a cycle, then request again
        wait_cycles(1);
        drive_master0(8'h56, 8'h78, 1'b0, 1'b1, 1'b1);
        @(posedge clk);
        check_outputs(1'b1, 1'b0, 1'b0, 8'h56, 8'h78, 1'b0, 1'b1, "master0_re_request_second_grant");
        // Cleanup
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        wait_cycles(2);

        // All tests passed
        $display("PASS: [REQ_GRANT_MASTER0]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_GRANT_MASTER2 =====
module tb_REQ_GRANT_MASTER2;
    reg __req_done = 1'b0;

    // DUT signals
    logic        clk;
    logic        rst;
    logic [7:0]  addr0_i, addr1_i, addr2_i;
    logic [7:0]  data0_i, data1_i, data2_i;
    logic        stb0_i, stb1_i, stb2_i;
    logic        we0_i, we1_i, we2_i;
    logic        req0, req1, req2;
    logic        gnt0, gnt1, gnt2;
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

    // Task to drive master2 signals and check outputs
    task automatic check_master2_granted(
        input [7:0] addr_val,
        input [7:0] data_val,
        input       stb_val,
        input       we_val
    );
        // Drive master2 inputs
        addr2_i <= addr_val;
        data2_i <= data_val;
        stb2_i  <= stb_val;
        we2_i   <= we_val;
        req2    <= 1'b1;

        @(posedge clk);

        // Check grant signal
        if (gnt2 !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 not asserted when req2 is active"); end
        end
        // Check other grants are deasserted
        if (gnt0 !== 1'b0 || gnt1 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Other grant signals asserted while master2 granted"); end
        end
        // Check mux outputs reflect master2 inputs
        if (addr_o !== addr_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] addr_o mismatch. Expected %h, got %h", addr_val, addr_o); end
        end
        if (data_o !== data_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] data_o mismatch. Expected %h, got %h", data_val, data_o); end
        end
        if (stb_o !== stb_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] stb_o mismatch. Expected %b, got %b", stb_val, stb_o); end
        end
        if (we_o !== we_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] we_o mismatch. Expected %b, got %b", we_val, we_o); end
        end
    endtask

    // Task to release master2 request and check transition
    task automatic release_master2_and_check();
        req2 <= 1'b0;
        @(posedge clk);

        // After deassertion, gnt2 should be low
        if (gnt2 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 not deasserted after req2 deassertion"); end
        end
        // Check that outputs are not driven by master2 anymore (should be idle or next master)
        // At this point, no other requests are active, so outputs should be zero/idle
        if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 1'b0 || we_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Outputs not idle after master2 releases bus"); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        init_masters();
        apply_reset();

        // ------------------------------------------------------------
        // Scenario: master2_granted_with_request
        // Description: When in GNT_2 state, the arbiter asserts gnt2,
        // selects master 2's inputs via muxSel, and holds the grant
        // while req2 remains asserted.
        // ------------------------------------------------------------
        $display("Running: master2_granted_with_request");
        // First, ensure we can reach GNT_2 by requesting only master2
        check_master2_granted(8'hAA, 8'h55, 1'b1, 1'b1);
        // Hold for a few cycles to verify retention
        repeat(3) begin
            @(posedge clk);
            if (gnt2 !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 deasserted while req2 still active"); end
            end
            if (addr_o !== 8'hAA || data_o !== 8'h55 || stb_o !== 1'b1 || we_o !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Outputs changed while master2 holds grant"); end
            end
        end
        // Release and check
        release_master2_and_check();

        // ------------------------------------------------------------
        // Scenario: master2_granted_request_released
        // Description: When req2 deasserts, the arbiter deasserts gnt2
        // and transitions to REQ_0.
        // ------------------------------------------------------------
        $display("Running: master2_granted_request_released");
        // Already covered by release_master2_and_check above.
        // Additional explicit check: after release, a new request from master0
        // should be granted immediately (proves transition to REQ_0).
        req0 <= 1'b1;
        addr0_i <= 8'h0F;
        data0_i <= 8'hF0;
        stb0_i  <= 1'b1;
        we0_i   <= 1'b0;
        @(posedge clk);
        if (gnt0 !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] After master2 release, master0 not granted (REQ_0 transition failed)"); end
        end
        if (addr_o !== 8'h0F || data_o !== 8'hF0 || stb_o !== 1'b1 || we_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master0 outputs not selected after master2 release"); end
        end
        // Clean up
        req0 <= 1'b0;
        @(posedge clk);

        // ------------------------------------------------------------
        // Scenario: grant_acquisition
        // Description: Verify that master2 can acquire the grant when
        // no higher priority masters are requesting.
        // ------------------------------------------------------------
        $display("Running: grant_acquisition");
        // Ensure all requests are off
        init_masters();
        @(posedge clk);
        // Request from master2
        req2 <= 1'b1;
        addr2_i <= 8'h22;
        data2_i <= 8'h33;
        stb2_i  <= 1'b1;
        we2_i   <= 1'b0;
        @(posedge clk);
        if (gnt2 !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master2 failed to acquire grant when no other requests"); end
        end
        if (addr_o !== 8'h22 || data_o !== 8'h33 || stb_o !== 1'b1 || we_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master2 outputs not selected on grant acquisition"); end
        end
        // Release
        req2 <= 1'b0;
        @(posedge clk);

        // ------------------------------------------------------------
        // Scenario: grant_retention_under_contention
        // Description: While master2 holds the grant, higher priority
        // masters request but master2 retains grant until it releases.
        // ------------------------------------------------------------
        $display("Running: grant_retention_under_contention");
        init_masters();
        @(posedge clk);
        // Master2 acquires grant
        req2 <= 1'b1;
        addr2_i <= 8'h44;
        data2_i <= 8'h55;
        stb2_i  <= 1'b1;
        we2_i   <= 1'b1;
        @(posedge clk);
        if (gnt2 !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master2 failed to acquire grant before contention test"); end
        end
        // Now assert higher priority requests
        req0 <= 1'b1;
        req1 <= 1'b1;
        addr0_i <= 8'hFF;
        data0_i <= 8'hEE;
        stb0_i  <= 1'b1;
        we0_i   <= 1'b0;
        addr1_i <= 8'hDD;
        data1_i <= 8'hCC;
        stb1_i  <= 1'b1;
        we1_i   <= 1'b0;
        @(posedge clk);
        // Master2 should still hold grant
        if (gnt2 !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master2 lost grant under higher priority contention"); end
        end
        if (gnt0 !== 1'b0 || gnt1 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Higher priority master granted while master2 holds grant"); end
        end
        // Outputs must still reflect master2
        if (addr_o !== 8'h44 || data_o !== 8'h55 || stb_o !== 1'b1 || we_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Outputs changed under contention while master2 holds grant"); end
        end
        // Now release master2
        req2 <= 1'b0;
        @(posedge clk);
        if (gnt2 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 not deasserted after release under contention"); end
        end
        // After release, highest priority (master0) should be granted next cycle
        @(posedge clk);
        if (gnt0 !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master0 not granted after master2 release under contention"); end
        end
        // Clean up
        req0 <= 1'b0;
        req1 <= 1'b0;
        @(posedge clk);

        // ------------------------------------------------------------
        // Scenario: grant_release
        // Description: Verify that when req2 deasserts, gnt2 deasserts
        // and arbiter moves to REQ_0 (already partially covered, but
        // do a standalone check with no other requests).
        // ------------------------------------------------------------
        $display("Running: grant_release");
        init_masters();
        @(posedge clk);
        // Acquire grant
        req2 <= 1'b1;
        addr2_i <= 8'h77;
        data2_i <= 8'h88;
        stb2_i  <= 1'b0;
        we2_i   <= 1'b0;
        @(posedge clk);
        if (gnt2 !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master2 failed to acquire grant for release test"); end
        end
        // Release
        req2 <= 1'b0;
        @(posedge clk);
        if (gnt2 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 not deasserted on release"); end
        end
        // Check that outputs are idle
        if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 1'b0 || we_o !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Outputs not idle after master2 release"); end
        end
        // Verify that a subsequent request from master2 can be granted again
        req2 <= 1'b1;
        addr2_i <= 8'h99;
        data2_i <= 8'hAA;
        stb2_i  <= 1'b1;
        we2_i   <= 1'b1;
        @(posedge clk);
        if (gnt2 !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master2 failed to re-acquire grant after release"); end
        end
        if (addr_o !== 8'h99 || data_o !== 8'hAA || stb_o !== 1'b1 || we_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master2 outputs incorrect on re-acquisition"); end
        end
        // Final cleanup
        req2 <= 1'b0;
        @(posedge clk);

        // All tests passed
        $display("PASS: [REQ_GRANT_MASTER2]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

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

  // Task: apply reset
  task automatic apply_reset();
    rst <= 1'b1;
    @(posedge clk);
    rst <= 1'b0;
    @(posedge clk);
  endtask

  // Task: initialize all master inputs to idle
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

  // Task: drive master1 signals and request
  task automatic drive_master1(
    input logic [7:0] addr,
    input logic [7:0] data,
    input logic       stb,
    input logic       we
  );
    addr1_i <= addr;
    data1_i <= data;
    stb1_i  <= stb;
    we1_i   <= we;
    req1    <= 1'b1;
  endtask

  // Task: release master1 request
  task automatic release_master1();
    req1    <= 1'b0;
    addr1_i <= 8'h00;
    data1_i <= 8'h00;
    stb1_i  <= 1'b0;
    we1_i   <= 1'b0;
  endtask

  // Task: wait for gnt1 to be asserted
  task automatic wait_for_gnt1();
    int timeout = 100;
    while (gnt1 !== 1'b1 && timeout > 0) begin
      @(posedge clk);
      timeout--;
    end
    if (timeout == 0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Timeout waiting for gnt1 assertion"); end
    end
  endtask

  // Task: check outputs match master1 inputs
  task automatic check_outputs_match_master1(
    input logic [7:0] exp_addr,
    input logic [7:0] exp_data,
    input logic       exp_stb,
    input logic       exp_we
  );
    if (addr_o !== exp_addr) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch. Expected: %h, Got: %h", exp_addr, addr_o); end
    end
    if (data_o !== exp_data) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch. Expected: %h, Got: %h", exp_data, data_o); end
    end
    if (stb_o !== exp_stb) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch. Expected: %b, Got: %b", exp_stb, stb_o); end
    end
    if (we_o !== exp_we) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch. Expected: %b, Got: %b", exp_we, we_o); end
    end
  endtask

  // Task: check that gnt1 is the only grant asserted
  task automatic check_exclusive_gnt1();
    if (gnt0 !== 1'b0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt0 asserted when only gnt1 should be"); end
    end
    if (gnt2 !== 1'b0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt2 asserted when only gnt1 should be"); end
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
    // Drive master1 with known values, no other requests
    drive_master1(8'hA5, 8'h5A, 1'b1, 1'b0);
    wait_for_gnt1();
    @(posedge clk); // let outputs settle
    check_outputs_match_master1(8'hA5, 8'h5A, 1'b1, 1'b0);
    check_exclusive_gnt1();
    release_master1();
    @(posedge clk);

    // ------------------------------------------------------------
    // Scenario: mux_selects_master1_with_strobe
    // Description: Verify that stb_o follows stb1_i when master1 is selected.
    // Test both strobe high and low.
    // ------------------------------------------------------------
    $display("Running: mux_selects_master1_with_strobe");
    // Test with strobe low
    drive_master1(8'h11, 8'h22, 1'b0, 1'b0);
    wait_for_gnt1();
    @(posedge clk);
    check_outputs_match_master1(8'h11, 8'h22, 1'b0, 1'b0);
    check_exclusive_gnt1();
    release_master1();
    @(posedge clk);

    // Test with strobe high
    drive_master1(8'h33, 8'h44, 1'b1, 1'b0);
    wait_for_gnt1();
    @(posedge clk);
    check_outputs_match_master1(8'h33, 8'h44, 1'b1, 1'b0);
    check_exclusive_gnt1();
    release_master1();
    @(posedge clk);

    // ------------------------------------------------------------
    // Scenario: mux_selects_master1_write
    // Description: Verify that we_o follows we1_i when master1 is selected.
    // Test both write and read modes.
    // ------------------------------------------------------------
    $display("Running: mux_selects_master1_write");
    // Test write mode (we=1)
    drive_master1(8'h55, 8'h66, 1'b1, 1'b1);
    wait_for_gnt1();
    @(posedge clk);
    check_outputs_match_master1(8'h55, 8'h66, 1'b1, 1'b1);
    check_exclusive_gnt1();
    release_master1();
    @(posedge clk);

    // Test read mode (we=0)
    drive_master1(8'h77, 8'h88, 1'b1, 1'b0);
    wait_for_gnt1();
    @(posedge clk);
    check_outputs_match_master1(8'h77, 8'h88, 1'b1, 1'b0);
    check_exclusive_gnt1();
    release_master1();
    @(posedge clk);

    // ------------------------------------------------------------
    // Scenario: distinct_master_data
    // Description: Verify that when master1 is selected, the outputs
    // reflect master1's data and not data from other masters.
    // Drive different values on all masters and ensure only master1
    // values appear on outputs.
    // ------------------------------------------------------------
    $display("Running: distinct_master_data");
    // Set up all masters with distinct values
    addr0_i <= 8'h00;
    data0_i <= 8'h00;
    stb0_i  <= 1'b0;
    we0_i   <= 1'b0;
    req0    <= 1'b0;

    addr2_i <= 8'hFF;
    data2_i <= 8'hFF;
    stb2_i  <= 1'b1;
    we2_i   <= 1'b1;
    req2    <= 1'b0; // master2 not requesting

    // Drive master1 with distinct values
    drive_master1(8'hAB, 8'hCD, 1'b1, 1'b1);
    wait_for_gnt1();
    @(posedge clk);
    check_outputs_match_master1(8'hAB, 8'hCD, 1'b1, 1'b1);
    check_exclusive_gnt1();

    // Now also assert req0 (higher priority) while master1 is still active
    // Master1 should retain grant because req1 is still asserted
    // (spec: arbiter remains in grant state as long as request is asserted)
    req0 <= 1'b1;
    addr0_i <= 8'hDE;
    data0_i <= 8'hAD;
    stb0_i  <= 1'b1;
    we0_i   <= 1'b0;
    @(posedge clk);
    // Outputs should still reflect master1
    check_outputs_match_master1(8'hAB, 8'hCD, 1'b1, 1'b1);
    check_exclusive_gnt1();

    // Release master1, then master0 should get grant
    release_master1();
    @(posedge clk);
    // Now master0 should be granted, verify master1 outputs are gone
    if (gnt0 !== 1'b1) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt0 not asserted after master1 release"); end
    end
    // Clean up
    req0 <= 1'b0;
    addr0_i <= 8'h00;
    data0_i <= 8'h00;
    stb0_i  <= 1'b0;
    we0_i   <= 1'b0;
    addr2_i <= 8'h00;
    data2_i <= 8'h00;
    stb2_i  <= 1'b0;
    we2_i   <= 1'b0;
    @(posedge clk);

    // ------------------------------------------------------------
    // Additional corner: master1 with all-zero address/data
    // ------------------------------------------------------------
    $display("Running: master1_zero_values");
    drive_master1(8'h00, 8'h00, 1'b0, 1'b0);
    wait_for_gnt1();
    @(posedge clk);
    check_outputs_match_master1(8'h00, 8'h00, 1'b0, 1'b0);
    check_exclusive_gnt1();
    release_master1();
    @(posedge clk);

    // ------------------------------------------------------------
    // Additional corner: master1 with all-ones address/data
    // ------------------------------------------------------------
    $display("Running: master1_all_ones");
    drive_master1(8'hFF, 8'hFF, 1'b1, 1'b1);
    wait_for_gnt1();
    @(posedge clk);
    check_outputs_match_master1(8'hFF, 8'hFF, 1'b1, 1'b1);
    check_exclusive_gnt1();
    release_master1();
    @(posedge clk);

    // All tests passed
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
  logic        we0_i, we1_i, we2_i;
  logic        req0, req1, req2;
  logic        gnt0, gnt1, gnt2;
  logic [7:0]  addr_o;
  logic [7:0]  data_o;
  logic        stb_o;
  logic        we_o;

  // DUT instantiation
  wishboneArb dut (
    .clk    (clk),
    .rst    (rst),
    .addr0_i(addr0_i),
    .data0_i(data0_i),
    .stb0_i (stb0_i),
    .we0_i  (we0_i),
    .req0   (req0),
    .gnt0   (gnt0),
    .addr1_i(addr1_i),
    .data1_i(data1_i),
    .stb1_i (stb1_i),
    .we1_i  (we1_i),
    .req1   (req1),
    .gnt1   (gnt1),
    .addr2_i(addr2_i),
    .data2_i(data2_i),
    .stb2_i (stb2_i),
    .we2_i  (we2_i),
    .req2   (req2),
    .gnt2   (gnt2),
    .addr_o (addr_o),
    .data_o (data_o),
    .stb_o  (stb_o),
    .we_o   (we_o)
  );

  // Clock generation: 10 time units period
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

  // Task to drive master2 signals and wait for grant
  // Returns when gnt2 is asserted
  task automatic drive_master2_and_wait_grant(
    input [7:0] addr,
    input [7:0] data,
    input       stb,
    input       we
  );
    addr2_i <= addr;
    data2_i <= data;
    stb2_i  <= stb;
    we2_i   <= we;
    req2    <= 1'b1;

    // Wait for gnt2 to be asserted
    while (!gnt2) begin
      @(posedge clk);
    end
  endtask

  // Task to release master2 request
  task automatic release_master2();
    req2    <= 1'b0;
    addr2_i <= 8'h00;
    data2_i <= 8'h00;
    stb2_i  <= 1'b0;
    we2_i   <= 1'b0;
    @(posedge clk);
  endtask

  // Task to check outputs against expected master2 values
  task automatic check_master2_outputs(
    input [7:0] exp_addr,
    input [7:0] exp_data,
    input       exp_stb,
    input       exp_we,
    input       exp_gnt2
  );
    // Check grant
    if (gnt2 !== exp_gnt2) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 mismatch. Expected %b, got %b",
             exp_gnt2, gnt2); end
    end

    // Check address
    if (addr_o !== exp_addr) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o mismatch. Expected 0x%h, got 0x%h",
             exp_addr, addr_o); end
    end

    // Check data
    if (data_o !== exp_data) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o mismatch. Expected 0x%h, got 0x%h",
             exp_data, data_o); end
    end

    // Check strobe
    if (stb_o !== exp_stb) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o mismatch. Expected %b, got %b",
             exp_stb, stb_o); end
    end

    // Check write enable
    if (we_o !== exp_we) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o mismatch. Expected %b, got %b",
             exp_we, we_o); end
    end
  endtask

  // Task to ensure no other master is granted
  task automatic check_no_other_grants();
    if (gnt0 !== 1'b0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt0 asserted when master2 should be granted"); end
    end
    if (gnt1 !== 1'b0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt1 asserted when master2 should be granted"); end
    end
  endtask

  // ============================================================
  // Test scenarios
  // ============================================================

  // Scenario: mux_selects_master2
  // Verify that when only master2 requests, it gets granted and
  // its address/data/stb/we are forwarded correctly.
  task automatic test_mux_selects_master2();
    $display("Running: mux_selects_master2");
    init_masters();

    // Drive master2 with known values
    drive_master2_and_wait_grant(8'hA5, 8'h5A, 1'b1, 1'b0);

    // Check outputs
    check_master2_outputs(8'hA5, 8'h5A, 1'b1, 1'b0, 1'b1);
    check_no_other_grants();

    // Release and verify grant deasserts
    release_master2();
    if (gnt2 !== 1'b0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 not deasserted after release"); end
    end

    $display("PASS: mux_selects_master2");
  endtask

  // Scenario: mux_selects_master2_with_strobe
  // Verify strobe signal is correctly forwarded with various values.
  task automatic test_mux_selects_master2_with_strobe();
    $display("Running: mux_selects_master2_with_strobe");
    init_masters();

    // Test with strobe high
    drive_master2_and_wait_grant(8'h11, 8'h22, 1'b1, 1'b0);
    check_master2_outputs(8'h11, 8'h22, 1'b1, 1'b0, 1'b1);
    check_no_other_grants();
    release_master2();

    // Test with strobe low
    drive_master2_and_wait_grant(8'h33, 8'h44, 1'b0, 1'b0);
    check_master2_outputs(8'h33, 8'h44, 1'b0, 1'b0, 1'b1);
    check_no_other_grants();
    release_master2();

    $display("PASS: mux_selects_master2_with_strobe");
  endtask

  // Scenario: mux_selects_master2_write
  // Verify write-enable signal is correctly forwarded.
  task automatic test_mux_selects_master2_write();
    $display("Running: mux_selects_master2_write");
    init_masters();

    // Test write transaction
    drive_master2_and_wait_grant(8'h55, 8'hAA, 1'b1, 1'b1);
    check_master2_outputs(8'h55, 8'hAA, 1'b1, 1'b1, 1'b1);
    check_no_other_grants();
    release_master2();

    // Test read transaction
    drive_master2_and_wait_grant(8'h77, 8'h88, 1'b1, 1'b0);
    check_master2_outputs(8'h77, 8'h88, 1'b1, 1'b0, 1'b1);
    check_no_other_grants();
    release_master2();

    $display("PASS: mux_selects_master2_write");
  endtask

  // Scenario: distinct_master_data
  // Verify that master2 data is distinct from other masters and
  // that changing master2 inputs during grant updates outputs.
  task automatic test_distinct_master_data();
    $display("Running: distinct_master_data");
    init_masters();

    // First, grant master2 with one set of values
    drive_master2_and_wait_grant(8'h12, 8'h34, 1'b1, 1'b0);
    check_master2_outputs(8'h12, 8'h34, 1'b1, 1'b0, 1'b1);
    check_no_other_grants();

    // While still granted, change master2 inputs
    addr2_i <= 8'hAB;
    data2_i <= 8'hCD;
    stb2_i  <= 1'b0;
    we2_i   <= 1'b1;
    @(posedge clk);

    // Outputs should reflect new values
    check_master2_outputs(8'hAB, 8'hCD, 1'b0, 1'b1, 1'b1);
    check_no_other_grants();

    // Change again
    addr2_i <= 8'hEF;
    data2_i <= 8'h01;
    stb2_i  <= 1'b1;
    we2_i   <= 1'b0;
    @(posedge clk);

    check_master2_outputs(8'hEF, 8'h01, 1'b1, 1'b0, 1'b1);
    check_no_other_grants();

    release_master2();

    $display("PASS: distinct_master_data");
  endtask

  // ============================================================
  // Main test sequence
  // ============================================================
  initial begin
    // Initialize
    clk = 1'b0;
    rst = 1'b0;
    init_masters();

    // Apply reset
    apply_reset();

    // Run all test scenarios
    test_mux_selects_master2();
    test_mux_selects_master2_with_strobe();
    test_mux_selects_master2_write();
    test_distinct_master_data();

    // All tests passed
    $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module wishbonearb_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_GRANT_MASTER0 u_REQ_GRANT_MASTER0();
    tb_REQ_GRANT_MASTER2 u_REQ_GRANT_MASTER2();
    tb_REQ_OUTPUT_MUX_MASTER1 u_REQ_OUTPUT_MUX_MASTER1();
    tb_REQ_OUTPUT_MUX_MASTER2 u_REQ_OUTPUT_MUX_MASTER2();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_GRANT_MASTER0.__req_done && u_REQ_GRANT_MASTER2.__req_done && u_REQ_OUTPUT_MUX_MASTER1.__req_done && u_REQ_OUTPUT_MUX_MASTER2.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
