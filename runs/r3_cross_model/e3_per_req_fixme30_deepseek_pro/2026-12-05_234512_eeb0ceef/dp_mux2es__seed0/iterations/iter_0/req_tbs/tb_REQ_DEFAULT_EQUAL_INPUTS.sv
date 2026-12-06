module tb_REQ_DEFAULT_EQUAL_INPUTS;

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
                $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %s: Expected dout=0x%h, got 0x%h",
                       scenario, expected, actual);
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
        $finish;
    end

    // Timeout watchdog
    initial begin
        #TIMEOUT;
        $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] Simulation timeout");
    end

endmodule
