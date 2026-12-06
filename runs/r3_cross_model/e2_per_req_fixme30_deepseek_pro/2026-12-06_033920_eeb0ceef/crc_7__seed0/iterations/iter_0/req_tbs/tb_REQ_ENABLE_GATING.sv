module tb_REQ_ENABLE_GATING;
    // No module ports

    // DUT interface signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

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

    // Task to apply reset
    task automatic apply_reset();
        RST = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;
        @(posedge CLK);
        RST = 1'b0;
        @(posedge CLK);
    endtask

    // Task to run a single clock cycle with given inputs
    task automatic run_cycle(input bit val, input bit en);
        BITVAL = val;
        Enable = en;
        @(posedge CLK);
    endtask

    // Task to check CRC value
    task automatic check_crc(input [6:0] expected, input string scenario);
        if (CRC !== expected) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] %s: Expected CRC=0x%h, Got CRC=0x%h",
                   scenario, expected, CRC);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        CLK   = 1'b0;
        RST   = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;

        // Apply reset and release
        apply_reset();

        // Verify reset value is zero
        check_crc(7'h00, "After reset");

        // ------------------------------------------------------------
        // Scenario: disabled_with_bitval_zero
        // Enable low, BITVAL=0, CRC should retain its value
        // ------------------------------------------------------------
        begin
            // First, set a known non-zero CRC state by enabling and feeding bits
            // Feed a pattern to get a known CRC value
            // We'll feed 8 bits: 0xAA (10101010) MSB first
            // But we need to know expected CRC. We'll capture the CRC after
            // a few enabled cycles, then disable and check it stays.
            // Simpler: enable for one cycle with BITVAL=1 to get non-zero CRC
            run_cycle(1'b1, 1'b1); // Enable high, BITVAL=1
            // Capture current CRC
            automatic logic [6:0] captured_crc = CRC;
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
            automatic logic [6:0] captured_crc = CRC;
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
            automatic logic [6:0] captured_crc = CRC;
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
            // CRC should now be different from captured_crc
            if (CRC === captured_crc) begin
                $fatal(1, "FAIL: [REQ_ENABLE_GATING] disabled_with_nonzero_crc: CRC did not update after re-enabling");
            end
        end

        // All checks passed
        $display("PASS: [REQ_ENABLE_GATING]");
        $finish;
    end

endmodule
