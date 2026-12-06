`timescale 1ns/1ps

// ===== Requirement Group: REQ_SEL_HIGH =====
module tb_REQ_SEL_HIGH;
    reg __req_done = 1'b0;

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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] Scenario '%s': sel=1, in0=%h, in1=%h, expected dout=%h, got dout=%h",
             scenario_name, in0_val, in1_val, in1_val, dout); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_SEL_LOW =====
module tb_REQ_SEL_LOW;
    reg __req_done = 1'b0;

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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] %s: Expected dout=0x%h, got 0x%h",
             scenario, expected, dout); end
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
            sel = sel_val;
            in0 = in0_val;
            in1 = in1_val;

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
        // Initialize signals to known state
        sel = 1'b0;
        in0 = {SIZE{1'b0}};
        in1 = {SIZE{1'b0}};
        #1;

        $display("Starting REQ_DEFAULT_EQUAL_INPUTS tests...");

        // ------------------------------------------------------------
        // Scenario: default_sel_equal_inputs
        // When sel is in an undefined state (not 1'b0 or 1'b1),
        // and in0 == in1, dout should be assigned the value of in0.
        // We test with sel = 1'bx (unknown) and sel = 1'bz (high-impedance).
        // ------------------------------------------------------------

        // Test with sel = 1'bx, in0 == in1
        run_test("default_sel_x_equal_inputs",
                 1'bx,
                 8'hAA,
                 8'hAA,
                 8'hAA);

        // Test with sel = 1'bz, in0 == in1
        run_test("default_sel_z_equal_inputs",
                 1'bz,
                 8'h55,
                 8'h55,
                 8'h55);

        // Additional corner: sel = 1'bx, in0 == in1 with all zeros
        run_test("default_sel_x_equal_inputs_zeros",
                 1'bx,
                 8'h00,
                 8'h00,
                 8'h00);

        // Additional corner: sel = 1'bz, in0 == in1 with all ones
        run_test("default_sel_z_equal_inputs_ones",
                 1'bz,
                 8'hFF,
                 8'hFF,
                 8'hFF);

        // Additional corner: sel = 1'bx, in0 == in1 with alternating bits
        run_test("default_sel_x_equal_inputs_alt",
                 1'bx,
                 8'b10101010,
                 8'b10101010,
                 8'b10101010);

        // Additional corner: sel = 1'bz, in0 == in1 with alternating bits
        run_test("default_sel_z_equal_inputs_alt",
                 1'bz,
                 8'b01010101,
                 8'b01010101,
                 8'b01010101);

        // Verify that normal operation still works (sel=0 selects in0)
        run_test("normal_sel_0",
                 1'b0,
                 8'h12,
                 8'h34,
                 8'h12);

        // Verify that normal operation still works (sel=1 selects in1)
        run_test("normal_sel_1",
                 1'b1,
                 8'h12,
                 8'h34,
                 8'h34);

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
    localparam SIZE = 8;
    localparam TIMEOUT = 100;

    // DUT signals
    logic [SIZE-1:0] dout;
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic             sel;

    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );

    // Expected value tracking
    logic [SIZE-1:0] expected_dout;

    // Task to check output against expected value
    task automatic check_output(
        input string scenario_name,
        input logic [SIZE-1:0] expected
    );
        begin
            // Allow combinational logic to settle
            #1;
            if (dout !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Scenario '%s': Expected dout=%b, got dout=%b",
                       scenario_name, expected, dout); end
            end else begin
                $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS] Scenario '%s': dout=%b matches expected=%b",
                         scenario_name, dout, expected);
            end
        end
    endtask

    // Task to drive inputs and check default behavior with unequal inputs
    task automatic test_default_sel_unequal(
        input string scenario_name,
        input logic sel_val,
        input logic [SIZE-1:0] in0_val,
        input logic [SIZE-1:0] in1_val
    );
        begin
            // Ensure inputs are unequal
            if (in0_val === in1_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Test setup error: in0 and in1 must be unequal for scenario '%s'",
                       scenario_name); end
            end

            // Drive inputs
            in0 = in0_val;
            in1 = in1_val;
            sel = sel_val;

            // Expected output: all X's when sel is not 0 or 1 and inputs are unequal
            expected_dout = {SIZE{1'bx}};

            // Check output
            check_output(scenario_name, expected_dout);
        end
    endtask

    // Main test sequence
    initial begin
        $display("============================================================");
        $display("Starting testbench: tb_REQ_DEFAULT_UNEQUAL_INPUTS");
        $display("Target: REQ_DEFAULT_UNEQUAL_INPUTS");
        $display("============================================================");

        // Initialize signals to known state
        in0 = {SIZE{1'b0}};
        in1 = {SIZE{1'b0}};
        sel = 1'b0;
        #10;

        // ---------------------------------------------------------
        // Scenario 1: default_sel_unequal_inputs
        // sel driven to an undefined value (not 0 or 1) using X
        // ---------------------------------------------------------
        $display("--- Scenario: default_sel_unequal_inputs (sel = 1'bx) ---");
        test_default_sel_unequal("default_sel_unequal_inputs", 1'bx, 8'hAA, 8'h55);

        // ---------------------------------------------------------
        // Scenario 2: default_sel_x_unequal_inputs
        // Explicitly test sel = 1'bx with different unequal inputs
        // ---------------------------------------------------------
        $display("--- Scenario: default_sel_x_unequal_inputs (sel = 1'bx) ---");
        test_default_sel_unequal("default_sel_x_unequal_inputs", 1'bx, 8'hFF, 8'h00);

        // ---------------------------------------------------------
        // Scenario 3: default_sel_z_unequal_inputs
        // sel driven to high-impedance (Z) with unequal inputs
        // ---------------------------------------------------------
        $display("--- Scenario: default_sel_z_unequal_inputs (sel = 1'bz) ---");
        test_default_sel_unequal("default_sel_z_unequal_inputs", 1'bz, 8'h12, 8'h34);

        // Additional corner: sel = X with all bits of in0 and in1 different
        $display("--- Additional corner: sel = 1'bx, in0=8'hA5, in1=8'h5A ---");
        test_default_sel_unequal("corner_sel_x_diff_inputs", 1'bx, 8'hA5, 8'h5A);

        // Additional corner: sel = Z with maximum difference
        $display("--- Additional corner: sel = 1'bz, in0=8'h00, in1=8'hFF ---");
        test_default_sel_unequal("corner_sel_z_max_diff", 1'bz, 8'h00, 8'hFF);

        // Verify that normal operation still works (sel=0 and sel=1)
        // to ensure DUT is functional
        $display("--- Sanity check: Normal operation sel=0 ---");
        in0 = 8'h3C;
        in1 = 8'hC3;
        sel = 1'b0;
        expected_dout = in0;
        check_output("normal_sel_0", expected_dout);

        $display("--- Sanity check: Normal operation sel=1 ---");
        sel = 1'b1;
        expected_dout = in1;
        check_output("normal_sel_1", expected_dout);

        // All tests passed
        $display("============================================================");
        $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
        $display("============================================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #TIMEOUT;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Simulation timed out after %0d time units", TIMEOUT); end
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
