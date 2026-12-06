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
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Timeout waiting for gnt1 assertion");
    end
  endtask

  // Task: wait for gnt0 to be asserted (with timeout)
  task automatic wait_for_gnt0();
    int timeout = 100;
    while (gnt0 !== 1'b1 && timeout > 0) begin
      @(posedge clk);
      timeout--;
    end
    if (timeout == 0) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] Timeout waiting for gnt0 assertion");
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
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] addr_o mismatch. Expected: %h, Got: %h", exp_addr, addr_o);
    end
    if (data_o !== exp_data) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] data_o mismatch. Expected: %h, Got: %h", exp_data, data_o);
    end
    if (stb_o !== exp_stb) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] stb_o mismatch. Expected: %b, Got: %b", exp_stb, stb_o);
    end
    if (we_o !== exp_we) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] we_o mismatch. Expected: %b, Got: %b", exp_we, we_o);
    end
  endtask

  // Task: check that gnt1 is the only grant asserted
  task automatic check_exclusive_gnt1();
    if (gnt0 !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt0 asserted when only gnt1 should be");
    end
    if (gnt2 !== 1'b0) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt2 asserted when only gnt1 should be");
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

    // Release master1, then master0 should eventually get grant
    // The arbiter uses a cyclic state machine: after leaving GNT_1,
    // it transitions to REQ_2, then REQ_0 before granting master0.
    // Use a timeout-based wait to handle this cyclic behavior.
    release_master1();
    wait_for_gnt0();
    // Now master0 should be granted
    if (gnt0 !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] gnt0 not asserted after master1 release");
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
    $finish;
  end

endmodule
