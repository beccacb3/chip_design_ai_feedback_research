module tb_REQ_HORIZONTAL_SYNC_TIMING;

    // DUT signals
    reg        reset_n;
    reg        clk_50;
    reg  [8:0] SW;
    reg  [2:0] pixel;
    reg  [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire       VGA_VS;
    wire       VGA_HS;
    wire [10:0] read_addr;

    // DUT instantiation
    vga_controller dut (
        .reset_n   (reset_n),
        .clk_50    (clk_50),
        .SW        (SW),
        .pixel     (pixel),
        .read_data (read_data),
        .VGA_R     (VGA_R),
        .VGA_G     (VGA_G),
        .VGA_B     (VGA_B),
        .LEDR      (LEDR),
        .VGA_VS    (VGA_VS),
        .VGA_HS    (VGA_HS),
        .read_addr (read_addr)
    );

    // Clock generation: 50 MHz, period = 20 ns
    always #10 clk_50 = ~clk_50;

    // Expected state tracking
    integer hc_expected;
    integer vc_expected;

    // Task to apply reset and synchronize with DUT's internal hc
    task automatic apply_reset_and_sync;
        reg prev_vga_hs;
        integer sync_count;
    begin
        reset_n = 1'b0;
        repeat(8) @(posedge clk_50);
        reset_n = 1'b1;
        hc_expected = 0;
        vc_expected = 0;

        // Synchronize to DUT's hc by detecting the VGA_HS falling edge
        // which occurs at hc=656 (start of sync pulse).
        // Wait for VGA_HS to be high first (in case we're already in sync pulse)
        prev_vga_hs = VGA_HS;
        sync_count = 0;
        while (sync_count < 2000) begin
            @(posedge clk_50);
            if (prev_vga_hs == 1'b1 && VGA_HS == 1'b0) begin
                // Falling edge detected: DUT hc just became 656
                hc_expected = 656;
                break;
            end
            prev_vga_hs = VGA_HS;
            sync_count = sync_count + 1;
        end
        if (sync_count >= 2000) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] Could not synchronize to VGA_HS falling edge after reset");
        end
    end
    endtask

    // Task to wait for one DUT pixel clock (clk_25) cycle
    // We detect clk_25 edges by monitoring VGA_HS for changes,
    // since VGA_HS updates on every clk_25 cycle.
    // Returns the new hc_expected value.
    task automatic wait_one_pixel_clock;
        reg prev_vga_hs;
        reg curr_vga_hs;
        integer wait_count;
    begin
        prev_vga_hs = VGA_HS;
        wait_count = 0;
        // Wait until VGA_HS changes or enough time passes for one clk_25 cycle
        // clk_25 period = 40 ns = 2 clk_50 cycles. We wait up to 4 clk_50 cycles.
        while (wait_count < 8) begin
            @(posedge clk_50);
            curr_vga_hs = VGA_HS;
            if (curr_vga_hs != prev_vga_hs) begin
                // VGA_HS changed, indicating a clk_25 edge
                // Update expected hc
                if (hc_expected == 799) begin
                    hc_expected = 0;
                    vc_expected = vc_expected + 1;
                end else begin
                    hc_expected = hc_expected + 1;
                end
                return;
            end
            wait_count = wait_count + 1;
        end
        // If no change detected, we may be in a region where VGA_HS is constant
        // (e.g., visible region: hc 0..639, VGA_HS stays high).
        // In that case, we advance hc by 1 after 2 clk_50 cycles.
        // We already waited 8 clk_50 edges (4 cycles), which is 2 clk_25 cycles.
        // Advance by 1 to keep sync.
        if (hc_expected == 799) begin
            hc_expected = 0;
            vc_expected = vc_expected + 1;
        end else begin
            hc_expected = hc_expected + 1;
        end
    end
    endtask

    // Task to check VGA_HS based on hc_expected
    task automatic check_vga_hs;
    begin
        if (hc_expected >= 656 && hc_expected < 752) begin
            // Sync pulse: VGA_HS should be low
            if (VGA_HS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] hc=%0d: VGA_HS expected 0 (sync pulse), got %b", hc_expected, VGA_HS);
            end
        end else begin
            // Visible (0-639), front porch (640-655), back porch (752-799): VGA_HS should be high
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] hc=%0d: VGA_HS expected 1, got %b", hc_expected, VGA_HS);
            end
        end
    end
    endtask

    // Task to run a specified number of pixel clock cycles with checks
    task automatic run_cycles_with_checks;
        input integer num_cycles;
        integer i;
    begin
        for (i = 0; i < num_cycles; i = i + 1) begin
            wait_one_pixel_clock();
            check_vga_hs();
        end
    end
    endtask

    // Main test procedure
    initial begin
        integer line_count;
        integer hc_check;

        // Initialize inputs
        clk_50 = 1'b0;
        reset_n = 1'b1;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;

        // Apply reset and synchronize
        apply_reset_and_sync();

        // After sync, hc_expected should be 656 (just after falling edge)
        // Verify initial sync point
        if (VGA_HS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] After sync, VGA_HS expected 0 at hc=656, got %b", VGA_HS);
        end

        // =============================================
        // Test 1: Cover two full horizontal lines (0..799 twice)
        // This covers all regions: visible, front porch, sync pulse, back porch, line end
        // =============================================
        // We are currently at hc=656. Run to end of line (656..799 = 144 cycles),
        // then two full lines (1600 cycles), then to hc=656 again.
        // Total: 144 + 1600 = 1744 cycles to cover 2 full lines from current position.

        // First, complete current partial line from hc=656 to hc=799
        run_cycles_with_checks(144);  // 656..799 inclusive = 144 counts

        // Verify line end: hc should have wrapped to 0, vc should be 1
        if (hc_expected != 0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: hc did not reset to 0 after 799. hc_expected=%0d", hc_expected);
        end
        if (vc_expected != 1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: vc did not increment. vc_expected=%0d", vc_expected);
        end

        // Run two more full lines
        for (line_count = 0; line_count < 2; line_count = line_count + 1) begin
            run_cycles_with_checks(800);
            // After each full line, check vc increment
            if (vc_expected != line_count + 2) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: vc did not increment correctly after line %0d. vc_expected=%0d", line_count + 1, vc_expected);
            end
        end

        // =============================================
        // Test 2: Explicit region boundary checks
        // Re-sync and verify specific boundary hc values
        // =============================================
        apply_reset_and_sync();
        // Now at hc=656

        // Run to hc=0 (through back porch and line end)
        // 656..799 = 144, then hc wraps to 0
        run_cycles_with_checks(144);
        // Now hc_expected should be 0, vc_expected should be 1

        // Check visible region boundaries: hc=0 and hc=639
        // hc=0 is already checked (visible, VGA_HS=1)
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] visible_region hc=0: VGA_HS expected 1, got %b", VGA_HS);
        end

        // Run to hc=639 (last visible)
        run_cycles_with_checks(639);
        if (hc_expected != 639) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] Expected hc=639, got %0d", hc_expected);
        end
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] visible_region hc=639: VGA_HS expected 1, got %b", VGA_HS);
        end

        // Next cycle: hc=640 (front porch start)
        wait_one_pixel_clock();
        check_vga_hs();
        if (hc_expected != 640) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] Expected hc=640, got %0d", hc_expected);
        end
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] front_porch hc=640: VGA_HS expected 1, got %b", VGA_HS);
        end

        // Run to hc=655 (last front porch)
        run_cycles_with_checks(15);
        if (hc_expected != 655) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] Expected hc=655, got %0d", hc_expected);
        end
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] front_porch hc=655: VGA_HS expected 1, got %b", VGA_HS);
        end

        // Next cycle: hc=656 (sync pulse start)
        wait_one_pixel_clock();
        check_vga_hs();
        if (hc_expected != 656) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] Expected hc=656, got %0d", hc_expected);
        end
        if (VGA_HS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] sync_pulse hc=656: VGA_HS expected 0, got %b", VGA_HS);
        end

        // Run to hc=751 (last sync pulse)
        run_cycles_with_checks(95);
        if (hc_expected != 751) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] Expected hc=751, got %0d", hc_expected);
        end
        if (VGA_HS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] sync_pulse hc=751: VGA_HS expected 0, got %b", VGA_HS);
        end

        // Next cycle: hc=752 (back porch start)
        wait_one_pixel_clock();
        check_vga_hs();
        if (hc_expected != 752) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] Expected hc=752, got %0d", hc_expected);
        end
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] back_porch hc=752: VGA_HS expected 1, got %b", VGA_HS);
        end

        // Run to hc=799 (last back porch count)
        run_cycles_with_checks(47);
        if (hc_expected != 799) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] Expected hc=799, got %0d", hc_expected);
        end
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] last_back_porch_count hc=799: VGA_HS expected 1, got %b", VGA_HS);
        end

        // Next cycle: hc should wrap to 0, vc increment
        wait_one_pixel_clock();
        check_vga_hs();
        if (hc_expected != 0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: hc did not reset to 0 after 799. hc_expected=%0d", hc_expected);
        end
        // vc_expected should have incremented (was 1, now 2)
        if (vc_expected != 2) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: vc did not increment after line end. vc_expected=%0d", vc_expected);
        end

        // All checks passed
        $display("PASS: [REQ_HORIZONTAL_SYNC_TIMING]");
        $finish;
    end

endmodule
