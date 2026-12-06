// Self-checking testbench for dp_mux2es
// Covers all requirement groups: REQ_SEL_HIGH, REQ_SEL_LOW,
// REQ_DEFAULT_EQUAL_INPUTS, REQ_DEFAULT_UNEQUAL_INPUTS

`timescale 1ns / 1ps

module tb_dp_mux2es;

    // Testbench parameters
    localparam TB_SIZE = 8;  // Test with 8-bit data width for thoroughness
    localparam TIMEOUT = 100; // Simulation timeout in ns

    // DUT interface signals
    logic [TB_SIZE-1:0] in0;
    logic [TB_SIZE-1:0] in1;
    logic               sel;
    wire  [TB_SIZE-1:0] dout;

    // Instantiate DUT
    dp_mux2es #(.SIZE(TB_SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );

    // Test control
    integer test_count = 0;
    integer pass_count = 0;

    // -------------------------------------------------------------------------
    // Helper tasks
    // -------------------------------------------------------------------------

    // Apply stimulus and wait for combinational settling
    task automatic apply_stimulus(
        input logic [TB_SIZE-1:0] stim_in0,
        input logic [TB_SIZE-1:0] stim_in1,
        input logic               stim_sel
    );
        in0 = stim_in0;
        in1 = stim_in1;
        sel = stim_sel;
        #1; // Allow combinational logic to settle
    endtask

    // Check output against expected value
    task automatic check_output(
        input string                test_name,
        input string                req_id,
        input logic [TB_SIZE-1:0]   expected,
        input logic [TB_SIZE-1:0]   actual
    );
        test_count++;
        if (actual !== expected) begin
            $fatal(1, "FAIL [%s] %s: Expected dout=0x%0h, got 0x%0h",
                   req_id, test_name, expected, actual);
        end else begin
            pass_count++;
            $display("PASS [%s] %s: dout=0x%0h", req_id, test_name, actual);
        end
    endtask

    // Check output contains only x bits (all bits are x)
    task automatic check_output_all_x(
        input string                test_name,
        input string                req_id,
        input logic [TB_SIZE-1:0]   actual
    );
        test_count++;
        // Check each bit is x (1'bx)
        if ($isunknown(actual) && (actual === {TB_SIZE{1'bx}})) begin
            pass_count++;
            $display("PASS [%s] %s: dout=0x%0h (all x's as expected)", req_id, test_name, actual);
        end else begin
            $fatal(1, "FAIL [%s] %s: Expected all x's ({SIZE{1'bx}}), got 0x%0h",
                   req_id, test_name, actual);
        end
    endtask

    // -------------------------------------------------------------------------
    // Main test sequence
    // -------------------------------------------------------------------------
    initial begin
        $display("==============================================");
        $display("Starting dp_mux2es testbench (SIZE=%0d)", TB_SIZE);
        $display("==============================================");

        // Initialize inputs to known values
        in0 = {TB_SIZE{1'b0}};
        in1 = {TB_SIZE{1'b0}};
        sel = 1'b0;
        #1;

        // =====================================================================
        // [REQ_SEL_LOW] Tests: sel = 0 selects in0
        // =====================================================================

        // sel_low: Basic test with sel=0, distinct data
        apply_stimulus(8'hA5, 8'h5A, 1'b0);
        check_output("sel_low_distinct_data", "REQ_SEL_LOW", 8'hA5, dout);

        // sel_low_same_data: sel=0 with identical inputs
        apply_stimulus(8'h3C, 8'h3C, 1'b0);
        check_output("sel_low_same_data", "REQ_SEL_LOW", 8'h3C, dout);

        // sel_low: Additional corner with all zeros
        apply_stimulus(8'h00, 8'hFF, 1'b0);
        check_output("sel_low_zeros_vs_ones", "REQ_SEL_LOW", 8'h00, dout);

        // sel_low: All ones on in0, zeros on in1
        apply_stimulus(8'hFF, 8'h00, 1'b0);
        check_output("sel_low_ones_vs_zeros", "REQ_SEL_LOW", 8'hFF, dout);

        // =====================================================================
        // [REQ_SEL_HIGH] Tests: sel = 1 selects in1
        // =====================================================================

        // sel_high: Basic test with sel=1, distinct data
        apply_stimulus(8'hA5, 8'h5A, 1'b1);
        check_output("sel_high_distinct_data", "REQ_SEL_HIGH", 8'h5A, dout);

        // sel_high_same_data: sel=1 with identical inputs
        apply_stimulus(8'h3C, 8'h3C, 1'b1);
        check_output("sel_high_same_data", "REQ_SEL_HIGH", 8'h3C, dout);

        // sel_high: Additional corner with all zeros on in0, ones on in1
        apply_stimulus(8'h00, 8'hFF, 1'b1);
        check_output("sel_high_zeros_vs_ones", "REQ_SEL_HIGH", 8'hFF, dout);

        // sel_high: All ones on in0, zeros on in1
        apply_stimulus(8'hFF, 8'h00, 1'b1);
        check_output("sel_high_ones_vs_zeros", "REQ_SEL_HIGH", 8'h00, dout);

        // =====================================================================
        // [REQ_DEFAULT_EQUAL_INPUTS] Tests: sel = x/z, in0 == in1 -> dout = in0
        // =====================================================================

        // default_sel_x_equal_inputs: sel = 1'bx, inputs equal
        apply_stimulus(8'hAA, 8'hAA, 1'bx);
        check_output("default_sel_x_equal_inputs", "REQ_DEFAULT_EQUAL_INPUTS", 8'hAA, dout);

        // default_sel_z_equal_inputs: sel = 1'bz, inputs equal
        apply_stimulus(8'h55, 8'h55, 1'bz);
        check_output("default_sel_z_equal_inputs", "REQ_DEFAULT_EQUAL_INPUTS", 8'h55, dout);

        // default_sel_equal_inputs: Additional case with all zeros
        apply_stimulus(8'h00, 8'h00, 1'bx);
        check_output("default_sel_x_equal_zeros", "REQ_DEFAULT_EQUAL_INPUTS", 8'h00, dout);

        // default_sel_equal_inputs: All ones
        apply_stimulus(8'hFF, 8'hFF, 1'bz);
        check_output("default_sel_z_equal_ones", "REQ_DEFAULT_EQUAL_INPUTS", 8'hFF, dout);

        // =====================================================================
        // [REQ_DEFAULT_UNEQUAL_INPUTS] Tests: sel = x/z, in0 != in1 -> dout = all x
        // =====================================================================

        // default_sel_x_unequal_inputs: sel = 1'bx, inputs different
        apply_stimulus(8'hA5, 8'h5A, 1'bx);
        check_output_all_x("default_sel_x_unequal_inputs", "REQ_DEFAULT_UNEQUAL_INPUTS", dout);

        // default_sel_z_unequal_inputs: sel = 1'bz, inputs different
        apply_stimulus(8'h12, 8'h34, 1'bz);
        check_output_all_x("default_sel_z_unequal_inputs", "REQ_DEFAULT_UNEQUAL_INPUTS", dout);

        // default_sel_unequal_inputs: Additional case with zero vs non-zero
        apply_stimulus(8'h00, 8'h01, 1'bx);
        check_output_all_x("default_sel_x_zero_vs_one", "REQ_DEFAULT_UNEQUAL_INPUTS", dout);

        // default_sel_unequal_inputs: Additional case with one bit difference
        apply_stimulus(8'h80, 8'h00, 1'bz);
        check_output_all_x("default_sel_z_msb_diff", "REQ_DEFAULT_UNEQUAL_INPUTS", dout);

        // =====================================================================
        // Summary
        // =====================================================================
        $display("==============================================");
        $display("Test summary: %0d/%0d tests passed", pass_count, test_count);
        if (pass_count == test_count) begin
            $display("ALL TESTS PASSED");
        end else begin
            $fatal(1, "FAIL: %0d test(s) failed out of %0d", test_count - pass_count, test_count);
        end
        $finish;
    end

    // Timeout watchdog
    initial begin
        #TIMEOUT;
        $fatal(1, "FAIL: Simulation timed out after %0d ns", TIMEOUT);
    end

endmodule
