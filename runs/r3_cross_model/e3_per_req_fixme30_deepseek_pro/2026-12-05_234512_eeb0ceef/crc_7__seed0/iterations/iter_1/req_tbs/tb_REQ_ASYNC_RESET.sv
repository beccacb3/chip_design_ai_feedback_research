module tb_REQ_ASYNC_RESET;

    // DUT signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // DUT instantiation
    CRC_7 dut (
        .BITVAL (BITVAL),
        .Enable (Enable),
        .CLK    (CLK),
        .RST    (RST),
        .CRC    (CRC)
    );

    // Clock generation: 10 time units period
    always #5 CLK = ~CLK;

    // Task to apply reset and check CRC is zero
    task automatic check_reset_clears_crc();
        // Apply reset asynchronously
        RST = 1'b1;
        // Allow a small delay for the asynchronous reset to take effect
        #1;
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] After RST asserted, CRC is %b, expected 7'b0000000", CRC);
        end
        // De-assert reset
        RST = 1'b0;
        #1;
    endtask

    // Task to apply a clock cycle with given inputs
    task automatic apply_clock(input bit bitval_in, input bit enable_in);
        @(negedge CLK);  // Drive away from rising edge
        BITVAL = bitval_in;
        Enable = enable_in;
        @(negedge CLK);  // Wait for next negedge to ensure setup
    endtask

    // Task to wait for a specific number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge CLK);
    endtask

    // Task to check CRC value
    task automatic check_crc(input logic [6:0] expected, input string scenario);
        if (CRC !== expected) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] Scenario '%s': CRC is %b, expected %b", scenario, CRC, expected);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        CLK    = 1'b0;
        RST    = 1'b0;
        BITVAL = 1'b0;
        Enable = 1'b0;

        // Wait for initial stabilization
        #10;

        // ============================================================
        // Scenario 1: reset_asserted
        // Description: When RST is asserted high, the CRC register is
        // asynchronously cleared to 0. This reset takes priority over
        // any enable or data processing behavior and establishes the
        // initial state for a new CRC computation.
        // ============================================================

        // First, get CRC to a non-zero state
        RST = 1'b0;
        Enable = 1'b1;
        BITVAL = 1'b1;
        wait_cycles(5);  // Apply several bits to get non-zero CRC

        // Verify CRC is non-zero (sanity check)
        if (CRC === 7'b0000000) begin
            // If still zero, apply more cycles
            wait_cycles(10);
        end

        // Now assert reset and check it clears asynchronously
        $display("Testing reset_asserted: asserting RST asynchronously");
        RST = 1'b1;
        #1;  // Asynchronous delay
        check_crc(7'b0000000, "reset_asserted");
        RST = 1'b0;
        #1;

        // ============================================================
        // Scenario 2: reset_asserted_with_enable
        // Description: Reset clears CRC even when Enable is high.
        // ============================================================

        // Get CRC to non-zero state again with Enable high
        Enable = 1'b1;
        BITVAL = 1'b0;
        wait_cycles(8);

        // Assert reset while Enable is high
        $display("Testing reset_asserted_with_enable: asserting RST while Enable=1");
        RST = 1'b1;
        #1;
        check_crc(7'b0000000, "reset_asserted_with_enable");
        RST = 1'b0;
        #1;

        // ============================================================
        // Scenario 3: reset_asserted_with_bitval
        // Description: Reset clears CRC regardless of BITVAL value.
        // Test with BITVAL=1 and BITVAL=0.
        // ============================================================

        // Test with BITVAL = 1
        Enable = 1'b1;
        BITVAL = 1'b1;
        wait_cycles(5);

        $display("Testing reset_asserted_with_bitval: asserting RST while BITVAL=1");
        RST = 1'b1;
        #1;
        check_crc(7'b0000000, "reset_asserted_with_bitval (BITVAL=1)");
        RST = 1'b0;
        #1;

        // Test with BITVAL = 0
        Enable = 1'b1;
        BITVAL = 1'b0;
        wait_cycles(5);

        $display("Testing reset_asserted_with_bitval: asserting RST while BITVAL=0");
        RST = 1'b1;
        #1;
        check_crc(7'b0000000, "reset_asserted_with_bitval (BITVAL=0)");
        RST = 1'b0;
        #1;

        // ============================================================
        // Additional check: Reset priority over clock edge
        // Verify that reset clears CRC even when asserted between clock edges
        // and that the value remains 0 at the next clock edge.
        // ============================================================

        // Get non-zero CRC
        Enable = 1'b1;
        BITVAL = 1'b1;
        wait_cycles(10);

        // Assert reset asynchronously between clock edges
        @(negedge CLK);
        RST = 1'b1;
        #2;  // Still before next posedge
        check_crc(7'b0000000, "reset_priority_between_edges");
        // Now wait for posedge and verify it stays 0
        @(posedge CLK);
        #1;
        check_crc(7'b0000000, "reset_priority_after_posedge");
        RST = 1'b0;
        #1;

        // ============================================================
        // Additional check: Reset while Enable=0
        // ============================================================

        // Get non-zero CRC
        Enable = 1'b1;
        BITVAL = 1'b1;
        wait_cycles(5);
        // Disable
        Enable = 1'b0;
        wait_cycles(2);

        // Assert reset while disabled
        $display("Testing reset while Enable=0");
        RST = 1'b1;
        #1;
        check_crc(7'b0000000, "reset_with_enable_low");
        RST = 1'b0;
        #1;

        // ============================================================
        // All checks passed
        // ============================================================
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end

endmodule
