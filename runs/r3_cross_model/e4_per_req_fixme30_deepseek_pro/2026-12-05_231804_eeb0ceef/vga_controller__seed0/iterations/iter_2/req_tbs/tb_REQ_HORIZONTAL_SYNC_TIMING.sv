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

    // Local 25 MHz reference clock (clk_50 divided by 2)
    reg clk_25_ref;
    reg clk_25_toggle;

    // Expected state tracking
    integer hc_expected;
    integer vc_expected;

    // Generate clk_25_ref by dividing clk_50 by 2
    // This matches the DUT's internal clock division
    initial begin
        clk_25_toggle = 1'b0;
        clk_25_ref = 1'b0;
    end

    always @(posedge clk_50) begin
        clk_25_toggle = ~clk_25_toggle;
        if (clk_25_toggle)
            clk_25_ref = ~clk_25_ref;
    end

    // Clock generation: 50 MHz, period = 20 ns
    always #10 clk_50 = ~clk_50;

    // Task to apply reset and initialize expected counters
    task automatic apply_reset;
    begin
        reset_n = 1'b0;
        // Hold reset for several clk_50 cycles
        repeat(16) @(posedge clk_50);
        reset_n = 1'b1;
        // After reset deassertion, DUT internal hc and vc start at 0
        // Wait for the first clk_25_ref posedge to align
        @(posedge clk_25_ref);
        hc_expected = 0;
        vc_expected = 0;
    end
    endtask

    // Task to advance one pixel clock (clk_25) cycle and update expected counters
    task automatic advance_pixel_clock;
    begin
        @(posedge clk_25_ref);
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
            // Sync pulse region: VGA_HS should be low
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
            advance_pixel_clock();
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

        // Wait for clk_25_ref to stabilize
        repeat(4) @(posedge clk_50);

        // Apply reset and initialize expected counters
        apply_reset();

        // Verify initial state: hc=0, VGA_HS should be high (visible region)
        if (hc_expected != 0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] After reset, expected hc=0, got %0d", hc_expected);
        end
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] After reset at hc=0: VGA_HS expected 1, got %b", VGA_HS);
        end

        // =============================================
        // Test 1: Cover two full horizontal lines (0..799 twice)
        // This covers all regions: visible, front porch, sync pulse, back porch, line end
        // =============================================
        for (line_count = 0; line_count < 2; line_count = line_count + 1) begin
            run_cycles_with_checks(800);
            // After each full line, verify hc wrapped to 0 and vc incremented
            if (hc_expected != 0) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: hc did not reset to 0 after line %0d. hc_expected=%0d", line_count, hc_expected);
            end
            if (vc_expected != line_count + 1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: vc did not increment correctly after line %0d. vc_expected=%0d", line_count, vc_expected);
            end
        end

        // =============================================
        // Test 2: Explicit region boundary checks
        // Re-apply reset and verify specific boundary hc values
        // =============================================
        apply_reset();

        // Check visible region boundaries: hc=0 and hc=639
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] visible_region hc=0: VGA_HS expected 1, got %b", VGA_HS);
        end

        // Run to hc=639 (last visible pixel)
        run_cycles_with_checks(639);
        if (hc_expected != 639) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] Expected hc=639, got %0d", hc_expected);
        end
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] visible_region hc=639: VGA_HS expected 1, got %b", VGA_HS);
        end

        // Next cycle: hc=640 (front porch start)
        advance_pixel_clock();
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
        advance_pixel_clock();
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
        advance_pixel_clock();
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
        advance_pixel_clock();
        check_vga_hs();
        if (hc_expected != 0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: hc did not reset to 0 after 799. hc_expected=%0d", hc_expected);
        end
        // vc_expected should have incremented (was 0, now 1)
        if (vc_expected != 1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: vc did not increment after line end. vc_expected=%0d", vc_expected);
        end

        // All checks passed
        $display("PASS: [REQ_HORIZONTAL_SYNC_TIMING]");
        $finish;
    end

endmodule
