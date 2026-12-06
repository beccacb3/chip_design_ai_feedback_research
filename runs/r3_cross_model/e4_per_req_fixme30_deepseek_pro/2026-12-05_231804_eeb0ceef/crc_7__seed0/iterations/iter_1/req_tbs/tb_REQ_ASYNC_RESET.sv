`timescale 1ns / 1ps

module tb_REQ_ASYNC_RESET;

    // DUT signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // Instantiate DUT
    CRC_7 dut (
        .BITVAL (BITVAL),
        .Enable (Enable),
        .CLK    (CLK),
        .RST    (RST),
        .CRC    (CRC)
    );

    // Clock generation: 10ns period
    always #5 CLK = ~CLK;

    // Task to apply reset and check CRC is zero
    task automatic check_reset_clears_crc();
        reg [6:0] crc_val;
        begin
            // Apply reset
            RST = 1'b1;
            // Allow a small delay for asynchronous reset to propagate
            #1;
            crc_val = CRC;
            if (crc_val !== 7'b0000000) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] After RST assertion, CRC is %b, expected 7'b0000000", crc_val);
            end
            // De-assert reset
            RST = 1'b0;
            #1;
        end
    endtask

    // Task to apply a clock cycle with given inputs and check CRC after reset
    task automatic apply_clock_with_check(
        input bit bitval_in,
        input bit enable_in,
        input bit reset_in,
        input string scenario
    );
        reg [6:0] crc_val;
        begin
            // Drive inputs
            BITVAL = bitval_in;
            Enable = enable_in;
            RST    = reset_in;

            // Wait for clock edge
            @(posedge CLK);
            // After clock edge, if RST is high, CRC should be 0 asynchronously
            // Check immediately after a small delay
            #1;
            crc_val = CRC;
            if (reset_in === 1'b1) begin
                if (crc_val !== 7'b0000000) begin
                    $fatal(1, "FAIL: [REQ_ASYNC_RESET] Scenario '%s': CRC is %b, expected 7'b0000000 when RST=1", scenario, crc_val);
                end
            end
        end
    endtask

    // Task to run a sequence of operations and verify reset behavior
    task automatic run_reset_scenario(
        input string scenario_name,
        input bit pre_reset_bitval,
        input bit pre_reset_enable,
        input bit reset_during_bitval,
        input bit reset_during_enable
    );
        reg [6:0] crc_val;
        begin
            // Initialize: ensure we are not in reset
            RST    = 1'b0;
            Enable = 1'b0;
            BITVAL = 1'b0;
            @(posedge CLK);
            #1;

            // Apply some pre-reset operations to set CRC to non-zero if possible
            // We'll run a few cycles with enable=1 and BITVAL=1 to shift in data
            RST    = 1'b0;
            Enable = pre_reset_enable;
            BITVAL = pre_reset_bitval;
            repeat(3) @(posedge CLK);
            #1;

            // Now apply reset with specified conditions
            RST    = 1'b1;
            Enable = reset_during_enable;
            BITVAL = reset_during_bitval;
            #1;
            crc_val = CRC;
            if (crc_val !== 7'b0000000) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] Scenario '%s': After RST assertion, CRC is %b, expected 7'b0000000", scenario_name, crc_val);
            end

            // Keep reset high for another clock edge and check again
            @(posedge CLK);
            #1;
            crc_val = CRC;
            if (crc_val !== 7'b0000000) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] Scenario '%s': After clock edge with RST=1, CRC is %b, expected 7'b0000000", scenario_name, crc_val);
            end

            // De-assert reset
            RST = 1'b0;
            #1;
        end
    endtask

    // Initial block for test execution
    initial begin
        // Initialize signals
        CLK    = 1'b0;
        RST    = 1'b0;
        Enable = 1'b0;
        BITVAL = 1'b0;

        // Wait for a couple of clock cycles to stabilize
        repeat(2) @(posedge CLK);

        // =============================================
        // Scenario 1: reset_asserted
        // Description: When RST is asserted high, the CRC register is asynchronously cleared to 0.
        // This test verifies basic reset functionality.
        // =============================================
        $display("Running scenario: reset_asserted");
        // First, get CRC to a non-zero state
        RST    = 1'b0;
        Enable = 1'b1;
        BITVAL = 1'b1;
        repeat(5) @(posedge CLK);
        #1;
        // Now assert reset and check
        RST = 1'b1;
        #1;
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted: CRC is %b, expected 7'b0000000", CRC);
        end
        // De-assert reset
        RST = 1'b0;
        @(posedge CLK);
        #1;

        // =============================================
        // Scenario 2: reset_asserted_with_enable
        // Description: Reset takes priority over enable. When RST=1 and Enable=1, CRC must be 0.
        // =============================================
        $display("Running scenario: reset_asserted_with_enable");
        run_reset_scenario("reset_asserted_with_enable", 1'b1, 1'b1, 1'b1, 1'b1);

        // =============================================
        // Scenario 3: reset_asserted_with_bitval
        // Description: Reset takes priority over BITVAL. When RST=1 and BITVAL=1, CRC must be 0.
        // =============================================
        $display("Running scenario: reset_asserted_with_bitval");
        run_reset_scenario("reset_asserted_with_bitval", 1'b0, 1'b1, 1'b1, 1'b0);

        // Additional corner cases to ensure reset priority
        // =============================================
        // Corner case: Reset asserted while Enable=0, BITVAL=0
        // =============================================
        $display("Running corner: reset with enable=0, bitval=0");
        run_reset_scenario("reset_en0_bit0", 1'b1, 1'b1, 1'b0, 1'b0);

        // =============================================
        // Corner case: Reset asserted while Enable=0, BITVAL=1
        // =============================================
        $display("Running corner: reset with enable=0, bitval=1");
        run_reset_scenario("reset_en0_bit1", 1'b0, 1'b1, 1'b1, 1'b0);

        // =============================================
        // Corner case: Reset asserted while Enable=1, BITVAL=0
        // =============================================
        $display("Running corner: reset with enable=1, bitval=0");
        run_reset_scenario("reset_en1_bit0", 1'b1, 1'b1, 1'b0, 1'b1);

        // =============================================
        // Corner case: Asynchronous reset check - reset asserted between clock edges
        // =============================================
        $display("Running corner: asynchronous reset between clock edges");
        // Set CRC to non-zero
        RST    = 1'b0;
        Enable = 1'b1;
        BITVAL = 1'b1;
        repeat(4) @(posedge CLK);
        #1;
        // Assert reset asynchronously (not at clock edge)
        RST = 1'b1;
        #2; // Small delay, not waiting for clock
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] Asynchronous reset between edges: CRC is %b, expected 7'b0000000", CRC);
        end
        // De-assert reset
        RST = 1'b0;
        @(posedge CLK);
        #1;

        // =============================================
        // Corner case: Reset de-assertion and subsequent operation
        // =============================================
        $display("Running corner: reset de-assertion and operation");
        RST    = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;
        #1;
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] Pre-deassertion: CRC is %b, expected 7'b0000000", CRC);
        end
        RST = 1'b0;
        @(posedge CLK);
        #1;
        // After de-assertion, CRC should remain 0 until next enabled clock
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset de-assertion with enable=0: CRC is %b, expected 7'b0000000", CRC);
        end
        // Now enable and check that CRC updates
        Enable = 1'b1;
        BITVAL = 1'b1;
        @(posedge CLK);
        #1;
        // CRC should now be non-zero (or at least updated from 0)
        // We don't check exact value, just that it's no longer forced to 0
        // But we can verify that reset priority is no longer active
        // For completeness, we just ensure no fatal error occurred

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end

endmodule
