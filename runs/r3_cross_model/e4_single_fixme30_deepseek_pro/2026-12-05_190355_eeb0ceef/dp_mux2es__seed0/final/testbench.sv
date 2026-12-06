module tb_dp_mux2es;
    // Testbench parameters
    localparam SIZE = 8;
    localparam TIMEOUT = 100;

    // DUT signals
    logic [SIZE-1:0] dout;
    logic [SIZE-1:0] in0;
    logic [SIZE-1:0] in1;
    logic             sel;

    // Expected value tracking
    logic [SIZE-1:0] expected_dout;

    // DUT instantiation
    dp_mux2es #(.SIZE(SIZE)) dut (
        .dout(dout),
        .in0(in0),
        .in1(in1),
        .sel(sel)
    );

    // Task to check output with timeout
    task automatic check_output(input string req_id, input string scenario);
        #1; // Allow combinational logic to settle
        if (dout !== expected_dout) begin
            $fatal(1, "FAIL [%s] %s: dout=%h, expected=%h, sel=%b, in0=%h, in1=%h",
                   req_id, scenario, dout, expected_dout, sel, in0, in1);
        end
    endtask

    // Task to drive inputs and check
    task automatic drive_and_check(
        input string req_id,
        input string scenario,
        input logic [SIZE-1:0] in0_val,
        input logic [SIZE-1:0] in1_val,
        input logic sel_val,
        input logic [SIZE-1:0] exp_val
    );
        in0 = in0_val;
        in1 = in1_val;
        sel = sel_val;
        expected_dout = exp_val;
        check_output(req_id, scenario);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals to known state
        in0 = {SIZE{1'b0}};
        in1 = {SIZE{1'b0}};
        sel = 1'b0;
        expected_dout = {SIZE{1'b0}};
        #1;

        $display("Starting dp_mux2es testbench with SIZE=%0d", SIZE);

        // =============================================
        // [REQ_SEL_LOW] Tests
        // =============================================
        // sel_low: sel=0, distinct data
        drive_and_check("REQ_SEL_LOW", "sel_low_distinct_data",
                        8'hA5, 8'h5A, 1'b0, 8'hA5);

        // sel_low: sel=0, same data
        drive_and_check("REQ_SEL_LOW", "sel_low_same_data",
                        8'hFF, 8'hFF, 1'b0, 8'hFF);

        // sel_low: sel=0, all zeros
        drive_and_check("REQ_SEL_LOW", "sel_low_zeros",
                        8'h00, 8'hFF, 1'b0, 8'h00);

        // sel_low: sel=0, all ones
        drive_and_check("REQ_SEL_LOW", "sel_low_ones",
                        8'hFF, 8'h00, 1'b0, 8'hFF);

        // =============================================
        // [REQ_SEL_HIGH] Tests
        // =============================================
        // sel_high: sel=1, distinct data
        drive_and_check("REQ_SEL_HIGH", "sel_high_distinct_data",
                        8'hA5, 8'h5A, 1'b1, 8'h5A);

        // sel_high: sel=1, same data
        drive_and_check("REQ_SEL_HIGH", "sel_high_same_data",
                        8'hFF, 8'hFF, 1'b1, 8'hFF);

        // sel_high: sel=1, all zeros
        drive_and_check("REQ_SEL_HIGH", "sel_high_zeros",
                        8'hFF, 8'h00, 1'b1, 8'h00);

        // sel_high: sel=1, all ones
        drive_and_check("REQ_SEL_HIGH", "sel_high_ones",
                        8'h00, 8'hFF, 1'b1, 8'hFF);

        // =============================================
        // [REQ_DEFAULT_EQUAL_INPUTS] Tests
        // =============================================
        // default_sel_equal_inputs: sel=x, in0==in1
        drive_and_check("REQ_DEFAULT_EQUAL_INPUTS", "default_sel_x_equal_inputs",
                        8'hAA, 8'hAA, 1'bx, 8'hAA);

        // default_sel_equal_inputs: sel=z, in0==in1
        drive_and_check("REQ_DEFAULT_EQUAL_INPUTS", "default_sel_z_equal_inputs",
                        8'h55, 8'h55, 1'bz, 8'h55);

        // default_sel_equal_inputs: sel=x, in0==in1, all zeros
        drive_and_check("REQ_DEFAULT_EQUAL_INPUTS", "default_sel_x_equal_zeros",
                        8'h00, 8'h00, 1'bx, 8'h00);

        // default_sel_equal_inputs: sel=x, in0==in1, all ones
        drive_and_check("REQ_DEFAULT_EQUAL_INPUTS", "default_sel_x_equal_ones",
                        8'hFF, 8'hFF, 1'bx, 8'hFF);

        // =============================================
        // [REQ_DEFAULT_UNEQUAL_INPUTS] Tests
        // =============================================
        // default_sel_unequal_inputs: sel=x, in0!=in1
        drive_and_check("REQ_DEFAULT_UNEQUAL_INPUTS", "default_sel_x_unequal_inputs",
                        8'hA5, 8'h5A, 1'bx, {SIZE{1'bx}});

        // default_sel_unequal_inputs: sel=z, in0!=in1
        drive_and_check("REQ_DEFAULT_UNEQUAL_INPUTS", "default_sel_z_unequal_inputs",
                        8'h12, 8'h34, 1'bz, {SIZE{1'bx}});

        // default_sel_unequal_inputs: sel=x, in0!=in1, one zero one non-zero
        drive_and_check("REQ_DEFAULT_UNEQUAL_INPUTS", "default_sel_x_unequal_zero_nonzero",
                        8'h00, 8'h01, 1'bx, {SIZE{1'bx}});

        // default_sel_unequal_inputs: sel=x, in0!=in1, complementary patterns
        drive_and_check("REQ_DEFAULT_UNEQUAL_INPUTS", "default_sel_x_unequal_complement",
                        8'h0F, 8'hF0, 1'bx, {SIZE{1'bx}});

        // =============================================
        // Corner case: sel transitions
        // =============================================
        // Test transition from 0 to 1
        in0 = 8'hAB;
        in1 = 8'hCD;
        sel = 1'b0;
        expected_dout = 8'hAB;
        check_output("REQ_SEL_LOW", "transition_sel_0_to_1_start");
        sel = 1'b1;
        expected_dout = 8'hCD;
        check_output("REQ_SEL_HIGH", "transition_sel_0_to_1_end");

        // Test transition from 1 to 0
        sel = 1'b1;
        expected_dout = 8'hCD;
        check_output("REQ_SEL_HIGH", "transition_sel_1_to_0_start");
        sel = 1'b0;
        expected_dout = 8'hAB;
        check_output("REQ_SEL_LOW", "transition_sel_1_to_0_end");

        // =============================================
        // Corner case: input changes while sel constant
        // =============================================
        // sel=0, change in0
        sel = 1'b0;
        in0 = 8'h11;
        in1 = 8'h22;
        expected_dout = 8'h11;
        check_output("REQ_SEL_LOW", "input_change_sel0_in0_change");
        in0 = 8'h33;
        expected_dout = 8'h33;
        check_output("REQ_SEL_LOW", "input_change_sel0_in0_changed");

        // sel=1, change in1
        sel = 1'b1;
        expected_dout = 8'h22;
        check_output("REQ_SEL_HIGH", "input_change_sel1_in1_change");
        in1 = 8'h44;
        expected_dout = 8'h44;
        check_output("REQ_SEL_HIGH", "input_change_sel1_in1_changed");

        // =============================================
        // Corner case: SIZE=1 parameter test
        // =============================================
        $display("All tests for SIZE=%0d passed", SIZE);

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #TIMEOUT;
        $fatal(1, "FAIL: Testbench timeout after %0d time units", TIMEOUT);
    end

endmodule
