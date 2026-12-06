module tb_REQ_SEL_LOW;

  // Testbench parameters
  localparam SIZE = 8;  // Use 8-bit width for testing
  localparam CLK_PERIOD = 10;

  // DUT signals
  logic [SIZE-1:0] dout;
  logic [SIZE-1:0] in0;
  logic [SIZE-1:0] in1;
  logic sel;

  // DUT instantiation
  dp_mux2es #(.SIZE(SIZE)) dut (
    .dout(dout),
    .in0(in0),
    .in1(in1),
    .sel(sel)
  );

  // Task to check output with delay for combinational settling
  task automatic check_output(
    input [SIZE-1:0] expected,
    input string scenario
  );
    #1; // Allow combinational logic to settle
    if (dout !== expected) begin
      $fatal(1, "FAIL: [REQ_SEL_LOW] %s: Expected dout=0x%h, got 0x%h",
             scenario, expected, dout);
    end
  endtask

  // Task to apply stimulus and verify
  task automatic test_sel_low(
    input [SIZE-1:0] in0_val,
    input [SIZE-1:0] in1_val,
    input string scenario
  );
    // Apply inputs
    in0 = in0_val;
    in1 = in1_val;
    sel = 1'b0;
    #1; // Allow propagation

    // Check that dout equals in0 when sel=0
    check_output(in0_val, scenario);
  endtask

  // Main test sequence
  initial begin
    // Initialize signals to known values
    in0 = {SIZE{1'b0}};
    in1 = {SIZE{1'b0}};
    sel = 1'b0;
    #1;

    // Test 1: sel_low - basic test with sel=0
    test_sel_low(8'hA5, 8'h5A, "sel_low_basic");

    // Test 2: sel_low_distinct_data - in0 and in1 are different
    test_sel_low(8'hFF, 8'h00, "sel_low_distinct_data_1");
    test_sel_low(8'h00, 8'hFF, "sel_low_distinct_data_2");
    test_sel_low(8'h3C, 8'hC3, "sel_low_distinct_data_3");
    test_sel_low(8'h55, 8'hAA, "sel_low_distinct_data_4");

    // Test 3: sel_low_same_data - in0 and in1 are identical
    test_sel_low(8'h00, 8'h00, "sel_low_same_data_zeros");
    test_sel_low(8'hFF, 8'hFF, "sel_low_same_data_ones");
    test_sel_low(8'hA5, 8'hA5, "sel_low_same_data_pattern");

    // Additional corner cases
    // Test with all bits set
    test_sel_low({SIZE{1'b1}}, {SIZE{1'b0}}, "sel_low_all_ones_vs_zeros");

    // Test with alternating bit patterns
    test_sel_low(8'hAA, 8'h55, "sel_low_alternating_pattern");

    // Test with maximum and minimum values
    test_sel_low(8'hFF, 8'h01, "sel_low_max_vs_min");

    // Verify that changing in0 while sel=0 updates dout
    in0 = 8'h12;
    in1 = 8'h34;
    sel = 1'b0;
    #1;
    check_output(8'h12, "sel_low_dynamic_in0_change");

    // Verify that changing in1 while sel=0 does NOT affect dout
    in0 = 8'h56;
    in1 = 8'h78;
    sel = 1'b0;
    #1;
    check_output(8'h56, "sel_low_in1_change_no_effect");

    // Verify that toggling sel from 1 to 0 correctly selects in0
    in0 = 8'h9A;
    in1 = 8'hBC;
    sel = 1'b1;
    #1;
    sel = 1'b0;
    #1;
    check_output(8'h9A, "sel_low_toggle_from_high");

    // Verify that toggling sel from 0 to 1 and back to 0 works
    in0 = 8'hDE;
    in1 = 8'hF0;
    sel = 1'b0;
    #1;
    check_output(8'hDE, "sel_low_initial");
    sel = 1'b1;
    #1;
    sel = 1'b0;
    #1;
    check_output(8'hDE, "sel_low_toggle_back");

    // All tests passed
    $display("PASS: [REQ_SEL_LOW]");
    $finish;
  end

endmodule
