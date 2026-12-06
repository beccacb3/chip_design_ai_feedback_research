module tb_REQ_SEL_HIGH;

  // ---------------------------------------------------------------------------
  // Testbench-local parameters
  // ---------------------------------------------------------------------------
  localparam int SIZE = 8;                // Data width for this testbench
  localparam int SETTLE_TIME = 10;        // Time units to wait for combinational settling

  // ---------------------------------------------------------------------------
  // DUT interface signals
  // ---------------------------------------------------------------------------
  logic [SIZE-1:0] in0;
  logic [SIZE-1:0] in1;
  logic            sel;
  wire  [SIZE-1:0] dout;

  // ---------------------------------------------------------------------------
  // DUT instantiation
  // ---------------------------------------------------------------------------
  dp_mux2es #(
    .SIZE(SIZE)
  ) u_dut (
    .dout(dout),
    .in0 (in0),
    .in1 (in1),
    .sel (sel)
  );

  // ---------------------------------------------------------------------------
  // Helper task: apply stimulus and check output after settling
  // ---------------------------------------------------------------------------
  task automatic check_sel_high(
    input string        scenario_name,
    input logic [SIZE-1:0] in0_val,
    input logic [SIZE-1:0] in1_val
  );
    // Drive inputs
    in0 = in0_val;
    in1 = in1_val;
    sel = 1'b1;                         // sel high is the condition under test

    // Wait for combinational logic to settle
    #(SETTLE_TIME);

    // Check that dout equals in1
    if (dout !== in1_val) begin
      $fatal(1, "FAIL: [REQ_SEL_HIGH] Scenario '%s': sel=1, in0=%h, in1=%h, expected dout=%h, got dout=%h",
             scenario_name, in0_val, in1_val, in1_val, dout);
    end
  endtask

  // ---------------------------------------------------------------------------
  // Main test sequence
  // ---------------------------------------------------------------------------
  initial begin
    // Initialize inputs to known values before first test
    in0 = {SIZE{1'b0}};
    in1 = {SIZE{1'b0}};
    sel = 1'b0;
    #(SETTLE_TIME);

    // -------------------------------------------------------------------------
    // Scenario: sel_high
    // Description: Basic check that when sel is high, dout equals in1.
    // Use simple, easily recognizable values.
    // -------------------------------------------------------------------------
    check_sel_high("sel_high", 8'h00, 8'hFF);

    // -------------------------------------------------------------------------
    // Scenario: sel_high_distinct_data
    // Description: in0 and in1 are different; verify dout follows in1.
    // Use multiple distinct patterns to increase confidence.
    // -------------------------------------------------------------------------
    check_sel_high("sel_high_distinct_data_1", 8'hA5, 8'h5A);
    check_sel_high("sel_high_distinct_data_2", 8'h00, 8'h01);
    check_sel_high("sel_high_distinct_data_3", 8'hFF, 8'h00);
    check_sel_high("sel_high_distinct_data_4", 8'h33, 8'hCC);
    check_sel_high("sel_high_distinct_data_5", 8'h55, 8'hAA);

    // -------------------------------------------------------------------------
    // Scenario: sel_high_same_data
    // Description: in0 and in1 are identical; verify dout still equals in1
    // (which is the same as in0). This ensures the selection logic does not
    // produce unexpected results when both inputs match.
    // -------------------------------------------------------------------------
    check_sel_high("sel_high_same_data_1", 8'h00, 8'h00);
    check_sel_high("sel_high_same_data_2", 8'hFF, 8'hFF);
    check_sel_high("sel_high_same_data_3", 8'hA5, 8'hA5);
    check_sel_high("sel_high_same_data_4", 8'h7E, 8'h7E);

    // -------------------------------------------------------------------------
    // All checks passed
    // -------------------------------------------------------------------------
    $display("PASS: [REQ_SEL_HIGH]");
    $finish;
  end

endmodule
