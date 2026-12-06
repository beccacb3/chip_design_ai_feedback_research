`timescale 1ns/1ps

// ===== Requirement Group: REQ_SEL_HIGH =====
module tb_REQ_SEL_HIGH;
    reg __req_done = 1'b0;

    // Testbench parameters
    localparam SIZE = 8;  // Use 8-bit width for comprehensive testing
    localparam CLK_PERIOD = 10;  // Not used for combinational DUT, but kept for structure

    // DUT signals
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic            sel;
    wire  [SIZE-1:0] dout;

    // Expected value tracking
    logic [SIZE-1:0] expected_dout;

    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );

    // Task to apply stimulus and check output
    task automatic check_sel_high(
        input [SIZE-1:0] in0_val,
        input [SIZE-1:0] in1_val,
        input string      scenario_name
    );
        begin
            // Apply stimulus
            in0 = in0_val;
            in1 = in1_val;
            sel = 1'b1;  // sel is high

            // Allow combinational logic to settle
            #1;

            // Expected output: when sel is high, dout should be in1
            expected_dout = in1_val;

            // Check output
            if (dout !== expected_dout) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_HIGH] Scenario '%s': sel=1, in0=%h, in1=%h, expected dout=%h, got dout=%h",
                       scenario_name, in0_val, in1_val, expected_dout, dout); end
            end else begin
                $display("PASS: [REQ_SEL_HIGH] Scenario '%s': sel=1, in0=%h, in1=%h, dout=%h",
                         scenario_name, in0_val, in1_val, dout);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals to known values
        in0 = {SIZE{1'b0}};
        in1 = {SIZE{1'b0}};
        sel = 1'b0;
        #1;

        $display("==============================================");
        $display("Starting REQ_SEL_HIGH tests (SIZE=%0d)", SIZE);
        $display("==============================================");

        // ------------------------------------------------------------
        // Scenario: sel_high (basic test with simple values)
        // ------------------------------------------------------------
        check_sel_high(8'h00, 8'hFF, "sel_high_basic");

        // ------------------------------------------------------------
        // Scenario: sel_high_distinct_data (in0 and in1 are different)
        // ------------------------------------------------------------
        // Test with various distinct patterns
        check_sel_high(8'hAA, 8'h55, "sel_high_distinct_AA_55");
        check_sel_high(8'h00, 8'h01, "sel_high_distinct_00_01");
        check_sel_high(8'hFF, 8'h00, "sel_high_distinct_FF_00");
        check_sel_high(8'h12, 8'h34, "sel_high_distinct_12_34");
        check_sel_high(8'h7F, 8'h80, "sel_high_distinct_7F_80");

        // Test with walking ones pattern
        for (int i = 0; i < SIZE; i++) begin
            logic [SIZE-1:0] pattern0;
            logic [SIZE-1:0] pattern1;
            pattern0 = (1 << i);
            pattern1 = ~pattern0;
            check_sel_high(pattern0, pattern1, $sformatf("sel_high_distinct_walking_ones_bit%0d", i));
        end

        // Test with random-like patterns
        check_sel_high(8'h5A, 8'hA5, "sel_high_distinct_5A_A5");
        check_sel_high(8'h3C, 8'hC3, "sel_high_distinct_3C_C3");
        check_sel_high(8'h0F, 8'hF0, "sel_high_distinct_0F_F0");

        // ------------------------------------------------------------
        // Scenario: sel_high_same_data (in0 and in1 are identical)
        // ------------------------------------------------------------
        check_sel_high(8'h00, 8'h00, "sel_high_same_00");
        check_sel_high(8'hFF, 8'hFF, "sel_high_same_FF");
        check_sel_high(8'hAA, 8'hAA, "sel_high_same_AA");
        check_sel_high(8'h55, 8'h55, "sel_high_same_55");
        check_sel_high(8'h7F, 8'h7F, "sel_high_same_7F");
        check_sel_high(8'h80, 8'h80, "sel_high_same_80");

        // Test with all possible same values for a few bits (exhaustive for small patterns)
        for (int i = 0; i < 256; i++) begin
            logic [SIZE-1:0] same_val;
            same_val = i[SIZE-1:0];
            check_sel_high(same_val, same_val, $sformatf("sel_high_same_exhaustive_%02X", i));
        end

        // ------------------------------------------------------------
        // Additional corner cases
        // ------------------------------------------------------------
        // Test with maximum and minimum values
        check_sel_high(8'h00, 8'hFF, "sel_high_corner_min_max");
        check_sel_high(8'hFF, 8'h00, "sel_high_corner_max_min");

        // Test with alternating bit patterns
        check_sel_high(8'b10101010, 8'b01010101, "sel_high_alternating_bits");

        // Test with all ones and all zeros
        check_sel_high({SIZE{1'b1}}, {SIZE{1'b0}}, "sel_high_all_ones_vs_zeros");
        check_sel_high({SIZE{1'b0}}, {SIZE{1'b1}}, "sel_high_all_zeros_vs_ones");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("==============================================");
        $display("PASS: [REQ_SEL_HIGH]");
        $display("==============================================");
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

  // Task to check output with expected value
  task automatic check_output(
    input string scenario,
    input [SIZE-1:0] expected
  );
    begin
      #1; // Small delay for combinational settling
      if (dout !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SEL_LOW] %s: Expected dout=0x%h, Got dout=0x%h",
               scenario, expected, dout); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_DEFAULT_EQUAL_INPUTS =====
module tb_REQ_DEFAULT_EQUAL_INPUTS;
    reg __req_done = 1'b0;

    // Testbench parameters
    localparam SIZE = 8;  // Use 8-bit width for testing
    localparam CLK_PERIOD = 10;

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

    // Test control
    integer test_num;
    integer errors;

    // Task to check output with expected value
    task automatic check_output(
        input string        scenario,
        input logic [SIZE-1:0] expected,
        input logic [SIZE-1:0] actual
    );
        if (actual !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] Scenario '%s': Expected dout=0x%h, got 0x%h",
                   scenario, expected, actual); end
        end
    endtask

    // Task to apply stimulus and check
    task automatic test_default_sel(
        input string        scenario,
        input logic         sel_val,
        input logic [SIZE-1:0] in0_val,
        input logic [SIZE-1:0] in1_val,
        input logic [SIZE-1:0] expected_val
    );
        // Apply inputs
        in0 = in0_val;
        in1 = in1_val;
        sel = sel_val;

        // Allow combinational logic to settle
        #1;

        // Check output
        check_output(scenario, expected_val, dout);

        // Small delay before next test
        #1;
    endtask

    // Main test sequence
    initial begin
        errors = 0;

        $display("==============================================");
        $display("Starting REQ_DEFAULT_EQUAL_INPUTS tests");
        $display("==============================================");

        // Initialize inputs to known state
        in0 = {SIZE{1'b0}};
        in1 = {SIZE{1'b0}};
        sel = 1'b0;
        #1;

        // ------------------------------------------------------------
        // Scenario: default_sel_equal_inputs
        // When sel is in an undefined state (not 1'b0 or 1'b1),
        // and in0 == in1, dout should be assigned the value of in0.
        // ------------------------------------------------------------
        $display("Test: default_sel_equal_inputs");

        // Test with sel = 1'bx (unknown), in0 == in1
        test_default_sel("default_sel_x_equal_inputs_a",
                         1'bx,
                         8'hAA,
                         8'hAA,
                         8'hAA);

        // Test with sel = 1'bz (high-impedance), in0 == in1
        test_default_sel("default_sel_z_equal_inputs_a",
                         1'bz,
                         8'h55,
                         8'h55,
                         8'h55);

        // Test with sel = 1'bx, in0 == in1 (all zeros)
        test_default_sel("default_sel_x_equal_inputs_b",
                         1'bx,
                         8'h00,
                         8'h00,
                         8'h00);

        // Test with sel = 1'bz, in0 == in1 (all ones)
        test_default_sel("default_sel_z_equal_inputs_b",
                         1'bz,
                         8'hFF,
                         8'hFF,
                         8'hFF);

        // Test with sel = 1'bx, in0 == in1 (alternating pattern)
        test_default_sel("default_sel_x_equal_inputs_c",
                         1'bx,
                         8'b10101010,
                         8'b10101010,
                         8'b10101010);

        // Test with sel = 1'bz, in0 == in1 (alternating pattern)
        test_default_sel("default_sel_z_equal_inputs_c",
                         1'bz,
                         8'b01010101,
                         8'b01010101,
                         8'b01010101);

        // ------------------------------------------------------------
        // Additional verification: Normal operation still works
        // ------------------------------------------------------------
        $display("Test: Normal operation verification");

        // sel = 0, in0 != in1 -> dout = in0
        test_default_sel("normal_sel0",
                         1'b0,
                         8'h12,
                         8'h34,
                         8'h12);

        // sel = 1, in0 != in1 -> dout = in1
        test_default_sel("normal_sel1",
                         1'b1,
                         8'h12,
                         8'h34,
                         8'h34);

        // sel = 0, in0 == in1 -> dout = in0
        test_default_sel("normal_sel0_equal",
                         1'b0,
                         8'hAB,
                         8'hAB,
                         8'hAB);

        // sel = 1, in0 == in1 -> dout = in1
        test_default_sel("normal_sel1_equal",
                         1'b1,
                         8'hCD,
                         8'hCD,
                         8'hCD);

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("==============================================");
        $display("PASS: [REQ_DEFAULT_EQUAL_INPUTS]");
        $display("==============================================");
        begin __req_done = 1'b1; wait (!__req_done); end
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

    // Expected value tracking
    logic [SIZE-1:0] expected_dout;

    // Task to check output with timeout
    task automatic check_output(input string scenario);
        integer i;
        begin
            // Allow combinational logic to settle
            #1;

            // Check each bit of dout against expected
            for (i = 0; i < SIZE; i++) begin
                if (dout[i] !== expected_dout[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] %s: dout[%0d] = %b, expected %b (full dout=%b, expected=%b)",
                           scenario, i, dout[i], expected_dout[i], dout, expected_dout); end
                end
            end

            $display("CHECK PASSED: %s - dout = %b (all bits are x)", scenario, dout);
        end
    endtask

    // Task to drive inputs and verify
    task automatic test_default_sel(input string scenario, input logic sel_val,
                                    input logic [SIZE-1:0] in0_val,
                                    input logic [SIZE-1:0] in1_val);
        begin
            // Drive inputs
            in0 = in0_val;
            in1 = in1_val;
            sel = sel_val;

            // Expected output: all x's when sel is not 0 or 1 and inputs are unequal
            expected_dout = {SIZE{1'bx}};

            // Check output
            check_output(scenario);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals to known state
        in0 = {SIZE{1'b0}};
        in1 = {SIZE{1'b0}};
        sel = 1'b0;
        expected_dout = {SIZE{1'b0}};
        #1;

        $display("==============================================");
        $display("Starting REQ_DEFAULT_UNEQUAL_INPUTS tests");
        $display("==============================================");

        // Test 1: default_sel_unequal_inputs
        // sel driven to an undefined value (not 0 or 1) using force or by
        // driving an x value. In simulation, we can assign 1'bx to sel.
        // in0 and in1 are unequal.
        $display("\nTest 1: default_sel_unequal_inputs (sel = 1'bx, in0 != in1)");
        test_default_sel("default_sel_unequal_inputs", 1'bx,
                         8'b10101010, 8'b01010101);

        // Test 2: default_sel_x_unequal_inputs
        // Explicitly test with sel = 1'bx (same as above but with different data)
        $display("\nTest 2: default_sel_x_unequal_inputs (sel = 1'bx, in0 != in1)");
        test_default_sel("default_sel_x_unequal_inputs", 1'bx,
                         8'b11110000, 8'b00001111);

        // Test 3: default_sel_z_unequal_inputs
        // sel driven to high-impedance (1'bz), in0 and in1 unequal
        $display("\nTest 3: default_sel_z_unequal_inputs (sel = 1'bz, in0 != in1)");
        test_default_sel("default_sel_z_unequal_inputs", 1'bz,
                         8'b11001100, 8'b00110011);

        // Additional corner case: sel = 1'bx with maximum difference
        $display("\nTest 4: default_sel_x_max_diff (sel = 1'bx, in0=all 1s, in1=all 0s)");
        test_default_sel("default_sel_x_max_diff", 1'bx,
                         {SIZE{1'b1}}, {SIZE{1'b0}});

        // Additional corner case: sel = 1'bz with alternating patterns
        $display("\nTest 5: default_sel_z_alt_pattern (sel = 1'bz, in0=0x55, in1=0xAA)");
        test_default_sel("default_sel_z_alt_pattern", 1'bz,
                         8'b01010101, 8'b10101010);

        // Verify that normal operation still works (sel=0 and sel=1)
        // This ensures we haven't broken basic functionality
        $display("\nVerification: Normal operation check (sel=0)");
        in0 = 8'b10101010;
        in1 = 8'b01010101;
        sel = 1'b0;
        expected_dout = in0;
        #1;
        if (dout !== expected_dout) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Normal operation sel=0 failed: dout=%b, expected=%b",
                   dout, expected_dout); end
        end
        $display("Normal operation sel=0: PASSED");

        $display("\nVerification: Normal operation check (sel=1)");
        sel = 1'b1;
        expected_dout = in1;
        #1;
        if (dout !== expected_dout) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Normal operation sel=1 failed: dout=%b, expected=%b",
                   dout, expected_dout); end
        end
        $display("Normal operation sel=1: PASSED");

        // All tests passed
        $display("\n==============================================");
        $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
        $display("==============================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #TIMEOUT;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Testbench timeout after %0d time units", TIMEOUT); end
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
