module tb_REQ_DEFAULT_UNEQUAL_INPUTS;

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
                $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Scenario '%s': Expected dout=%b, got dout=%b",
                       scenario_name, expected, dout);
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
                $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Test setup error: in0 and in1 must be unequal for scenario '%s'",
                       scenario_name);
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
        $finish;
    end

    // Timeout watchdog
    initial begin
        #TIMEOUT;
        $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Simulation timed out after %0d time units", TIMEOUT);
    end

endmodule
