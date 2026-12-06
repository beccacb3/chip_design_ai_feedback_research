module tb_REQ_VERTICAL_SYNC_TIMING;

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

    // Clock generation: 50 MHz -> period 20 ns
    always #10 clk_50 = ~clk_50;

    // Internal state tracking
    integer hc_expected;
    integer vc_expected;
    integer clk_25_toggle;
    reg     clk_25_expected;
    reg     vsenable_expected;
    reg     vidon_expected;
    reg     VGA_VS_expected;
    reg     VGA_HS_expected;

    // Horizontal timing constants (in 25 MHz clock cycles)
    localparam H_VISIBLE      = 640;
    localparam H_FRONT_PORCH  = 16;
    localparam H_SYNC_PULSE   = 96;
    localparam H_BACK_PORCH   = 48;
    localparam H_TOTAL        = H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE + H_BACK_PORCH; // 800

    // Vertical timing constants (in lines)
    localparam V_VISIBLE      = 480;
    localparam V_FRONT_PORCH  = 11;
    localparam V_SYNC_PULSE   = 2;
    localparam V_BACK_PORCH   = 31;
    localparam V_TOTAL        = V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE + V_BACK_PORCH; // 524

    // Task to advance one 25 MHz clock cycle (two 50 MHz cycles)
    task automatic advance_25mhz_cycle;
        @(posedge clk_50);
        @(posedge clk_50);
    endtask

    // Task to advance N 25 MHz cycles
    task automatic advance_25mhz_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i = i + 1) begin
            advance_25mhz_cycle();
        end
    endtask

    // Task to advance to the start of a new frame (vc=0, hc=0)
    task automatic advance_to_frame_start;
        // We need to wait until we see vc reset to 0.
        // The easiest way: wait for VGA_VS to go low (sync pulse) and then high (back porch),
        // then wait until the end of the back porch.
        // But we can also just wait for a specific number of cycles from a known state.
        // Since we track expected hc/vc, we can advance until expected vc becomes 0 and hc becomes 0.
        // However, after reset, we start at hc=0, vc=0. So we can just reset.
        // For mid-test, we can advance until the end of the frame.
        // We'll implement a robust method: wait for VGA_VS posedge (end of sync pulse),
        // then wait V_BACK_PORCH lines + H_TOTAL cycles to reach hc=0, vc=0.
        // But we need to be careful about the exact timing.
        // Simpler: just reset the DUT.
        reset_n = 1'b0;
        advance_25mhz_cycles(4);
        reset_n = 1'b1;
        advance_25mhz_cycles(4);
        // After reset, hc=0, vc=0, clk_25=0
        hc_expected = 0;
        vc_expected = 0;
        clk_25_toggle = 0;
        clk_25_expected = 1'b0;
    endtask

    // Task to update expected state after one 25 MHz cycle
    task automatic update_expected_state;
        // Toggle clk_25
        clk_25_toggle = clk_25_toggle + 1;
        if (clk_25_toggle % 2 == 1) begin
            clk_25_expected = ~clk_25_expected;
        end

        // On rising edge of clk_25 (when clk_25_expected transitions to 1)
        if (clk_25_expected == 1'b1 && clk_25_toggle % 2 == 1) begin
            // hc increments
            if (hc_expected < H_TOTAL - 1) begin
                hc_expected = hc_expected + 1;
            end else begin
                hc_expected = 0;
                // vsenable is high when hc reaches H_TOTAL-1? 
                // According to typical VGA controller, vsenable is asserted at the end of the line.
                // Let's derive from specification: "vsenable enables increment of vc once hc completes a full cycle"
                // So when hc resets to 0, vc increments if vsenable was high.
                // We need to know when vsenable is high. Typically vsenable = (hc == H_TOTAL-1).
                // We'll assume vsenable is high at the last count of hc.
                if (vc_expected < V_TOTAL - 1) begin
                    vc_expected = vc_expected + 1;
                end else begin
                    vc_expected = 0;
                end
            end
        end

        // Update expected VGA_VS based on vc
        // VGA_VS is high during visible, front porch, back porch.
        // VGA_VS is low during sync pulse (491 <= vc < 493).
        // Note: vc is the counter value *after* the update on this cycle.
        // The DUT likely updates VGA_VS combinationally based on vc.
        // We'll compute expected VGA_VS based on current vc_expected.
        if (vc_expected >= 491 && vc_expected < 493) begin
            VGA_VS_expected = 1'b0;
        end else begin
            VGA_VS_expected = 1'b1;
        end

        // Update expected VGA_HS based on hc
        // Horizontal sync: low during sync pulse (typically hc >= 656 and hc < 752)
        // H_VISIBLE=640, H_FRONT_PORCH=16 -> front porch: 640 to 655
        // H_SYNC_PULSE=96 -> sync: 656 to 751
        // H_BACK_PORCH=48 -> back porch: 752 to 799
        if (hc_expected >= 656 && hc_expected < 752) begin
            VGA_HS_expected = 1'b0;
        end else begin
            VGA_HS_expected = 1'b1;
        end
    endtask

    // Task to check VGA_VS against expected value
    task automatic check_vga_vs(input string scenario);
        if (VGA_VS !== VGA_VS_expected) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Scenario %s: VGA_VS mismatch at hc=%0d, vc=%0d. Expected %b, got %b",
                   scenario, hc_expected, vc_expected, VGA_VS_expected, VGA_VS);
        end
    endtask

    // Task to check VGA_HS against expected value
    task automatic check_vga_hs(input string scenario);
        if (VGA_HS !== VGA_HS_expected) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Scenario %s: VGA_HS mismatch at hc=%0d, vc=%0d. Expected %b, got %b",
                   scenario, hc_expected, vc_expected, VGA_HS_expected, VGA_HS);
        end
    endtask

    // Task to run a complete frame and check all VGA_VS values
    task automatic run_frame_and_check;
        integer line;
        integer cycle;
        begin
            // We assume we start at hc=0, vc=0
            for (line = 0; line < V_TOTAL; line = line + 1) begin
                for (cycle = 0; cycle < H_TOTAL; cycle = cycle + 1) begin
                    // Check VGA_VS at this cycle
                    check_vga_vs("frame_check");
                    check_vga_hs("frame_check");
                    // Advance one 25 MHz cycle
                    advance_25mhz_cycle();
                    update_expected_state();
                end
            end
        end
    endtask

    // =========================================================================
    // Test procedure
    // =========================================================================
    initial begin
        // Initialize inputs
        reset_n = 1'b0;
        clk_50 = 1'b0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;

        // Initialize expected state
        hc_expected = 0;
        vc_expected = 0;
        clk_25_toggle = 0;
        clk_25_expected = 1'b0;
        VGA_VS_expected = 1'b1; // vc=0 is in visible region, so high
        VGA_HS_expected = 1'b1; // hc=0 is in visible region, so high

        // Apply reset
        advance_25mhz_cycles(10);
        reset_n = 1'b1;
        advance_25mhz_cycles(4);
        // After reset, hc=0, vc=0, clk_25=0
        hc_expected = 0;
        vc_expected = 0;
        clk_25_toggle = 0;
        clk_25_expected = 1'b0;
        VGA_VS_expected = 1'b1;
        VGA_HS_expected = 1'b1;

        // =====================================================================
        // Scenario: visible_region (vc < 480)
        // =====================================================================
        $display("Testing visible_region (vc < 480)");
        // We are at vc=0, which is visible. Check a few lines.
        begin
            integer line;
            for (line = 0; line < 5; line = line + 1) begin
                // Check a few cycles in this line
                repeat(10) begin
                    check_vga_vs("visible_region");
                    advance_25mhz_cycle();
                    update_expected_state();
                end
                // Skip to end of line
                while (hc_expected != 0) begin
                    advance_25mhz_cycle();
                    update_expected_state();
                end
                // Now hc=0, vc incremented
            end
        end

        // =====================================================================
        // Scenario: front_porch (480 <= vc < 491)
        // =====================================================================
        $display("Testing front_porch (480 <= vc < 491)");
        // Advance to vc=480
        while (vc_expected < 480) begin
            advance_25mhz_cycle();
            update_expected_state();
        end
        // Now vc should be 480, check VGA_VS is high
        check_vga_vs("front_porch_start");
        // Advance through front porch lines
        begin
            integer line;
            for (line = 480; line < 491; line = line + 1) begin
                // Check a few cycles
                repeat(5) begin
                    check_vga_vs("front_porch");
                    advance_25mhz_cycle();
                    update_expected_state();
                end
                // Skip to end of line
                while (hc_expected != 0) begin
                    advance_25mhz_cycle();
                    update_expected_state();
                end
            end
        end

        // =====================================================================
        // Scenario: sync_pulse (491 <= vc < 493)
        // =====================================================================
        $display("Testing sync_pulse (491 <= vc < 493)");
        // We should be at vc=491 now
        if (vc_expected != 491) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Expected vc=491, got vc=%0d", vc_expected);
        end
        // Check VGA_VS is low
        check_vga_vs("sync_pulse_start");
        // Advance through sync pulse lines
        begin
            integer line;
            for (line = 491; line < 493; line = line + 1) begin
                repeat(5) begin
                    check_vga_vs("sync_pulse");
                    advance_25mhz_cycle();
                    update_expected_state();
                end
                // Skip to end of line
                while (hc_expected != 0) begin
                    advance_25mhz_cycle();
                    update_expected_state();
                end
            end
        end

        // =====================================================================
        // Scenario: back_porch (493 <= vc < 524)
        // =====================================================================
        $display("Testing back_porch (493 <= vc < 524)");
        // We should be at vc=493 now
        if (vc_expected != 493) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Expected vc=493, got vc=%0d", vc_expected);
        end
        // Check VGA_VS is high again
        check_vga_vs("back_porch_start");
        // Advance through back porch lines
        begin
            integer line;
            for (line = 493; line < 524; line = line + 1) begin
                repeat(5) begin
                    check_vga_vs("back_porch");
                    advance_25mhz_cycle();
                    update_expected_state();
                end
                // Skip to end of line
                while (hc_expected != 0) begin
                    advance_25mhz_cycle();
                    update_expected_state();
                end
            end
        end

        // =====================================================================
        // Scenario: frame_end (vc reaches 523, then resets to 0)
        // =====================================================================
        $display("Testing frame_end (vc=523 reset to 0)");
        // We should be at vc=524? No, after back porch ends at vc=523, next increment resets to 0.
        // Actually, V_TOTAL = 524, so vc goes from 0 to 523, then resets to 0.
        // We just finished line 523 (the last back porch line). After that line, vc should reset to 0.
        // Let's check current vc. It should be 0 after the last line completed.
        if (vc_expected != 0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Expected vc=0 after frame end, got vc=%0d", vc_expected);
        end
        // Check VGA_VS is high (visible region)
        check_vga_vs("frame_end_visible");

        // =====================================================================
        // Scenario: last_back_porch_count (explicitly check vc=523)
        // =====================================================================
        $display("Testing last_back_porch_count (vc=523)");
        // We need to get back to vc=523. Advance almost a full frame.
        // We are at vc=0. Advance to vc=523.
        while (vc_expected < 523) begin
            advance_25mhz_cycle();
            update_expected_state();
        end
        // Now we are at the start of line 523 (hc=0, vc=523)
        if (vc_expected != 523) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Expected vc=523, got vc=%0d", vc_expected);
        end
        // Check VGA_VS is high (back porch)
        check_vga_vs("last_back_porch_count");
        // Advance through the line
        while (hc_expected != 0) begin
            advance_25mhz_cycle();
            update_expected_state();
        end
        // After this line, vc should reset to 0
        if (vc_expected != 0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] After vc=523, expected vc=0, got vc=%0d", vc_expected);
        end
        check_vga_vs("after_last_back_porch");

        // =====================================================================
        // Additional comprehensive check: run a full frame and verify every cycle
        // =====================================================================
        $display("Running full frame comprehensive check");
        // Reset to known state
        advance_to_frame_start();
        run_frame_and_check();

        // =====================================================================
        // All tests passed
        // =====================================================================
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        $finish;
    end

endmodule
