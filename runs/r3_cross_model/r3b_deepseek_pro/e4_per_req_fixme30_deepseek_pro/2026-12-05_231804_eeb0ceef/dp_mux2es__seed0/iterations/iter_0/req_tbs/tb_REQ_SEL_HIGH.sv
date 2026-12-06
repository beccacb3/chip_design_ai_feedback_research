module tb_REQ_SEL_HIGH;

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
                $fatal(1, "FAIL: [REQ_SEL_HIGH] Scenario '%s': sel=1, in0=%h, in1=%h, expected dout=%h, got dout=%h",
                       scenario_name, in0_val, in1_val, expected_dout, dout);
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
        $finish;
    end

endmodule
