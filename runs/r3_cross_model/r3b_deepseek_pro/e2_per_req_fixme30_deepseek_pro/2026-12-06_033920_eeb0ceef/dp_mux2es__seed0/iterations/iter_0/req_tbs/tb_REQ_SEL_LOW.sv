module tb_REQ_SEL_LOW;

  // Testbench parameters
  localparam SIZE = 8;  // Use 8-bit width for testing
  localparam CLK_PERIOD = 10;  // Not used, but kept for potential timing

  // DUT signals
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
      // Allow combinational logic to settle
      #1;
      if (dout !== expected) begin
        $fatal(1, "FAIL: [REQ_SEL_LOW] %s: Expected dout=0x%0h, Got dout=0x%0h",
               scenario, expected, dout);
      end
    end
  endtask

  // Task to apply stimulus and check
  task automatic test_sel_low(
    input string        scenario,
    input logic [SIZE-1:0] in0_val,
    input logic [SIZE-1:0] in1_val
  );
    begin
      // Apply inputs
      in0 = in0_val;
      in1 = in1_val;
      sel = 1'b0;

      // Check that dout equals in0
      check_output(scenario, in0_val);
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize signals to known state
    in0 = {SIZE{1'b0}};
    in1 = {SIZE{1'b0}};
    sel = 1'b0;
    #1;  // Allow initial propagation

    // Test 1: sel_low - basic test with zero data
    test_sel_low("sel_low_zero_data", {SIZE{1'b0}}, {SIZE{1'b0}});

    // Test 2: sel_low - basic test with all ones
    test_sel_low("sel_low_ones_data", {SIZE{1'b1}}, {SIZE{1'b1}});

    // Test 3: sel_low_distinct_data - in0 and in1 are different
    test_sel_low("sel_low_distinct_data_1", 8'hA5, 8'h5A);
    test_sel_low("sel_low_distinct_data_2", 8'hFF, 8'h00);
    test_sel_low("sel_low_distinct_data_3", 8'h00, 8'hFF);
    test_sel_low("sel_low_distinct_data_4", 8'h12, 8'h34);

    // Test 4: sel_low_same_data - in0 and in1 are identical
    test_sel_low("sel_low_same_data_1", 8'h55, 8'h55);
    test_sel_low("sel_low_same_data_2", 8'hAA, 8'hAA);
    test_sel_low("sel_low_same_data_3", 8'h00, 8'h00);
    test_sel_low("sel_low_same_data_4", 8'hFF, 8'hFF);

    // Test 5: sel_low with alternating bit patterns
    test_sel_low("sel_low_alt_pattern", 8'b10101010, 8'b01010101);

    // Test 6: sel_low with random-like values
    test_sel_low("sel_low_random_1", 8'h3C, 8'hC3);
    test_sel_low("sel_low_random_2", 8'h7E, 8'h81);

    // Test 7: Verify that changing in0 while sel=0 updates dout
    in0 = 8'hAB;
    in1 = 8'hCD;
    sel = 1'b0;
    check_output("sel_low_dynamic_in0_change", 8'hAB);

    // Test 8: Verify that changing in1 while sel=0 does NOT affect dout
    in0 = 8'hAB;
    in1 = 8'hEF;
    sel = 1'b0;
    check_output("sel_low_in1_change_no_effect", 8'hAB);

    // Test 9: Verify sel=0 with maximum and minimum values
    test_sel_low("sel_low_max_min", 8'hFF, 8'h00);
    test_sel_low("sel_low_min_max", 8'h00, 8'hFF);

    // Test 10: Verify sel=0 with walking ones pattern
    for (int i = 0; i < SIZE; i++) begin
      logic [SIZE-1:0] walking_one;
      walking_one = (1 << i);
      test_sel_low($sformatf("sel_low_walking_one_bit%0d", i), walking_one, ~walking_one);
    end

    // Test 11: Verify sel=0 with walking zeros pattern
    for (int i = 0; i < SIZE; i++) begin
      logic [SIZE-1:0] walking_zero;
      walking_zero = ~(1 << i);
      test_sel_low($sformatf("sel_low_walking_zero_bit%0d", i), walking_zero, ~walking_zero);
    end

    // All tests passed
    $display("PASS: [REQ_SEL_LOW]");
    $finish;
  end

endmodule
