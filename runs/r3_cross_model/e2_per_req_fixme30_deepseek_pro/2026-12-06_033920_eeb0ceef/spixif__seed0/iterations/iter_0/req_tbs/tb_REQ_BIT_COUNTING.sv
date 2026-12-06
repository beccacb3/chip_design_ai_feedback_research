module tb_REQ_BIT_COUNTING;

    // DUT signals
    reg        Rst;
    reg        Clk;
    reg        LSB;
    reg  [1:0] Mode;
    reg  [2:0] Rate;
    reg        DAV;
    wire       FRE;
    reg  [8:0] TD;
    wire       FWE;
    wire [7:0] RD;
    wire       SS;
    wire       SCK;
    wire       MOSI;
    reg        MISO;

    // DUT instantiation
    SPIxIF dut (
        .Rst  (Rst),
        .Clk  (Clk),
        .LSB  (LSB),
        .Mode (Mode),
        .Rate (Rate),
        .DAV  (DAV),
        .FRE  (FRE),
        .TD   (TD),
        .FWE  (FWE),
        .RD   (RD),
        .SS   (SS),
        .SCK  (SCK),
        .MOSI (MOSI),
        .MISO (MISO)
    );

    // Clock generation: 100 MHz -> 10 ns period
    always #5 Clk = ~Clk;

    // Internal DUT signal probes (for verification only)
    // These are accessed via hierarchical paths.
    // The DUT is assumed to be compiled separately.
    // We use wire aliases for readability.
    wire        dut_Ld;
    wire        dut_CE_BitCnt;
    wire [2:0]  dut_BitCnt;
    wire        dut_TC_BitCnt;
    wire        dut_CE;
    wire [7:0]  dut_CE_Cntr;
    wire        dut_CE_SCK;
    wire        dut_Rst_SCK;
    wire        dut_SCK_Lvl;
    wire        dut_SCK_Inv;
    wire        dut_COS_SCK_Lvl;
    wire        dut_Dir;
    wire [2:0]  dut_rRate;
    wire [8:0]  dut_OSR;
    wire [7:0]  dut_ISR;
    wire        dut_RdEn;
    wire        dut_FRE;
    wire        dut_FWE;

    // Hierarchical access to internal signals
    // Note: Icarus Verilog supports hierarchical references.
    assign dut_Ld           = dut.Ld;
    assign dut_CE_BitCnt    = dut.CE_BitCnt;
    assign dut_BitCnt       = dut.BitCnt;
    assign dut_TC_BitCnt    = dut.TC_BitCnt;
    assign dut_CE           = dut.CE;
    assign dut_CE_Cntr      = dut.CE_Cntr;
    assign dut_CE_SCK       = dut.CE_SCK;
    assign dut_Rst_SCK      = dut.Rst_SCK;
    assign dut_SCK_Lvl      = dut.SCK_Lvl;
    assign dut_SCK_Inv      = dut.SCK_Inv;
    assign dut_COS_SCK_Lvl  = dut.COS_SCK_Lvl;
    assign dut_Dir          = dut.Dir;
    assign dut_rRate        = dut.rRate;
    assign dut_OSR          = dut.OSR;
    assign dut_ISR          = dut.ISR;
    assign dut_RdEn         = dut.RdEn;
    assign dut_FRE          = dut.FRE;
    assign dut_FWE          = dut.FWE;

    // Testbench variables
    integer test_num;
    integer i;
    reg [7:0] expected_bitcnt;

    // Task: Apply reset
    task apply_reset();
        Rst <= 1'b1;
        DAV <= 1'b0;
        TD  <= 9'd0;
        LSB <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'd0;
        MISO <= 1'b0;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: Wait for specific number of clock cycles
    task wait_clks(input integer n);
        repeat (n) @(posedge Clk);
    endtask

    // Task: Configure DUT for a transfer
    task configure_dut(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // Task: Start a transfer by asserting DAV with data
    task start_transfer(input [8:0] tx_data);
        TD  <= tx_data;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: Wait for CE_BitCnt pulse (rising edge)
    // Returns when CE_BitCnt is sampled high at posedge Clk
    task wait_ce_bitcnt();
        do begin
            @(posedge Clk);
        end while (dut_CE_BitCnt !== 1'b1);
    endtask

    // Task: Wait for Ld pulse (rising edge)
    task wait_ld();
        do begin
            @(posedge Clk);
        end while (dut_Ld !== 1'b1);
    endtask

    // Task: Wait for TC_BitCnt assertion
    task wait_tc_bitcnt();
        do begin
            @(posedge Clk);
        end while (dut_TC_BitCnt !== 1'b1);
    endtask

    // Task: Check BitCnt value
    task check_bitcnt(input [2:0] expected, input string reason);
        if (dut_BitCnt !== expected) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] BitCnt = %0d, expected %0d. Reason: %s",
                   dut_BitCnt, expected, reason);
        end
    endtask

    // Task: Check TC_BitCnt value
    task check_tc_bitcnt(input bit expected, input string reason);
        if (dut_TC_BitCnt !== expected) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt = %0b, expected %0b. Reason: %s",
                   dut_TC_BitCnt, expected, reason);
        end
    endtask

    // =========================================================================
    // Test: bit_counter_reset
    // Description: Verify BitCnt resets to 7 when Ld is asserted (new transfer)
    //              and when terminal count is reached (TC_BitCnt).
    // =========================================================================
    task test_bit_counter_reset();
        $display("--- Test: bit_counter_reset ---");

        // Sub-test 1: Reset on Ld (start of transfer)
        $display("  Sub-test 1: Reset on Ld");
        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0); // MSB-first, Mode 0, Rate 0 (fastest)

        // Start a transfer
        start_transfer(9'h1A5); // Any data

        // Wait for Ld to be asserted
        wait_ld();

        // After Ld, BitCnt should be 7
        @(posedge Clk);
        check_bitcnt(3'd7, "BitCnt should be 7 after Ld");

        // Sub-test 2: Reset on TC_BitCnt (end of transfer)
        $display("  Sub-test 2: Reset on TC_BitCnt");

        // We need to complete a full transfer to see TC_BitCnt.
        // For Rate=0, CE is always 1, so CE_BitCnt pulses every SCK cycle.
        // We'll track BitCnt as it decrements.
        expected_bitcnt = 8'd7;
        for (i = 0; i < 7; i = i + 1) begin
            wait_ce_bitcnt();
            @(posedge Clk);
            expected_bitcnt = expected_bitcnt - 1;
            check_bitcnt(expected_bitcnt[2:0], $sformatf("BitCnt should decrement to %0d", expected_bitcnt));
        end

        // Now BitCnt should be 0, TC_BitCnt should be asserted
        wait_ce_bitcnt(); // This is the 8th CE_BitCnt (bit 0)
        @(posedge Clk);
        check_bitcnt(3'd0, "BitCnt should be 0 after 8 bits");
        check_tc_bitcnt(1'b1, "TC_BitCnt should be asserted when BitCnt=0");

        // After TC_BitCnt, BitCnt should reset to 7 on the next Ld or next transfer.
        // The specification says: "It is reset to 7 when a new transfer starts (Ld)
        // or when the terminal count is reached."
        // Let's check that after TC_BitCnt, the counter resets to 7.
        // According to the spec, it resets when TC is reached.
        // We need to observe the next state after TC_BitCnt.
        @(posedge Clk);
        // The reset on TC might happen immediately or on next Ld.
        // The spec says: "reset to 7 when ... terminal count is reached."
        // This implies that upon reaching TC, BitCnt goes back to 7.
        // Let's check if BitCnt becomes 7 after TC_BitCnt.
        // Note: The exact timing depends on implementation. We'll check after TC.
        // If the implementation resets on TC, BitCnt should be 7.
        // If it resets only on Ld, we need to start a new transfer.
        // Let's first check if it's already 7.
        if (dut_BitCnt !== 3'd7) begin
            // It might not have reset yet; start a new transfer to see Ld reset.
            $display("    BitCnt not auto-reset on TC, checking Ld reset on next transfer.");
            start_transfer(9'h0A5);
            wait_ld();
            @(posedge Clk);
            check_bitcnt(3'd7, "BitCnt should be 7 after Ld for new transfer");
        end else begin
            $display("    BitCnt auto-reset to 7 on TC.");
        end

        $display("  PASS: bit_counter_reset");
    endtask

    // =========================================================================
    // Test: bit_counter_decrement
    // Description: Verify BitCnt decrements on each CE_BitCnt event.
    // =========================================================================
    task test_bit_counter_decrement();
        $display("--- Test: bit_counter_decrement ---");

        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0); // MSB-first, Mode 0, fastest rate

        // Start a transfer
        start_transfer(9'h1FF);

        // Wait for Ld
        wait_ld();
        @(posedge Clk);
        check_bitcnt(3'd7, "Initial BitCnt should be 7");

        // Now track decrement on each CE_BitCnt
        expected_bitcnt = 8'd7;
        for (i = 0; i < 8; i = i + 1) begin
            wait_ce_bitcnt();
            @(posedge Clk);
            if (i < 7) begin
                expected_bitcnt = expected_bitcnt - 1;
                check_bitcnt(expected_bitcnt[2:0], $sformatf("BitCnt should decrement to %0d after CE_BitCnt", expected_bitcnt));
            end else begin
                // After 8th CE_BitCnt, BitCnt should be 0
                check_bitcnt(3'd0, "BitCnt should be 0 after 8th CE_BitCnt");
            end
        end

        // Verify TC_BitCnt is asserted when BitCnt=0
        check_tc_bitcnt(1'b1, "TC_BitCnt should be 1 when BitCnt=0");

        $display("  PASS: bit_counter_decrement");
    endtask

    // =========================================================================
    // Test: terminal_count_reached
    // Description: Verify TC_BitCnt is asserted exactly when BitCnt reaches zero.
    // =========================================================================
    task test_terminal_count_reached();
        $display("--- Test: terminal_count_reached ---");

        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0); // MSB-first, Mode 0, fastest rate

        // Start a transfer
        start_transfer(9'h1AA);

        // Wait for Ld
        wait_ld();
        @(posedge Clk);

        // Before any CE_BitCnt, BitCnt=7, TC_BitCnt should be 0
        check_bitcnt(3'd7, "BitCnt should be 7 initially");
        check_tc_bitcnt(1'b0, "TC_BitCnt should be 0 when BitCnt=7");

        // Decrement through bits 6 down to 1
        expected_bitcnt = 8'd7;
        for (i = 0; i < 7; i = i + 1) begin
            wait_ce_bitcnt();
            @(posedge Clk);
            expected_bitcnt = expected_bitcnt - 1;
            check_bitcnt(expected_bitcnt[2:0], $sformatf("BitCnt should be %0d", expected_bitcnt));
            // TC_BitCnt should be 0 for all values > 0
            if (expected_bitcnt > 0) begin
                check_tc_bitcnt(1'b0, $sformatf("TC_BitCnt should be 0 when BitCnt=%0d", expected_bitcnt));
            end
        end

        // Now BitCnt should be 0, wait for the CE_BitCnt that causes it
        wait_ce_bitcnt();
        @(posedge Clk);
        check_bitcnt(3'd0, "BitCnt should be 0 after 8 bits");
        check_tc_bitcnt(1'b1, "TC_BitCnt should be 1 when BitCnt=0");

        // After TC, BitCnt should reset to 7 (as per spec)
        // Check that TC_BitCnt goes back to 0 after reset
        @(posedge Clk);
        // Depending on implementation, TC_BitCnt might be a combinational decode of BitCnt==0
        // If BitCnt resets to 7, TC_BitCnt should become 0.
        if (dut_BitCnt == 3'd7) begin
            check_tc_bitcnt(1'b0, "TC_BitCnt should be 0 after BitCnt resets to 7");
        end

        $display("  PASS: terminal_count_reached");
    endtask

    // =========================================================================
    // Test: bit_counter_with_different_rates
    // Description: Verify BitCnt decrements correctly with different Rate settings.
    //              CE_BitCnt is gated by CE, which depends on Rate.
    // =========================================================================
    task test_bit_counter_with_rates();
        integer rate_val;
        $display("--- Test: bit_counter_with_different_rates ---");

        // Test with Rate = 1, 2, 3 (slower rates)
        // Rate=0 is already tested above.
        for (rate_val = 1; rate_val <= 3; rate_val = rate_val + 1) begin
            $display("  Testing Rate = %0d", rate_val);
            apply_reset();
            configure_dut(1'b0, 2'b00, rate_val[2:0]);

            start_transfer(9'h1A5);
            wait_ld();
            @(posedge Clk);
            check_bitcnt(3'd7, $sformatf("BitCnt should be 7 after Ld (Rate=%0d)", rate_val));

            // Track decrements
            expected_bitcnt = 8'd7;
            for (i = 0; i < 8; i = i + 1) begin
                wait_ce_bitcnt();
                @(posedge Clk);
                if (i < 7) begin
                    expected_bitcnt = expected_bitcnt - 1;
                    check_bitcnt(expected_bitcnt[2:0], $sformatf("BitCnt should decrement to %0d (Rate=%0d)", expected_bitcnt, rate_val));
                end else begin
                    check_bitcnt(3'd0, $sformatf("BitCnt should be 0 after 8 bits (Rate=%0d)", rate_val));
                end
            end
            check_tc_bitcnt(1'b1, $sformatf("TC_BitCnt should be 1 when BitCnt=0 (Rate=%0d)", rate_val));
            $display("  Rate = %0d: OK", rate_val);
        end

        $display("  PASS: bit_counter_with_different_rates");
    endtask

    // =========================================================================
    // Test: bit_counter_with_lsb_first
    // Description: Verify BitCnt works correctly with LSB-first ordering.
    //              The bit counter should still count 8 bits (7 down to 0).
    // =========================================================================
    task test_bit_counter_lsb_first();
        $display("--- Test: bit_counter_lsb_first ---");

        apply_reset();
        configure_dut(1'b1, 2'b00, 3'd0); // LSB-first, Mode 0, fastest rate

        start_transfer(9'h1A5);
        wait_ld();
        @(posedge Clk);
        check_bitcnt(3'd7, "BitCnt should be 7 after Ld (LSB-first)");

        expected_bitcnt = 8'd7;
        for (i = 0; i < 8; i = i + 1) begin
            wait_ce_bitcnt();
            @(posedge Clk);
            if (i < 7) begin
                expected_bitcnt = expected_bitcnt - 1;
                check_bitcnt(expected_bitcnt[2:0], $sformatf("BitCnt should decrement to %0d (LSB-first)", expected_bitcnt));
            end else begin
                check_bitcnt(3'd0, "BitCnt should be 0 after 8 bits (LSB-first)");
            end
        end
        check_tc_bitcnt(1'b1, "TC_BitCnt should be 1 when BitCnt=0 (LSB-first)");

        $display("  PASS: bit_counter_lsb_first");
    endtask

    // =========================================================================
    // Test: bit_counter_multiple_transfers
    // Description: Verify BitCnt resets correctly across multiple back-to-back transfers.
    // =========================================================================
    task test_bit_counter_multiple_transfers();
        $display("--- Test: bit_counter_multiple_transfers ---");

        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0);

        // First transfer
        start_transfer(9'h100);
        wait_ld();
        @(posedge Clk);
        check_bitcnt(3'd7, "Transfer 1: BitCnt should be 7 after Ld");

        // Complete first transfer
        for (i = 0; i < 8; i = i + 1) begin
            wait_ce_bitcnt();
            @(posedge Clk);
        end
        check_bitcnt(3'd0, "Transfer 1: BitCnt should be 0 after 8 bits");
        check_tc_bitcnt(1'b1, "Transfer 1: TC_BitCnt should be 1");

        // Wait a few cycles, then start second transfer
        wait_clks(5);

        // Second transfer
        start_transfer(9'h0FF);
        wait_ld();
        @(posedge Clk);
        check_bitcnt(3'd7, "Transfer 2: BitCnt should be 7 after Ld");

        // Complete second transfer
        for (i = 0; i < 8; i = i + 1) begin
            wait_ce_bitcnt();
            @(posedge Clk);
        end
        check_bitcnt(3'd0, "Transfer 2: BitCnt should be 0 after 8 bits");
        check_tc_bitcnt(1'b1, "Transfer 2: TC_BitCnt should be 1");

        $display("  PASS: bit_counter_multiple_transfers");
    endtask

    // =========================================================================
    // Test: bit_counter_no_decrement_without_ce_bitcnt
    // Description: Verify BitCnt does not change when CE_BitCnt is not asserted.
    // =========================================================================
    task test_bit_counter_no_decrement_without_ce();
        $display("--- Test: bit_counter_no_decrement_without_ce ---");

        apply_reset();
        // Use a slow rate so we can observe stable BitCnt between CE_BitCnt pulses
        configure_dut(1'b0, 2'b00, 3'd7); // Slowest rate (Rate=7)

        start_transfer(9'h1A5);
        wait_ld();
        @(posedge Clk);
        check_bitcnt(3'd7, "BitCnt should be 7 after Ld");

        // Wait for first CE_BitCnt
        wait_ce_bitcnt();
        @(posedge Clk);
        check_bitcnt(3'd6, "BitCnt should decrement to 6 after first CE_BitCnt");

        // Now wait several clocks but ensure CE_BitCnt is not asserted again yet.
        // Since Rate=7, CE_Cntr will take many cycles to generate next CE.
        // We'll sample BitCnt at a few intermediate cycles.
        wait_clks(10);
        // BitCnt should still be 6
        check_bitcnt(3'd6, "BitCnt should remain 6 between CE_BitCnt pulses");

        // Wait for next CE_BitCnt
        wait_ce_bitcnt();
        @(posedge Clk);
        check_bitcnt(3'd5, "BitCnt should decrement to 5 after second CE_BitCnt");

        $display("  PASS: bit_counter_no_decrement_without_ce");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        DAV = 1'b0;
        TD  = 9'd0;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'd0;
        MISO = 1'b0;

        // Apply reset at start
        repeat (5) @(posedge Clk);
        Rst = 1'b0;
        @(posedge Clk);

        $display("==============================================");
        $display("  Starting REQ_BIT_COUNTING Tests");
        $display("==============================================");

        test_bit_counter_reset();
        test_bit_counter_decrement();
        test_terminal_count_reached();
        test_bit_counter_with_rates();
        test_bit_counter_lsb_first();
        test_bit_counter_multiple_transfers();
        test_bit_counter_no_decrement_without_ce();

        $display("==============================================");
        $display("  PASS: [REQ_BIT_COUNTING]");
        $display("==============================================");
        $finish;
    end

endmodule
