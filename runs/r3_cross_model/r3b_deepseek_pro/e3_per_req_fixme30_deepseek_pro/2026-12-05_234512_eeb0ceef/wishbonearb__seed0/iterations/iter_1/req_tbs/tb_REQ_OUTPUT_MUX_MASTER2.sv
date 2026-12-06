module tb_REQ_OUTPUT_MUX_MASTER2;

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

  // Task to release master2 request and wait for grant to deassert
  task automatic release_master2();
    req2    <= 1'b0;
    addr2_i <= 8'h00;
    data2_i <= 8'h00;
    stb2_i  <= 1'b0;
    we2_i   <= 1'b0;
    // Wait for the arbiter to sample the deasserted request and
    // transition out of the grant state, deasserting gnt2.
    while (gnt2) begin
      @(posedge clk);
    end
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
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 mismatch. Expected %b, got %b",
             exp_gnt2, gnt2);
    end

    // Check address
    if (addr_o !== exp_addr) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o mismatch. Expected 0x%h, got 0x%h",
             exp_addr, addr_o);
    end

    // Check data
    if (data_o !== exp_data) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o mismatch. Expected 0x%h, got 0x%h",
             exp_data, data_o);
    end

    // Check strobe
    if (stb_o !== exp_stb) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o mismatch. Expected %b, got %b",
             exp_stb, stb_o);
    end

    // Check write enable
    if (we_o !== exp_we) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o mismatch. Expected %b, got %b",
             exp_we, we_o);
    end
  endtask

  // Task to ensure no other master is granted
  task automatic check_no_other_grants();
    if (gnt0 !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt0 asserted when master2 should be granted");
    end
    if (gnt1 !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt1 asserted when master2 should be granted");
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
    // gnt2 is already checked to be 0 by release_master2's while loop
    // but we add an explicit check for safety
    if (gnt2 !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 not deasserted after release");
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
    $finish;
  end

endmodule
