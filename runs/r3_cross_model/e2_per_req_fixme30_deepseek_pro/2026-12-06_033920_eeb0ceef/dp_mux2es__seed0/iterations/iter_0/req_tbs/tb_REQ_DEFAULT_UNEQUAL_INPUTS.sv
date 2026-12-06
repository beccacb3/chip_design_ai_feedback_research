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
                $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] %s: Expected all X's (%0d bits), got %b",
                       scenario_name, SIZE, dout);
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
        $finish;
    end

    // Timeout watchdog
    initial begin
        #TIMEOUT;
        $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] Simulation timed out");
    end

endmodule
