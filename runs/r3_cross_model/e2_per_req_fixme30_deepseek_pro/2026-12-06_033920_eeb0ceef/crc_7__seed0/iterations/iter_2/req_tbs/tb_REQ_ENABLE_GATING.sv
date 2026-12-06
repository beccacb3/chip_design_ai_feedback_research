module tb_REQ_ENABLE_GATING;
    // No module ports

    // DUT interface signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // Local variable for capturing CRC values across scenarios
    logic [6:0] captured_crc;

    // Instantiate the DUT
    CRC_7 dut (
        .BITVAL (BITVAL),
        .Enable (Enable),
        .CLK    (CLK),
        .RST    (RST),
        .CRC    (CRC)
    );

    // Clock generation: 10 time units period
    always #5 CLK = ~CLK;

    // Task to apply reset and release it
    task automatic apply_reset;
        RST    = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;
        @(negedge CLK);
        @(negedge CLK);
        RST    = 1'b0;
        @(negedge CLK);
    endtask

    // Task to run a single clock cycle with given inputs
    // Drives inputs on negedge to avoid races with DUT sampling on posedge
    task automatic run_cycle(input bit val, input bit en);
        @(negedge CLK);
        BITVAL = val;
        Enable = en;
    endtask

    // Task to check CRC value after a posedge has occurred
    // Uses #1 delay to avoid sampling races with DUT output updates
    task automatic check_crc(input [6:0] expected, input string scenario);
        @(posedge CLK);
        #1;
        if (CRC !== expected) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] %s: Expected CRC=0x%h, Got CRC=0x%h",
                   scenario, expected, CRC);
        end
    endtask

    // Task to capture current CRC value after posedge
    task automatic capture_crc_value;
        @(posedge CLK);
        #1;
        captured_crc = CRC;
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        CLK    = 1'b0;
        RST    = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;

        // Apply reset and release
        apply_reset();

        // Verify reset value is zero (sample after posedge with small delay)
        @(posedge CLK);
        #1;
        if (CRC !== 7'h00) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] After reset: Expected CRC=0x00, Got CRC=0x%h", CRC);
        end

        // ------------------------------------------------------------
        // Scenario: disabled_with_bitval_zero
        // Enable low, BITVAL=0, CRC should retain its value
        // ------------------------------------------------------------
        begin
            // First, set a known non-zero CRC state by enabling and feeding a 1
            run_cycle(1'b1, 1'b1);  // Enable high, BITVAL=1
            capture_crc_value();

            // Now disable and apply BITVAL=0 for multiple cycles
            run_cycle(1'b0, 1'b0);
            check_crc(captured_crc, "disabled_with_bitval_zero - cycle 1");
            run_cycle(1'b0, 1'b0);
            check_crc(captured_crc, "disabled_with_bitval_zero - cycle 2");
            run_cycle(1'b0, 1'b0);
            check_crc(captured_crc, "disabled_with_bitval_zero - cycle 3");
        end

        // ------------------------------------------------------------
        // Scenario: disabled_with_bitval_one
        // Enable low, BITVAL=1, CRC should retain its value
        // ------------------------------------------------------------
        begin
            // Reset to start fresh
            apply_reset();

            // Enable and feed a single 1 to get non-zero CRC
            run_cycle(1'b1, 1'b1);
            capture_crc_value();

            // Now disable and apply BITVAL=1 for multiple cycles
            run_cycle(1'b1, 1'b0);
            check_crc(captured_crc, "disabled_with_bitval_one - cycle 1");
            run_cycle(1'b1, 1'b0);
            check_crc(captured_crc, "disabled_with_bitval_one - cycle 2");
            run_cycle(1'b1, 1'b0);
            check_crc(captured_crc, "disabled_with_bitval_one - cycle 3");
        end

        // ------------------------------------------------------------
        // Scenario: disabled_with_nonzero_crc
        // Enable low, CRC already non-zero from previous operations,
        // should retain its value regardless of BITVAL toggling
        // ------------------------------------------------------------
        begin
            // Reset to start fresh
            apply_reset();

            // Feed a sequence of bits to get a non-zero CRC
            // Feed 0x55 (01010101) MSB first: 0,1,0,1,0,1,0,1
            run_cycle(1'b0, 1'b1);
            run_cycle(1'b1, 1'b1);
            run_cycle(1'b0, 1'b1);
            run_cycle(1'b1, 1'b1);
            run_cycle(1'b0, 1'b1);
            run_cycle(1'b1, 1'b1);
            run_cycle(1'b0, 1'b1);
            run_cycle(1'b1, 1'b1);

            // Capture the non-zero CRC
            capture_crc_value();

            // Now disable and toggle BITVAL, CRC should remain unchanged
            run_cycle(1'b0, 1'b0);
            check_crc(captured_crc, "disabled_with_nonzero_crc - BITVAL=0");
            run_cycle(1'b1, 1'b0);
            check_crc(captured_crc, "disabled_with_nonzero_crc - BITVAL=1");
            run_cycle(1'b0, 1'b0);
            check_crc(captured_crc, "disabled_with_nonzero_crc - BITVAL=0 again");
            run_cycle(1'b1, 1'b0);
            check_crc(captured_crc, "disabled_with_nonzero_crc - BITVAL=1 again");

            // Re-enable to verify CRC can still update after being disabled
            run_cycle(1'b0, 1'b1);
            @(posedge CLK);
            #1;
            if (CRC === captured_crc) begin
                $fatal(1, "FAIL: [REQ_ENABLE_GATING] disabled_with_nonzero_crc: CRC did not update after re-enabling");
            end
        end

        // All checks passed
        $display("PASS: [REQ_ENABLE_GATING]");
        $finish;
    end

endmodule
