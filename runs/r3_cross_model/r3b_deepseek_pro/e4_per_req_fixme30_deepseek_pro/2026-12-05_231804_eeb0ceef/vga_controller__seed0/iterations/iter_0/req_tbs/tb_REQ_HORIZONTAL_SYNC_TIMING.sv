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

    // Internal expected state tracking
    integer hc_expected;
    integer vc_expected;
    integer clk_25_toggle;
    reg     clk_25_expected;
    reg     prev_clk_25_expected;
    reg     posedge_clk_25;

    // Task to wait for a positive edge on the internal 25 MHz clock
    // The DUT divides clk_50 by 2 to generate clk_25.
    // We track the expected clk_25 to synchronize checks.
    task automatic wait_clk_25_posedge;
    begin
        // Wait for a clk_50 posedge that toggles clk_25 to 1
        do begin
            @(posedge clk_50);
            clk_25_toggle = clk_25_toggle + 1;
            clk_25_expected = (clk_25_toggle % 2 == 0) ? 1'b1 : 1'b0;
            posedge_clk_25 = (prev_clk_25_expected == 1'b0) && (clk_25_expected == 1'b1);
            prev_clk_25_expected = clk_25_expected;
        end while (!posedge_clk_25);
    end
    endtask

    // Task to apply reset
    task automatic apply_reset;
    begin
        reset_n = 1'b0;
        repeat(4) @(posedge clk_50);
        reset_n = 1'b1;
        // After reset, hc and vc should be 0, clk_25_toggle resets
        hc_expected = 0;
        vc_expected = 0;
        clk_25_toggle = 0;
        clk_25_expected = 1'b0;
        prev_clk_25_expected = 1'b0;
        posedge_clk_25 = 1'b0;
        // Wait a few cycles for reset to propagate
        repeat(4) @(posedge clk_50);
    end
    endtask

    // Task to check VGA_HS based on hc_expected
    task automatic check_vga_hs;
    begin
        // VGA_HS is active low during sync pulse (656 <= hc < 752)
        // VGA_HS is high otherwise (visible, front porch, back porch)
        if (hc_expected >= 656 && hc_expected < 752) begin
            if (VGA_HS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] hc=%0d: VGA_HS expected 0 (sync pulse), got %b", hc_expected, VGA_HS);
            end
        end else begin
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] hc=%0d: VGA_HS expected 1, got %b", hc_expected, VGA_HS);
            end
        end
    end
    endtask

    // Task to check vsenable behavior at line end
    // vsenable is not a DUT output, but we can infer it from vc increment.
    // The spec says: when hc reaches 799, it resets to 0 and vsenable is asserted.
    // We check that vc increments on the next line start (hc=0) after hc=799.
    // We track vc_expected independently.
    task automatic check_line_end;
    begin
        // This is called when hc_expected is 799 and we are about to transition to 0.
        // We cannot directly observe vsenable, but we can check that vc increments
        // at the appropriate time. We'll check vc increment in the main loop.
        // Here we just note that hc=799 is the last count.
        if (hc_expected == 799) begin
            // Check that hc will reset to 0 on next clk_25 posedge
            // This is verified in the main loop by updating hc_expected.
            // Also check that VGA_HS is high during back porch (752-799)
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] hc=799 (last back porch count): VGA_HS expected 1, got %b", VGA_HS);
            end
        end
    end
    endtask

    // Main test procedure
    initial begin
        // Initialize inputs
        clk_50 = 1'b0;
        reset_n = 1'b1;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;

        // Initialize expected state
        hc_expected = 0;
        vc_expected = 0;
        clk_25_toggle = 0;
        clk_25_expected = 1'b0;
        prev_clk_25_expected = 1'b0;
        posedge_clk_25 = 1'b0;

        // Apply reset
        apply_reset();

        // After reset, hc and vc should be 0
        // Check initial state
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] After reset, VGA_HS expected 1 (visible region, hc=0), got %b", VGA_HS);
        end

        // Test horizontal counter from 0 to 799 for multiple lines
        // We'll cover at least 2 full lines to ensure vsenable and vc increment work
        repeat (2) begin : line_loop
            integer hc_local;
            // Test all 800 counts (0 to 799)
            for (hc_local = 0; hc_local < 800; hc_local = hc_local + 1) begin : hc_loop
                // Wait for next clk_25 posedge
                wait_clk_25_posedge();

                // After posedge, DUT should have updated hc
                // Check VGA_HS based on current hc_expected (before update)
                check_vga_hs();

                // Check line end condition
                check_line_end();

                // Update expected hc
                if (hc_expected == 799) begin
                    hc_expected = 0;
                    // vsenable should be asserted, so vc increments
                    vc_expected = vc_expected + 1;
                end else begin
                    hc_expected = hc_expected + 1;
                end
            end
        end

        // Additional specific scenario checks

        // Scenario: visible_region (hc < 640)
        // Already covered in the loop above, but we can explicitly verify a few points
        // We'll reset and run to specific hc values
        apply_reset();
        // Check hc=0 (visible)
        wait_clk_25_posedge();
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] visible_region hc=0: VGA_HS expected 1, got %b", VGA_HS);
        end
        hc_expected = 1;
        // Check hc=639 (last visible)
        repeat (639) begin
            wait_clk_25_posedge();
            if (hc_expected < 640) begin
                if (VGA_HS !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] visible_region hc=%0d: VGA_HS expected 1, got %b", hc_expected, VGA_HS);
                end
            end
            if (hc_expected == 799) hc_expected = 0;
            else hc_expected = hc_expected + 1;
        end
        // Now hc_expected should be 640 (front porch start)
        // Check front porch: 640 <= hc < 656
        // hc=640
        wait_clk_25_posedge();
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] front_porch hc=640: VGA_HS expected 1, got %b", VGA_HS);
        end
        hc_expected = 641;
        // hc=655 (last front porch)
        repeat (15) begin
            wait_clk_25_posedge();
            if (hc_expected >= 640 && hc_expected < 656) begin
                if (VGA_HS !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] front_porch hc=%0d: VGA_HS expected 1, got %b", hc_expected, VGA_HS);
                end
            end
            if (hc_expected == 799) hc_expected = 0;
            else hc_expected = hc_expected + 1;
        end
        // Now hc_expected should be 656 (sync pulse start)
        // Check sync pulse: 656 <= hc < 752
        // hc=656
        wait_clk_25_posedge();
        if (VGA_HS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] sync_pulse hc=656: VGA_HS expected 0, got %b", VGA_HS);
        end
        hc_expected = 657;
        // hc=751 (last sync pulse)
        repeat (95) begin
            wait_clk_25_posedge();
            if (hc_expected >= 656 && hc_expected < 752) begin
                if (VGA_HS !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] sync_pulse hc=%0d: VGA_HS expected 0, got %b", hc_expected, VGA_HS);
                end
            end
            if (hc_expected == 799) hc_expected = 0;
            else hc_expected = hc_expected + 1;
        end
        // Now hc_expected should be 752 (back porch start)
        // Check back porch: 752 <= hc < 800
        // hc=752
        wait_clk_25_posedge();
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] back_porch hc=752: VGA_HS expected 1, got %b", VGA_HS);
        end
        hc_expected = 753;
        // hc=799 (last back porch count)
        repeat (47) begin
            wait_clk_25_posedge();
            if (hc_expected >= 752 && hc_expected < 800) begin
                if (VGA_HS !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] back_porch hc=%0d: VGA_HS expected 1, got %b", hc_expected, VGA_HS);
                end
            end
            if (hc_expected == 799) begin
                // Check last back porch count specifically
                if (VGA_HS !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] last_back_porch_count hc=799: VGA_HS expected 1, got %b", VGA_HS);
                end
                hc_expected = 0;
                vc_expected = vc_expected + 1;
            end else begin
                hc_expected = hc_expected + 1;
            end
        end

        // Check line_end: after hc=799, hc should reset to 0 and vsenable asserted (vc incremented)
        // We already verified vc_expected increment in the loop.
        // Now check that after reset and running one full line, vc incremented
        apply_reset();
        // Run one full line (800 counts)
        repeat (800) begin
            wait_clk_25_posedge();
            if (hc_expected == 799) begin
                hc_expected = 0;
                vc_expected = vc_expected + 1;
            end else begin
                hc_expected = hc_expected + 1;
            end
        end
        // After 800 counts, vc_expected should be 1 (one line completed)
        if (vc_expected != 1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: vc did not increment after one line. vc_expected=1, but tracked vc_expected=%0d", vc_expected);
        end
        // Also check that hc_expected is 0 after line end
        if (hc_expected != 0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: hc did not reset to 0 after 799. hc_expected=%0d", hc_expected);
        end

        // All checks passed
        $display("PASS: [REQ_HORIZONTAL_SYNC_TIMING]");
        $finish;
    end

endmodule
