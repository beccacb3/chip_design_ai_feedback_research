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

  // Task to check output with expected value
  task automatic check_output(
    input string scenario,
    input [SIZE-1:0] expected
  );
    begin
      #1; // Small delay for combinational settling
      if (dout !== expected) begin
        $fatal(1, "FAIL: [REQ_SEL_LOW] %s: Expected dout=0x%h, Got dout=0x%h",
               scenario, expected, dout);
      end
    end
  endtask

  // Task to apply stimulus and check
  task automatic test_sel_low(
    input string scenario,
    input [SIZE-1:0] in0_val,
    input [SIZE-1:0] in1_val
  );
    begin
      // Apply inputs
      in0 = in0_val;
      in1 = in1_val;
      sel = 1'b0;
      #1; // Allow combinational logic to settle

      // Check that dout equals in0 when sel is low
      check_output(scenario, in0_val);
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize signals to known values
    in0 = {SIZE{1'b0}};
    in1 = {SIZE{1'b0}};
    sel = 1'b0;
    #1;

    // Test 1: sel_low - Basic test with sel=0
    test_sel_low("sel_low", 8'hA5, 8'h5A);

    // Test 2: sel_low_distinct_data - Test with distinct input values
    test_sel_low("sel_low_distinct_data", 8'hFF, 8'h00);

    // Test 3: sel_low_same_data - Test with identical input values
    test_sel_low("sel_low_same_data", 8'h3C, 8'h3C);

    // Additional corner cases for thorough verification

    // Test 4: All zeros on in0, all ones on in1
    test_sel_low("sel_low_zeros_vs_ones", 8'h00, 8'hFF);

    // Test 5: All ones on in0, all zeros on in1
    test_sel_low("sel_low_ones_vs_zeros", 8'hFF, 8'h00);

    // Test 6: Alternating bit patterns
    test_sel_low("sel_low_alternating", 8'hAA, 8'h55);

    // Test 7: Maximum value on in0, minimum on in1
    test_sel_low("sel_low_max_vs_min", 8'hFF, 8'h00);

    // Test 8: Random pattern
    test_sel_low("sel_low_random", 8'h6B, 8'h94);

    // Test 9: Verify that changing in0 while sel=0 updates output
    in0 = 8'h12;
    in1 = 8'h34;
    sel = 1'b0;
    #1;
    check_output("sel_low_dynamic_in0_change", 8'h12);

    // Test 10: Verify that changing in1 while sel=0 does NOT affect output
    in0 = 8'h56;
    in1 = 8'h78;
    sel = 1'b0;
    #1;
    check_output("sel_low_in1_should_not_affect", 8'h56);

    // Test 11: Toggle sel from 1 to 0 and verify correct selection
    in0 = 8'hAB;
    in1 = 8'hCD;
    sel = 1'b1;
    #1;
    sel = 1'b0;
    #1;
    check_output("sel_low_after_toggle_from_high", 8'hAB);

    // Test 12: Verify with all bits of in0 set to 1
    test_sel_low("sel_low_all_ones_in0", 8'hFF, 8'h00);

    // Test 13: Verify with all bits of in0 set to 0
    test_sel_low("sel_low_all_zeros_in0", 8'h00, 8'hFF);

    // All tests passed
    $display("PASS: [REQ_SEL_LOW]");
    $finish;
  end

endmodule
