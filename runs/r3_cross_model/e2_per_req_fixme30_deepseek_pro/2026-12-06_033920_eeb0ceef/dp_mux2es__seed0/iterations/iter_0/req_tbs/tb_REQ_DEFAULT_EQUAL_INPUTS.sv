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
        $finish;
    end

    // Timeout watchdog
    initial begin
        #TIMEOUT;
        $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] Simulation timeout");
    end

endmodule
