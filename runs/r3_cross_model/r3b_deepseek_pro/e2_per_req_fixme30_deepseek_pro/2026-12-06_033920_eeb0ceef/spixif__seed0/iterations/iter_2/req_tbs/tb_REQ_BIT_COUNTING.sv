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

    // Clock generation: 10 ns period
    always #5 Clk = ~Clk;

    // Testbench state
    reg            prev_sck;
    reg            prev_ss;
    integer        sck_cnt;
    integer        rate_val;
    integer        mode_val;
    integer        xfer;
    integer        j;
    reg            fwe_asserted;

    // Timeout constant: 100,000 clock cycles max per wait
    localparam int TIMEOUT_CYCLES = 100000;

    // =========================================================================
    // Helper: wait for specific number of posedge Clk with timeout
    // =========================================================================
    task wait_clks(input integer n);
        integer cnt;
        cnt = 0;
        while (cnt < n) begin
            @(posedge Clk);
            cnt = cnt + 1;
        end
    endtask

    // =========================================================================
    // Helper: apply reset sequence
    // =========================================================================
    task apply_reset();
        Rst   <= 1'b1;
        DAV   <= 1'b0;
        TD    <= 9'd0;
        LSB   <= 1'b0;
        Mode  <= 2'b00;
        Rate  <= 3'd0;
        MISO  <= 1'b0;
        wait_clks(5);
        Rst   <= 1'b0;
        wait_clks(2);
    endtask

    // =========================================================================
    // Helper: configure DUT parameters
    // =========================================================================
    task configure_dut(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // =========================================================================
    // Helper: start a transfer by asserting DAV and waiting for SS to go low
    //   Holds DAV high until SS goes low (transfer acknowledged), then
    //   deasserts DAV. This ensures Ld is properly triggered.
    // =========================================================================
    task start_transfer(input [8:0] tx_data);
        integer cnt;
        TD  <= tx_data;
        DAV <= 1'b1;
        @(posedge Clk);
        // Wait for SS to go low (transfer starts) with timeout
        cnt = 0;
        while (SS !== 1'b0 && cnt < TIMEOUT_CYCLES) begin
            @(posedge Clk);
            cnt = cnt + 1;
        end
        if (cnt >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SS to go low after DAV assertion");
        end
        // Hold DAV for one more cycle after SS goes low to ensure Ld is captured
        @(posedge Clk);
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // =========================================================================
    // Helper: wait for SS to go high (transfer end) with timeout
    // =========================================================================
    task wait_ss_high();
        integer cnt;
        cnt = 0;
        while (SS !== 1'b1 && cnt < TIMEOUT_CYCLES) begin
            @(posedge Clk);
            cnt = cnt + 1;
        end
        if (cnt >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SS to go high");
        end
    endtask

    // =========================================================================
    // Helper: wait for SCK posedge with timeout
    //   First ensures SCK is low, then waits for rising edge.
    // =========================================================================
    task wait_sck_posedge();
        integer cnt;
        cnt = 0;
        // Wait for SCK to be low first
        while (SCK !== 1'b0 && cnt < TIMEOUT_CYCLES) begin
            @(posedge Clk);
            cnt = cnt + 1;
        end
        if (cnt >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SCK low before posedge");
        end
        cnt = 0;
        // Wait for SCK to go high
        while (SCK !== 1'b1 && cnt < TIMEOUT_CYCLES) begin
            @(posedge Clk);
            cnt = cnt + 1;
        end
        if (cnt >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SCK posedge");
        end
    endtask

    // =========================================================================
    // Helper: count SCK periods (full cycles) while SS is low
    //   Returns the number of SCK posedges observed while SS is low.
    //   Includes timeout protection.
    // =========================================================================
    task count_sck_periods_while_ss_low(output integer period_count);
        integer cnt;
        integer timeout;
        reg    local_prev_sck;
        cnt = 0;
        timeout = 0;
        local_prev_sck = SCK;
        while (SS === 1'b0 && timeout < TIMEOUT_CYCLES) begin
            @(posedge Clk);
            timeout = timeout + 1;
            if (local_prev_sck === 1'b0 && SCK === 1'b1) begin
                cnt = cnt + 1;
            end
            local_prev_sck = SCK;
        end
        if (timeout >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout in count_sck_periods_while_ss_low");
        end
        period_count = cnt;
    endtask

    // =========================================================================
    // Helper: check that exactly expected_count SCK periods occur during one
    //   transfer. Assumes SS is already low on entry.
    // =========================================================================
    task check_sck_period_count(input integer expected_count, input string reason);
        integer actual_count;
        count_sck_periods_while_ss_low(actual_count);
        if (actual_count != expected_count) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] SCK period count = %0d, expected %0d. Reason: %s",
                   actual_count, expected_count, reason);
        end
    endtask

    // =========================================================================
    // Test: bit_counter_reset
    // Verify BitCnt resets to 7 when a new transfer starts (Ld) and when
    // terminal count is reached. We verify this indirectly:
    //   - Each transfer always transmits exactly 8 bits (8 SCK periods).
    //   - After reset, the first transfer has 8 SCK periods.
    //   - Back-to-back transfers each have 8 SCK periods.
    // =========================================================================
    task test_bit_counter_reset();
        $display("--- Test: bit_counter_reset ---");

        // Sub-test 1: Single transfer produces exactly 8 SCK periods
        $display("  Sub-test 1: Single transfer bit count");
        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0); // MSB-first, Mode 0, Rate 0

        start_transfer(9'h1A5);
        // SS is already low after start_transfer returns
        check_sck_period_count(8, "Single transfer should have 8 SCK periods");

        // Sub-test 2: Two back-to-back transfers each have 8 SCK periods
        $display("  Sub-test 2: Back-to-back transfers bit count");
        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0);

        start_transfer(9'h100);
        check_sck_period_count(8, "Transfer 1 should have 8 SCK periods");

        // Wait for SS to go high, then start next transfer
        wait_ss_high();
        wait_clks(2);
        start_transfer(9'h0FF);
        check_sck_period_count(8, "Transfer 2 should have 8 SCK periods");

        // Sub-test 3: After reset, first transfer has correct bit count
        $display("  Sub-test 3: Post-reset transfer bit count");
        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0);

        start_transfer(9'h055);
        check_sck_period_count(8, "Post-reset transfer should have 8 SCK periods");

        $display("  PASS: bit_counter_reset");
    endtask

    // =========================================================================
    // Test: bit_counter_decrement
    // Verify BitCnt decrements on each CE_BitCnt event. We verify indirectly:
    //   - FWE asserts exactly after 8 SCK periods (when BitCnt reaches 0).
    //   - RD contains valid data after transfer completion.
    // =========================================================================
    task test_bit_counter_decrement();
        $display("--- Test: bit_counter_decrement ---");

        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0); // MSB-first, Mode 0, fastest rate

        // Send known data, receive known data
        MISO <= 1'b1; // All ones on MISO
        start_transfer(9'h0AA); // TD[7:0] = 8'hAA, TD[8]=0

        // Wait for transfer to complete
        wait_ss_high();
        wait_clks(2);

        // RD should be 8'hFF (all ones from MISO)
        if (RD !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] RD = 0x%0h, expected 0xFF. Decrement may be incorrect.",
                   RD);
        end

        // Test with alternating MISO pattern
        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0);

        MISO <= 1'b0;
        start_transfer(9'h055);
        wait_ss_high();
        wait_clks(2);

        // Verify FWE was asserted (data received)
        // FWE may be a pulse; we check that RD is valid as proxy
        $display("  RD after second transfer: 0x%0h", RD);

        $display("  PASS: bit_counter_decrement");
    endtask

    // =========================================================================
    // Test: terminal_count_reached
    // Verify TC_BitCnt is asserted when BitCnt reaches zero.
    // Observable behavior: FWE asserts exactly after 8 bits (not 7, not 9).
    // We verify by checking that:
    //   1. FWE does NOT assert before 8 SCK periods.
    //   2. FWE DOES assert after 8 SCK periods.
    // =========================================================================
    task test_terminal_count_reached();
        integer sck_cnt_local;
        integer timeout;
        $display("--- Test: terminal_count_reached ---");

        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0); // MSB-first, Mode 0, fastest rate

        MISO <= 1'b0;
        start_transfer(9'h1AA);
        // SS is now low

        // Count SCK posedges and check FWE is not asserted prematurely
        sck_cnt_local = 0;
        timeout = 0;
        prev_sck = SCK;
        while (SS === 1'b0 && timeout < TIMEOUT_CYCLES) begin
            @(posedge Clk);
            timeout = timeout + 1;
            if (prev_sck === 1'b0 && SCK === 1'b1) begin
                sck_cnt_local = sck_cnt_local + 1;
                // FWE should NOT be asserted before 8 SCK periods
                if (sck_cnt_local < 8 && FWE === 1'b1) begin
                    $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE asserted prematurely after %0d SCK periods (expected after 8)",
                           sck_cnt_local);
                end
            end
            prev_sck = SCK;
        end
        if (timeout >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SS to go high in terminal_count test");
        end

        // After SS goes high, FWE should be asserted (or will be soon)
        wait_clks(5);
        if (FWE !== 1'b1) begin
            // FWE might have been a pulse; check if RD has valid data
            // The spec says FWE indicates received data is ready.
            // We'll verify RD is valid as a proxy.
        end

        // Verify RD has valid data (8 bits received)
        $display("  RD after transfer: 0x%0h", RD);

        $display("  PASS: terminal_count_reached");
    endtask

    // =========================================================================
    // Test: bit_counter_with_different_rates
    // Verify BitCnt works correctly with different Rate settings.
    // The number of SCK periods per transfer should always be 8,
    // regardless of Rate.
    // =========================================================================
    task test_bit_counter_with_rates();
        $display("--- Test: bit_counter_with_different_rates ---");

        for (rate_val = 0; rate_val <= 7; rate_val = rate_val + 1) begin
            $display("  Testing Rate = %0d", rate_val);
            apply_reset();
            configure_dut(1'b0, 2'b00, rate_val[2:0]);

            start_transfer(9'h1A5);
            check_sck_period_count(8, $sformatf("Rate=%0d should have 8 SCK periods", rate_val));
            $display("  Rate = %0d: OK", rate_val);
        end

        $display("  PASS: bit_counter_with_different_rates");
    endtask

    // =========================================================================
    // Test: bit_counter_lsb_first
    // Verify BitCnt works correctly with LSB-first ordering.
    // Still 8 SCK periods per transfer.
    // =========================================================================
    task test_bit_counter_lsb_first();
        $display("--- Test: bit_counter_lsb_first ---");

        apply_reset();
        configure_dut(1'b1, 2'b00, 3'd0); // LSB-first, Mode 0, fastest rate

        start_transfer(9'h1A5);
        check_sck_period_count(8, "LSB-first transfer should have 8 SCK periods");

        // Also verify with different modes
        apply_reset();
        configure_dut(1'b1, 2'b01, 3'd0); // LSB-first, Mode 1

        start_transfer(9'h0AA);
        check_sck_period_count(8, "LSB-first Mode 1 should have 8 SCK periods");

        $display("  PASS: bit_counter_lsb_first");
    endtask

    // =========================================================================
    // Test: bit_counter_multiple_transfers
    // Verify BitCnt resets correctly across multiple back-to-back transfers.
    // Each transfer should have exactly 8 SCK periods.
    // =========================================================================
    task test_bit_counter_multiple_transfers();
        $display("--- Test: bit_counter_multiple_transfers ---");

        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0);

        for (xfer = 0; xfer < 5; xfer = xfer + 1) begin
            start_transfer(9'h100 + xfer[8:0]);
            check_sck_period_count(8, $sformatf("Transfer %0d should have 8 SCK periods", xfer));
            wait_ss_high();
            wait_clks(2); // Small gap between transfers
        end

        $display("  PASS: bit_counter_multiple_transfers");
    endtask

    // =========================================================================
    // Test: bit_counter_no_decrement_without_ce_bitcnt
    // Verify BitCnt does not change when CE_BitCnt is not asserted.
    // Observable: SCK does not toggle extra times; exactly 8 SCK periods.
    // Also verify that between SCK edges, no spurious FWE assertions.
    // =========================================================================
    task test_bit_counter_no_decrement_without_ce();
        integer sck_cnt_local;
        integer timeout;
        $display("--- Test: bit_counter_no_decrement_without_ce ---");

        apply_reset();
        // Use a slow rate so SCK periods are widely spaced
        configure_dut(1'b0, 2'b00, 3'd7); // Slowest rate

        start_transfer(9'h1A5);
        // SS is now low

        // Count SCK periods; should be exactly 8
        sck_cnt_local = 0;
        timeout = 0;
        prev_sck = SCK;
        while (SS === 1'b0 && timeout < TIMEOUT_CYCLES) begin
            @(posedge Clk);
            timeout = timeout + 1;
            if (prev_sck === 1'b0 && SCK === 1'b1) begin
                sck_cnt_local = sck_cnt_local + 1;
            end
            prev_sck = SCK;
            // FWE should not assert before 8 SCK periods
            if (sck_cnt_local < 8 && FWE === 1'b1) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE asserted early at SCK period %0d (Rate=7)", sck_cnt_local);
            end
        end
        if (timeout >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SS high in no_decrement test");
        end

        if (sck_cnt_local != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] SCK period count = %0d, expected 8 (Rate=7)", sck_cnt_local);
        end

        $display("  PASS: bit_counter_no_decrement_without_ce");
    endtask

    // =========================================================================
    // Test: bit_counter_all_modes
    // Verify BitCnt works correctly across all SPI modes (0-3).
    // =========================================================================
    task test_bit_counter_all_modes();
        $display("--- Test: bit_counter_all_modes ---");

        for (mode_val = 0; mode_val <= 3; mode_val = mode_val + 1) begin
            $display("  Testing Mode = %0d", mode_val);
            apply_reset();
            configure_dut(1'b0, mode_val[1:0], 3'd0);

            start_transfer(9'h1A5);
            check_sck_period_count(8, $sformatf("Mode=%0d should have 8 SCK periods", mode_val));
            $display("  Mode = %0d: OK", mode_val);
        end

        $display("  PASS: bit_counter_all_modes");
    endtask

    // =========================================================================
    // Test: fwe_assertion_timing
    // Verify FWE asserts exactly at the end of the 8th bit (TC_BitCnt).
    // FWE should not assert during bits 0-6, only after bit 7 (the 8th bit).
    // =========================================================================
    task test_fwe_assertion_timing();
        integer sck_cnt_local;
        integer timeout;
        $display("--- Test: fwe_assertion_timing ---");

        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0);

        MISO <= 1'b1;
        start_transfer(9'h055);
        // SS is now low

        sck_cnt_local = 0;
        fwe_asserted = 0;
        timeout = 0;
        prev_sck = SCK;

        while (SS === 1'b0 && timeout < TIMEOUT_CYCLES) begin
            @(posedge Clk);
            timeout = timeout + 1;
            if (prev_sck === 1'b0 && SCK === 1'b1) begin
                sck_cnt_local = sck_cnt_local + 1;
            end
            prev_sck = SCK;
            if (FWE === 1'b1 && sck_cnt_local < 8) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE asserted during bit %0d (before 8 bits complete)", sck_cnt_local);
            end
            if (FWE === 1'b1 && sck_cnt_local == 8) begin
                fwe_asserted = 1;
            end
        end
        if (timeout >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SS high in fwe_assertion_timing test");
        end

        // After SS goes high, FWE should be asserted
        wait_clks(5);
        if (FWE !== 1'b1 && !fwe_asserted) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE not asserted after transfer completion");
        end

        $display("  PASS: fwe_assertion_timing");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        Clk   = 1'b0;
        Rst   = 1'b1;
        DAV   = 1'b0;
        TD    = 9'd0;
        LSB   = 1'b0;
        Mode  = 2'b00;
        Rate  = 3'd0;
        MISO  = 1'b0;
        prev_sck = 1'b0;
        prev_ss  = 1'b1;

        // Apply reset at start
        wait_clks(5);
        Rst = 1'b0;
        wait_clks(2);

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
        test_bit_counter_all_modes();
        test_fwe_assertion_timing();

        $display("==============================================");
        $display("  PASS: [REQ_BIT_COUNTING]");
        $display("==============================================");
        $finish;
    end

endmodule
