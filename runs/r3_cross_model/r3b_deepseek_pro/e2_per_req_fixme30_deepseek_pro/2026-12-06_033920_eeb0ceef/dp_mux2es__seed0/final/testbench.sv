`timescale 1ns/1ps

// ===== Requirement Group: REQ_SEL_HIGH =====
module tb_REQ_SEL_HIGH;
    reg __req_done = 1'b0;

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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] %s: dout=0x%h, expected=0x%h",
               scenario, dout, expected); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_SEL_LOW =====
module tb_REQ_SEL_LOW;
    reg __req_done = 1'b0;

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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] %s: Expected dout=0x%0h, Got dout=0x%0h",
               scenario, expected, dout); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_DEFAULT_EQUAL_INPUTS =====
module tb_REQ_DEFAULT_EQUAL_INPUTS;
    reg __req_done = 1'b0;

    // Testbench parameters
    localparam SIZE = 8;  // Use 8-bit width for testing
    localparam TIMEOUT = 100;

    // DUT signals
    logic [SIZE-1:0] dout;
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic            sel;

    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );

    // Task to check output with timeout
    task automatic check_output(
        input string        scenario,
        input logic [SIZE-1:0] expected,
        input logic [SIZE-1:0] actual
    );
        begin
            if (actual !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %s: Expected dout=0x%h, got 0x%h",
                       scenario, expected, actual); end
            end
        end
    endtask

    // Task to run a test scenario
    task automatic run_test(
        input string        scenario,
        input logic         sel_val,
        input logic [SIZE-1:0] in0_val,
        input logic [SIZE-1:0] in1_val,
        input logic [SIZE-1:0] expected_val
    );
        begin
            // Drive inputs
            in0 = in0_val;
            in1 = in1_val;
            sel = sel_val;

            // Wait for combinational logic to settle
            #1;

            // Check output
            check_output(scenario, expected_val, dout);

            // Small delay before next test
            #1;
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals to known values
        in0 = {SIZE{1'b0}};
        in1 = {SIZE{1'b0}};
        sel = 1'b0;
        #1;

        $display("Starting REQ_DEFAULT_EQUAL_INPUTS tests...");

        // Test 1: default_sel_equal_inputs
        // sel = 1'bx (undefined), in0 == in1
        // Expected: dout = in0 (which equals in1)
        begin
            logic [SIZE-1:0] test_val;
            test_val = 8'hA5;
            run_test("default_sel_equal_inputs", 1'bx, test_val, test_val, test_val);
        end

        // Test 2: default_sel_x_equal_inputs
        // sel = 1'bx (explicitly X), in0 == in1, different value
        begin
            logic [SIZE-1:0] test_val;
            test_val = 8'h5A;
            run_test("default_sel_x_equal_inputs", 1'bx, test_val, test_val, test_val);
        end

        // Test 3: default_sel_z_equal_inputs
        // sel = 1'bz (high impedance), in0 == in1
        // Expected: dout = in0 (which equals in1)
        begin
            logic [SIZE-1:0] test_val;
            test_val = 8'hFF;
            run_test("default_sel_z_equal_inputs", 1'bz, test_val, test_val, test_val);
        end

        // Additional edge case: all zeros with sel = X
        begin
            logic [SIZE-1:0] test_val;
            test_val = {SIZE{1'b0}};
            run_test("default_sel_x_equal_inputs_zero", 1'bx, test_val, test_val, test_val);
        end

        // Additional edge case: all ones with sel = Z
        begin
            logic [SIZE-1:0] test_val;
            test_val = {SIZE{1'b1}};
            run_test("default_sel_z_equal_inputs_ones", 1'bz, test_val, test_val, test_val);
        end

        $display("PASS: [REQ_DEFAULT_EQUAL_INPUTS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #TIMEOUT;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_DEFAULT_UNEQUAL_INPUTS =====
module tb_REQ_DEFAULT_UNEQUAL_INPUTS;
    reg __req_done = 1'b0;

    // Testbench parameters
    localparam SIZE = 8;  // Use 8-bit width for testing
    localparam TIMEOUT = 100;

    // DUT signals
    logic [SIZE-1:0] dout;
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic            sel;

    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );

    // Task to check output is all X's
    task automatic check_all_xs(
        input string scenario_name
    );
        integer i;
        logic all_xs;
        begin
            all_xs = 1'b1;
            for (i = 0; i < SIZE; i = i + 1) begin
                if (dout[i] !== 1'bx) begin
                    all_xs = 1'b0;
                end
            end
            if (!all_xs) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] %s: Expected all X's (%0d bits), got %b",
                       scenario_name, SIZE, dout); end
            end
        end
    endtask

    // Task to drive inputs and wait for combinational settling
    task automatic drive_and_check(
        input string scenario_name,
        input logic sel_val,
        input logic [SIZE-1:0] in0_val,
        input logic [SIZE-1:0] in1_val
    );
        begin
            // Drive inputs
            sel = sel_val;
            in0 = in0_val;
            in1 = in1_val;

            // Allow combinational logic to settle
            #1;

            // Check output
            check_all_xs(scenario_name);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize inputs to known values
        sel = 1'b0;
        in0 = {SIZE{1'b0}};
        in1 = {SIZE{1'b0}};
        #1;

        // ------------------------------------------------------------
        // Scenario: default_sel_unequal_inputs
        // sel driven to an unknown value (1'bx) with unequal inputs
        // ------------------------------------------------------------
        $display("Running: default_sel_unequal_inputs");
        drive_and_check("default_sel_unequal_inputs", 1'bx, 8'hAA, 8'h55);

        // ------------------------------------------------------------
        // Scenario: default_sel_x_unequal_inputs
        // Explicitly test sel = 1'bx with different unequal inputs
        // ------------------------------------------------------------
        $display("Running: default_sel_x_unequal_inputs");
        drive_and_check("default_sel_x_unequal_inputs", 1'bx, 8'hFF, 8'h00);

        // ------------------------------------------------------------
        // Scenario: default_sel_z_unequal_inputs
        // sel driven to high-impedance (1'bz) with unequal inputs
        // ------------------------------------------------------------
        $display("Running: default_sel_z_unequal_inputs");
        drive_and_check("default_sel_z_unequal_inputs", 1'bz, 8'h12, 8'h34);

        // Additional corner: sel = 1'bx with inputs differing in only one bit
        $display("Running: default_sel_x_unequal_inputs (one bit diff)");
        drive_and_check("default_sel_x_unequal_inputs_one_bit_diff", 1'bx, 8'h80, 8'h00);

        // Additional corner: sel = 1'bz with maximum width unequal inputs
        $display("Running: default_sel_z_unequal_inputs (max diff)");
        drive_and_check("default_sel_z_unequal_inputs_max_diff", 1'bz, {SIZE{1'b1}}, {SIZE{1'b0}});

        // All checks passed
        $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #TIMEOUT;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Simulation timed out"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module dp_mux2es_combined_tb;
    tb_REQ_SEL_HIGH u_REQ_SEL_HIGH();
    tb_REQ_SEL_LOW u_REQ_SEL_LOW();
    tb_REQ_DEFAULT_EQUAL_INPUTS u_REQ_DEFAULT_EQUAL_INPUTS();
    tb_REQ_DEFAULT_UNEQUAL_INPUTS u_REQ_DEFAULT_UNEQUAL_INPUTS();

    initial begin
        wait (u_REQ_SEL_HIGH.__req_done && u_REQ_SEL_LOW.__req_done && u_REQ_DEFAULT_EQUAL_INPUTS.__req_done && u_REQ_DEFAULT_UNEQUAL_INPUTS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
