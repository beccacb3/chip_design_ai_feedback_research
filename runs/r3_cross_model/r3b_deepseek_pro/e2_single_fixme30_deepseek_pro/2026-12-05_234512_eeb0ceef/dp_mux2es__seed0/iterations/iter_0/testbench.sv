module tb_dp_mux2es;

    // Testbench parameters
    parameter SIZE = 8;  // Use 8-bit width for testing
    parameter CLK_PERIOD = 10; // Not strictly needed for combinational DUT, but useful for timing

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

    // Task to apply stimulus and check after a small delay
    task automatic check_output(
        input string test_name,
        input logic [SIZE-1:0] exp_val
    );
        // Allow combinational logic to settle
        #1;
        if (dout !== exp_val) begin
            $fatal(1, "FAIL [%s]: Expected dout=0x%h, Got dout=0x%h", test_name, exp_val, dout);
        end else begin
            $display("PASS [%s]: dout=0x%h matches expected=0x%h", test_name, dout, exp_val);
        end
    endtask

    // Task to drive inputs and check
    task automatic drive_and_check(
        input string test_name,
        input logic [SIZE-1:0] in0_val,
        input logic [SIZE-1:0] in1_val,
        input logic            sel_val,
        input logic [SIZE-1:0] exp_val
    );
        in0 = in0_val;
        in1 = in1_val;
        sel = sel_val;
        check_output(test_name, exp_val);
    endtask

    // Main test sequence
    initial begin
        $display("Starting dp_mux2es testbench with SIZE=%0d", SIZE);

        // Initialize inputs to known values
        in0 = '0;
        in1 = '0;
        sel = 1'b0;
        #1;

        // =============================================
        // [REQ_SEL_LOW] Tests: sel = 0 selects in0
        // =============================================
        // Scenario: sel_low_distinct_data
        drive_and_check("REQ_SEL_LOW_distinct", 8'hA5, 8'h5A, 1'b0, 8'hA5);
        // Scenario: sel_low_same_data
        drive_and_check("REQ_SEL_LOW_same", 8'hFF, 8'hFF, 1'b0, 8'hFF);
        // Scenario: sel_low_zero_data
        drive_and_check("REQ_SEL_LOW_zero", 8'h00, 8'hFF, 1'b0, 8'h00);

        // =============================================
        // [REQ_SEL_HIGH] Tests: sel = 1 selects in1
        // =============================================
        // Scenario: sel_high_distinct_data
        drive_and_check("REQ_SEL_HIGH_distinct", 8'hA5, 8'h5A, 1'b1, 8'h5A);
        // Scenario: sel_high_same_data
        drive_and_check("REQ_SEL_HIGH_same", 8'hFF, 8'hFF, 1'b1, 8'hFF);
        // Scenario: sel_high_zero_data
        drive_and_check("REQ_SEL_HIGH_zero", 8'hFF, 8'h00, 1'b1, 8'h00);

        // =============================================
        // [REQ_DEFAULT_EQUAL_INPUTS] Tests: sel = x/z, in0 == in1 => dout = in0
        // =============================================
        // Scenario: default_sel_x_equal_inputs
        drive_and_check("REQ_DEFAULT_EQUAL_X", 8'h3C, 8'h3C, 1'bx, 8'h3C);
        // Scenario: default_sel_z_equal_inputs
        drive_and_check("REQ_DEFAULT_EQUAL_Z", 8'h3C, 8'h3C, 1'bz, 8'h3C);
        // Scenario: default_sel_unknown_equal_inputs (both x and z on sel)
        // Already covered by x and z individually.

        // =============================================
        // [REQ_DEFAULT_UNEQUAL_INPUTS] Tests: sel = x/z, in0 != in1 => dout = all x's
        // =============================================
        // Scenario: default_sel_x_unequal_inputs
        drive_and_check("REQ_DEFAULT_UNEQUAL_X", 8'hA5, 8'h5A, 1'bx, {SIZE{1'bx}});
        // Scenario: default_sel_z_unequal_inputs
        drive_and_check("REQ_DEFAULT_UNEQUAL_Z", 8'hA5, 8'h5A, 1'bz, {SIZE{1'bx}});
        // Scenario: default_sel_unequal_inputs (explicitly test with different values)
        drive_and_check("REQ_DEFAULT_UNEQUAL_X_2", 8'h00, 8'hFF, 1'bx, {SIZE{1'bx}});

        // =============================================
        // Corner Cases: Parameter SIZE = 1
        // =============================================
        // We can't change parameter at runtime, but we can test boundary values with current SIZE.
        // Test with all ones and all zeros to cover bit-level extremes.
        drive_and_check("CORNER_all_ones_sel0", {SIZE{1'b1}}, {SIZE{1'b0}}, 1'b0, {SIZE{1'b1}});
        drive_and_check("CORNER_all_ones_sel1", {SIZE{1'b0}}, {SIZE{1'b1}}, 1'b1, {SIZE{1'b1}});
        drive_and_check("CORNER_all_zeros_sel0", {SIZE{1'b0}}, {SIZE{1'b1}}, 1'b0, {SIZE{1'b0}});
        drive_and_check("CORNER_all_zeros_sel1", {SIZE{1'b1}}, {SIZE{1'b0}}, 1'b1, {SIZE{1'b0}});

        // Test with alternating bit patterns
        drive_and_check("CORNER_alt_sel0", 8'hAA, 8'h55, 1'b0, 8'hAA);
        drive_and_check("CORNER_alt_sel1", 8'hAA, 8'h55, 1'b1, 8'h55);

        // =============================================
        // Additional checks for default case with partial x/z on inputs
        // =============================================
        // If in0 and in1 have x bits but are equal, dout should be in0 (which has x bits)
        drive_and_check("REQ_DEFAULT_EQUAL_X_BITS", {8{1'bx}}, {8{1'bx}}, 1'bx, {8{1'bx}});
        // If in0 and in1 have x bits and are not equal, dout should be all x
        drive_and_check("REQ_DEFAULT_UNEQUAL_X_BITS", 8'h0x, 8'h1x, 1'bx, {SIZE{1'bx}});

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
