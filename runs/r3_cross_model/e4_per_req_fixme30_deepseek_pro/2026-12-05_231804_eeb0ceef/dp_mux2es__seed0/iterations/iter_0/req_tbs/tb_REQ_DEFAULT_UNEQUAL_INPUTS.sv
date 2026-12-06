module tb_REQ_DEFAULT_UNEQUAL_INPUTS;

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
                    $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] %s: dout[%0d] = %b, expected %b (full dout=%b, expected=%b)",
                           scenario, i, dout[i], expected_dout[i], dout, expected_dout);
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
            $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Normal operation sel=0 failed: dout=%b, expected=%b",
                   dout, expected_dout);
        end
        $display("Normal operation sel=0: PASSED");

        $display("\nVerification: Normal operation check (sel=1)");
        sel = 1'b1;
        expected_dout = in1;
        #1;
        if (dout !== expected_dout) begin
            $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Normal operation sel=1 failed: dout=%b, expected=%b",
                   dout, expected_dout);
        end
        $display("Normal operation sel=1: PASSED");

        // All tests passed
        $display("\n==============================================");
        $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
        $display("==============================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #TIMEOUT;
        $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Testbench timeout after %0d time units", TIMEOUT);
    end

endmodule
