module tb_REQ_DEFAULT_EQUAL_INPUTS;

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
            $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] Scenario '%s': Expected dout=0x%h, got 0x%h",
                   scenario, expected, actual);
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
        $finish;
    end

endmodule
