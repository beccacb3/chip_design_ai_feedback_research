module tb_REQ_SEL_HIGH;

  // Testbench parameters
  localparam SIZE = 8;  // Use 8-bit width for testing
  localparam CLK_PERIOD = 10;  // Not used, purely combinational DUT

  // DUT interface signals
  logic [SIZE-1:0] in0;
  logic [SIZE-1:0] in1;
  logic            sel;
  wire  [SIZE-1:0] dout;

  // Instantiate DUT
  dp_mux2es #(.SIZE(SIZE)) dut (
    .dout(dout),
    .in0(in0),
    .in1(in1),
    .sel(sel)
  );

  // Task to check output with expected value
  task automatic check_output(
    input string        scenario,
    input logic [SIZE-1:0] expected
  );
    begin
      // Allow combinational propagation
      #1;
      if (dout !== expected) begin
        $fatal(1, "FAIL: [REQ_SEL_HIGH] %s: dout=0x%h, expected=0x%h",
               scenario, dout, expected);
      end
    end
  endtask

  // Task to apply stimulus and check
  task automatic test_sel_high(
    input string        scenario,
    input logic [SIZE-1:0] in0_val,
    input logic [SIZE-1:0] in1_val
  );
    begin
      // Apply inputs
      in0 = in0_val;
      in1 = in1_val;
      sel = 1'b1;
      #1;  // Allow propagation

      // Check that dout equals in1
      check_output(scenario, in1_val);
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize inputs to known values
    in0 = {SIZE{1'b0}};
    in1 = {SIZE{1'b0}};
    sel = 1'b0;
    #1;

    // ------------------------------------------------------------
    // Scenario: sel_high
    // Description: Basic test with sel=1, verify dout = in1
    // ------------------------------------------------------------
    test_sel_high("sel_high", 8'h00, 8'hFF);

    // ------------------------------------------------------------
    // Scenario: sel_high_distinct_data
    // Description: Test with distinct in0 and in1 values, sel=1
    // ------------------------------------------------------------
    test_sel_high("sel_high_distinct_data", 8'hAA, 8'h55);
    test_sel_high("sel_high_distinct_data_2", 8'h12, 8'h34);
    test_sel_high("sel_high_distinct_data_3", 8'h00, 8'h01);
    test_sel_high("sel_high_distinct_data_4", 8'hFF, 8'h00);

    // ------------------------------------------------------------
    // Scenario: sel_high_same_data
    // Description: Test with identical in0 and in1 values, sel=1
    // ------------------------------------------------------------
    test_sel_high("sel_high_same_data", 8'hFF, 8'hFF);
    test_sel_high("sel_high_same_data_2", 8'h00, 8'h00);
    test_sel_high("sel_high_same_data_3", 8'hA5, 8'hA5);

    // Additional corner case: toggle sel while keeping inputs constant
    // Verify that dout tracks in1 when sel=1
    in0 = 8'hDE;
    in1 = 8'hAD;
    sel = 1'b0;
    #1;
    sel = 1'b1;
    #1;
    check_output("sel_toggle_to_high", 8'hAD);

    // Verify that changing in1 while sel=1 updates dout
    in0 = 8'h11;
    in1 = 8'h22;
    sel = 1'b1;
    #1;
    check_output("in1_change_1", 8'h22);
    in1 = 8'h33;
    #1;
    check_output("in1_change_2", 8'h33);

    // Verify that changing in0 while sel=1 does NOT affect dout
    in0 = 8'h44;
    in1 = 8'h55;
    sel = 1'b1;
    #1;
    check_output("in0_change_no_effect_1", 8'h55);
    in0 = 8'h66;
    #1;
    check_output("in0_change_no_effect_2", 8'h55);

    // All tests passed
    $display("PASS: [REQ_SEL_HIGH]");
    $finish;
  end

endmodule
