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
            // Apply reset asynchronously
            RST = 1'b1;
            // Allow a small delay for the asynchronous reset to take effect
            #1;
            crc_val = CRC;
            if (crc_val !== 7'h00) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] After RST asserted, CRC = %b, expected 7'h00", crc_val);
            end
            // De-assert reset
            RST = 1'b0;
            #1;
        end
    endtask

    // Task to run a few clock cycles with given enable and bitval
    task automatic run_cycles(input integer n, input bit en, input bit bv);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(negedge CLK);
                Enable = en;
                BITVAL = bv;
            end
        end
    endtask

    // Task to check CRC value after a small delay
    task automatic check_crc(input [6:0] expected, input string context);
        reg [6:0] crc_val;
        begin
            #1;
            crc_val = CRC;
            if (crc_val !== expected) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: CRC = %b, expected %b", context, crc_val, expected);
            end
        end
    endtask

    // Task to apply reset and verify CRC clears regardless of other inputs
    task automatic test_reset_with_conditions(
        input string scenario,
        input bit en,
        input bit bv
    );
        reg [6:0] crc_before_reset;
        begin
            // First, run some cycles to get a non-zero CRC
            RST = 1'b0;
            @(negedge CLK);
            Enable = 1'b1;
            BITVAL = 1'b1;
            @(negedge CLK);
            Enable = 1'b1;
            BITVAL = 1'b0;
            @(negedge CLK);
            Enable = 1'b1;
            BITVAL = 1'b1;
            @(negedge CLK);
            // Capture CRC before reset
            #1;
            crc_before_reset = CRC;
            // Ensure CRC is not zero (otherwise test is meaningless)
            if (crc_before_reset === 7'h00) begin
                // Try more cycles to get non-zero
                @(negedge CLK);
                Enable = 1'b1;
                BITVAL = 1'b1;
                @(negedge CLK);
                Enable = 1'b1;
                BITVAL = 1'b1;
                #1;
                crc_before_reset = CRC;
            end
            // Now set the specified enable and bitval, then assert reset
            Enable = en;
            BITVAL = bv;
            #1;
            RST = 1'b1;
            #1;
            if (CRC !== 7'h00) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: CRC not cleared. CRC = %b", scenario, CRC);
            end
            // De-assert reset
            RST = 1'b0;
            #1;
        end
    endtask

    // Initial block for test sequence
    initial begin
        // Initialize signals
        CLK    = 1'b0;
        RST    = 1'b0;
        Enable = 1'b0;
        BITVAL = 1'b0;

        // Wait for initial stabilization
        #10;

        // ============================================
        // Scenario 1: reset_asserted
        // Description: When RST is asserted high, the CRC register is asynchronously cleared to 0.
        // ============================================
        $display("Running scenario: reset_asserted");
        // First, get CRC to a non-zero state
        RST = 1'b0;
        @(negedge CLK);
        Enable = 1'b1;
        BITVAL = 1'b1;
        @(negedge CLK);
        Enable = 1'b1;
        BITVAL = 1'b0;
        @(negedge CLK);
        Enable = 1'b1;
        BITVAL = 1'b1;
        @(negedge CLK);
        #1;
        // Ensure CRC is non-zero
        if (CRC === 7'h00) begin
            @(negedge CLK);
            Enable = 1'b1;
            BITVAL = 1'b1;
            @(negedge CLK);
            Enable = 1'b1;
            BITVAL = 1'b1;
            #1;
        end
        // Now assert reset
        RST = 1'b1;
        #1;
        check_crc(7'h00, "reset_asserted: CRC should be 0 after RST asserted");
        RST = 1'b0;
        #1;

        // ============================================
        // Scenario 2: reset_asserted_with_enable
        // Description: Reset clears CRC even when Enable is high.
        // ============================================
        $display("Running scenario: reset_asserted_with_enable");
        test_reset_with_conditions("reset_asserted_with_enable", 1'b1, 1'b0);

        // ============================================
        // Scenario 3: reset_asserted_with_bitval
        // Description: Reset clears CRC regardless of BITVAL value.
        // ============================================
        $display("Running scenario: reset_asserted_with_bitval (BITVAL=1)");
        test_reset_with_conditions("reset_asserted_with_bitval (BITVAL=1)", 1'b0, 1'b1);

        $display("Running scenario: reset_asserted_with_bitval (BITVAL=0)");
        test_reset_with_conditions("reset_asserted_with_bitval (BITVAL=0)", 1'b0, 1'b0);

        // Additional corner: reset asserted while both enable and bitval are high
        $display("Running scenario: reset_asserted_with_enable_and_bitval");
        test_reset_with_conditions("reset_asserted_with_enable_and_bitval", 1'b1, 1'b1);

        // Verify that after reset de-assertion, CRC remains 0 until next clock edge with enable
        $display("Running scenario: reset_deassertion_holds_zero");
        RST = 1'b0;
        @(negedge CLK);
        Enable = 1'b1;
        BITVAL = 1'b1;
        @(negedge CLK);
        Enable = 1'b1;
        BITVAL = 1'b1;
        @(negedge CLK);
        #1;
        // CRC should be non-zero now
        if (CRC === 7'h00) begin
            @(negedge CLK);
            Enable = 1'b1;
            BITVAL = 1'b1;
            #1;
        end
        // Assert reset
        RST = 1'b1;
        #1;
        check_crc(7'h00, "After reset asserted, CRC should be 0");
        // De-assert reset
        RST = 1'b0;
        #1;
        check_crc(7'h00, "After reset de-asserted but before clock, CRC should remain 0");
        // Now apply a clock with enable low, CRC should stay 0
        @(negedge CLK);
        Enable = 1'b0;
        BITVAL = 1'b1;
        #1;
        check_crc(7'h00, "After clock with enable=0, CRC should remain 0");
        // Apply clock with enable high, CRC should update
        @(negedge CLK);
        Enable = 1'b1;
        BITVAL = 1'b1;
        #1;
        // CRC should now be non-zero (we don't check exact value, just that it changed)
        if (CRC === 7'h00) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] After enable and clock, CRC should be non-zero");
        end

        // Verify asynchronous nature: reset should clear CRC even without clock
        $display("Running scenario: async_reset_no_clock");
        // Get non-zero CRC
        @(negedge CLK);
        Enable = 1'b1;
        BITVAL = 1'b1;
        @(negedge CLK);
        Enable = 1'b1;
        BITVAL = 1'b0;
        @(negedge CLK);
        #1;
        if (CRC === 7'h00) begin
            @(negedge CLK);
            Enable = 1'b1;
            BITVAL = 1'b1;
            #1;
        end
        // Assert reset without a clock edge
        RST = 1'b1;
        #1;
        check_crc(7'h00, "Async reset without clock: CRC should be 0");
        RST = 1'b0;
        #1;

        // All checks passed
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end

endmodule
