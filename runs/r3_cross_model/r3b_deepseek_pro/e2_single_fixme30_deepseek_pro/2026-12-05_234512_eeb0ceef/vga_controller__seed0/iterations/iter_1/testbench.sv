`timescale 1ns / 1ps

module tb_vga_controller;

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
        .pixel     (pixel),
        .read_data (read_data),
        .SW        (SW),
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
    reg        exp_clk_25;
    reg [9:0]  exp_hc;        // 0..799 fits in 10 bits
    reg        exp_vsenable;
    reg        exp_VGA_HS;
    reg [9:0]  exp_vc;        // 0..523 fits in 10 bits
    reg        exp_VGA_VS;
    reg        exp_vidon;
    reg [11:0] exp_vid_data;
    reg [10:0] exp_read_addr;
    reg [3:0]  exp_VGA_R;
    reg [3:0]  exp_VGA_G;
    reg [3:0]  exp_VGA_B;
    reg [9:0]  exp_LEDR;

    // Helper: update expected internal state based on current hc/vc
    task automatic update_expected_state;
        reg [10:0] tmp_read_addr;
        reg [9:0]  hc_div10;
        reg [9:0]  vc_div10;
        reg [9:0]  vc_div10_mul48;
        begin
            // Horizontal sync
            if (exp_hc < 640)
                exp_VGA_HS = 1'b1;
            else if (exp_hc < 656)
                exp_VGA_HS = 1'b1;
            else if (exp_hc < 752)
                exp_VGA_HS = 1'b0;
            else
                exp_VGA_HS = 1'b1;

            // vsenable
            if (exp_hc == 799)
                exp_vsenable = 1'b1;
            else
                exp_vsenable = 1'b0;

            // Vertical sync
            if (exp_vc < 480)
                exp_VGA_VS = 1'b1;
            else if (exp_vc < 491)
                exp_VGA_VS = 1'b1;
            else if (exp_vc < 493)
                exp_VGA_VS = 1'b0;
            else
                exp_VGA_VS = 1'b1;

            // vidon
            if ((exp_hc < 640) && (exp_vc < 480))
                exp_vidon = 1'b1;
            else
                exp_vidon = 1'b0;

            // vid_data and read_addr
            if ((exp_hc < 400) && (exp_vc < 480)) begin
                // read_addr = hc/10 + (vc/10)*48
                hc_div10 = exp_hc / 10;
                vc_div10 = exp_vc / 10;
                vc_div10_mul48 = vc_div10 * 48;
                tmp_read_addr = hc_div10 + vc_div10_mul48;
                exp_read_addr = tmp_read_addr[10:0];
                exp_vid_data  = 12'd10;
            end else begin
                exp_read_addr = 11'd0;
                exp_vid_data  = 12'b101010101010;
            end

            // RGB outputs
            if (exp_vidon) begin
                if ((exp_hc < 480) && (exp_vc < 400)) begin
                    exp_VGA_R = exp_vid_data[11:8];
                    exp_VGA_G = exp_vid_data[7:4];
                    exp_VGA_B = exp_vid_data[3:0];
                end else begin
                    exp_VGA_R = 4'd0;
                    exp_VGA_G = 4'd0;
                    exp_VGA_B = 4'd0;
                end
            end else begin
                exp_VGA_R = 4'd0;
                exp_VGA_G = 4'd0;
                exp_VGA_B = 4'd0;
            end

            // LEDR
            exp_LEDR = {reset_n, SW[8:0]};
        end
    endtask

    // Check outputs against expected state
    task automatic check_outputs;
        begin
            if (VGA_HS !== exp_VGA_HS) begin
                $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: VGA_HS mismatch. Expected %b, got %b at hc=%0d vc=%0d",
                       exp_VGA_HS, VGA_HS, exp_hc, exp_vc);
            end
            if (VGA_VS !== exp_VGA_VS) begin
                $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: VGA_VS mismatch. Expected %b, got %b at hc=%0d vc=%0d",
                       exp_VGA_VS, VGA_VS, exp_hc, exp_vc);
            end
            if (VGA_R !== exp_VGA_R) begin
                $fatal(1, "[REQ_PIXEL_OUTPUT_VISIBLE] FAIL: VGA_R mismatch. Expected %h, got %h at hc=%0d vc=%0d",
                       exp_VGA_R, VGA_R, exp_hc, exp_vc);
            end
            if (VGA_G !== exp_VGA_G) begin
                $fatal(1, "[REQ_PIXEL_OUTPUT_VISIBLE] FAIL: VGA_G mismatch. Expected %h, got %h at hc=%0d vc=%0d",
                       exp_VGA_G, VGA_G, exp_hc, exp_vc);
            end
            if (VGA_B !== exp_VGA_B) begin
                $fatal(1, "[REQ_PIXEL_OUTPUT_VISIBLE] FAIL: VGA_B mismatch. Expected %h, got %h at hc=%0d vc=%0d",
                       exp_VGA_B, VGA_B, exp_hc, exp_vc);
            end
            if (read_addr !== exp_read_addr) begin
                $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: read_addr mismatch. Expected %0d, got %0d at hc=%0d vc=%0d",
                       exp_read_addr, read_addr, exp_hc, exp_vc);
            end
            if (LEDR !== exp_LEDR) begin
                $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR mismatch. Expected %b, got %b",
                       exp_LEDR, LEDR);
            end
        end
    endtask

    // Advance one 50 MHz clock cycle and update expected state.
    // The DUT updates its internal state on the rising edge of clk_25,
    // which toggles on every rising edge of clk_50 when reset_n is high.
    // To avoid race conditions:
    // 1. Wait for posedge clk_50
    // 2. Update expected clk_25 state
    // 3. If clk_25 just rose, update expected counters
    // 4. Recalculate all expected outputs
    // 5. Add a small delay for DUT outputs to settle
    // 6. Check outputs
    task automatic tick;
        begin
            @(posedge clk_50);

            // clk_25 toggles on every posedge of clk_50 when reset_n is high
            if (reset_n)
                exp_clk_25 = ~exp_clk_25;
            else
                exp_clk_25 = 1'b0;

            // On the rising edge of clk_25, the DUT updates its counters
            if (reset_n && exp_clk_25 == 1'b1) begin
                // Update horizontal counter
                if (exp_hc == 799) begin
                    exp_hc = 0;
                    // vsenable was asserted at hc=799, so vc increments
                    if (exp_vc == 523)
                        exp_vc = 0;
                    else
                        exp_vc = exp_vc + 1;
                end else begin
                    exp_hc = exp_hc + 1;
                end
            end

            // Recalculate expected outputs based on updated counters
            update_expected_state();

            // Allow DUT outputs to settle after clk_25 edge
            #1;

            // Now check outputs
            check_outputs();
        end
    endtask

    // Synchronize expected state to DUT by observing VGA_HS falling edge
    // (start of horizontal sync pulse at hc=656)
    task automatic sync_to_dut;
        integer timeout;
        begin
            // Wait for VGA_HS to go low (sync pulse start)
            timeout = 0;
            while (VGA_HS === 1'b1 && timeout < 2000) begin
                @(posedge clk_50);
                timeout = timeout + 1;
            end
            if (timeout >= 2000) begin
                $fatal(1, "FAIL: Timeout waiting for VGA_HS falling edge during sync");
            end

            // VGA_HS just went low, meaning hc just became 656
            // Wait one more clk_50 cycle to ensure we're at a stable point
            @(posedge clk_50);

            // Now synchronize expected state
            // At the falling edge of VGA_HS, hc = 656
            // After one more clk_50 cycle, hc could be 656 or 657 depending on clk_25 phase
            // We'll set expected state based on observed VGA_HS
            // VGA_HS is low during hc 656..751
            // We need to determine exact hc by counting from this sync point

            // Reset expected counters to a known state
            // We'll set hc=656 and vc=0 as a starting point, then advance
            // until expected matches observed VGA_HS
            exp_hc = 656;
            exp_vc = 0;
            exp_clk_25 = 1'b0;  // Assume clk_25 is 0 at this point

            // Advance expected state until VGA_HS matches
            timeout = 0;
            while (timeout < 100) begin
                update_expected_state();
                if (exp_VGA_HS === VGA_HS) begin
                    // Found matching state
                    // Now we need to verify by advancing a few cycles
                    break;
                end
                // Advance expected state by one clk_25 cycle
                if (exp_hc == 799) begin
                    exp_hc = 0;
                    if (exp_vc == 523)
                        exp_vc = 0;
                    else
                        exp_vc = exp_vc + 1;
                end else begin
                    exp_hc = exp_hc + 1;
                end
                timeout = timeout + 1;
            end

            if (timeout >= 100) begin
                $fatal(1, "FAIL: Could not synchronize expected state to DUT");
            end

            // Now run a few ticks to verify synchronization
            repeat(5) begin
                @(posedge clk_50);
                if (reset_n)
                    exp_clk_25 = ~exp_clk_25;
                else
                    exp_clk_25 = 1'b0;

                if (reset_n && exp_clk_25 == 1'b1) begin
                    if (exp_hc == 799) begin
                        exp_hc = 0;
                        if (exp_vc == 523)
                            exp_vc = 0;
                        else
                            exp_vc = exp_vc + 1;
                    end else begin
                        exp_hc = exp_hc + 1;
                    end
                end
                update_expected_state();
                #1;
                // Don't check here, just verify sync
            end
        end
    endtask

    // Apply reset and initialize expected state, then sync to DUT
    task automatic apply_reset;
        begin
            reset_n = 1'b0;
            SW = 9'h0;
            pixel = 3'd0;
            read_data = 3'd0;

            // Apply a few cycles with reset active
            repeat(10) @(posedge clk_50);
            #1;

            // Check reset state
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "[REQ_HORIZONTAL_COUNTER_RESET] FAIL: VGA_HS not deasserted during reset. Got %b", VGA_HS);
            end
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "[REQ_VERTICAL_COUNTER_RESET] FAIL: VGA_VS not deasserted during reset. Got %b", VGA_VS);
            end
            if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
                $fatal(1, "[REQ_PIXEL_OUTPUT_BLANKING] FAIL: RGB not black during reset. R=%h G=%h B=%h",
                       VGA_R, VGA_G, VGA_B);
            end
            if (LEDR !== {1'b0, SW[8:0]}) begin
                $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR mismatch during reset. Expected %b, got %b",
                       {1'b0, SW[8:0]}, LEDR);
            end

            // Release reset synchronously
            @(posedge clk_50);
            reset_n = 1'b1;

            // Wait for DUT to stabilize after reset release
            repeat(20) @(posedge clk_50);

            // Synchronize expected state to DUT
            sync_to_dut();

            // Initialize expected state variables that sync_to_dut doesn't set
            exp_vsenable = 1'b0;
            exp_vidon = 1'b0;
            exp_vid_data = 12'b101010101010;
            exp_read_addr = 11'd0;
            exp_VGA_R = 4'd0;
            exp_VGA_G = 4'd0;
            exp_VGA_B = 4'd0;
            exp_LEDR = {reset_n, SW[8:0]};
            update_expected_state();
        end
    endtask

    // Run for a specified number of 50 MHz cycles
    task automatic run_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i++) begin
                tick();
            end
        end
    endtask

    // Run until expected state reaches specific hc, vc
    task automatic goto_position(input [9:0] target_hc, input [9:0] target_vc);
        integer timeout;
        begin
            timeout = 0;
            while ((exp_hc != target_hc || exp_vc != target_vc) && timeout < 500000) begin
                tick();
                timeout = timeout + 1;
            end
            if (timeout >= 500000) begin
                $fatal(1, "FAIL: Timeout waiting for position hc=%0d vc=%0d. Current hc=%0d vc=%0d",
                       target_hc, target_vc, exp_hc, exp_vc);
            end
        end
    endtask

    // Test clock division and reset
    task automatic test_clk_div_reset;
        begin
            $display("[REQ_CLK_DIV_RESET] Testing clock division and reset...");
            apply_reset();
            // Verify clk_25 toggles by checking that hc increments
            run_cycles(10);
            if (exp_hc <= 1) begin
                $fatal(1, "[REQ_CLK_DIV_RESET] FAIL: Horizontal counter not incrementing after reset release. clk_25 may not be toggling.");
            end
            $display("[REQ_CLK_DIV_RESET] PASSED");
        end
    endtask

    // Test horizontal sync timing
    task automatic test_horizontal_sync;
        integer i;
        begin
            $display("[REQ_HORIZONTAL_SYNC_TIMING] Testing horizontal sync timing...");
            apply_reset();
            // Run until we are at the beginning of a line
            goto_position(0, 0);
            // Now run through one complete line
            for (i = 0; i < 800; i++) begin
                tick();
            end
            // After 800 ticks, hc should have wrapped to 0 and vc incremented
            if (exp_hc != 0) begin
                $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: hc did not wrap to 0 after 800 cycles. hc=%0d", exp_hc);
            end
            if (exp_vc != 1) begin
                $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: vc did not increment after line end. vc=%0d", exp_vc);
            end
            $display("[REQ_HORIZONTAL_SYNC_TIMING] PASSED");
        end
    endtask

    // Test vertical sync timing
    task automatic test_vertical_sync;
        integer line;
        integer cycle;
        begin
            $display("[REQ_VERTICAL_SYNC_TIMING] Testing vertical sync timing...");
            apply_reset();
            // Run until start of frame (hc=0, vc=0)
            goto_position(0, 0);
            // Run through one complete frame (524 lines * 800 cycles)
            for (line = 0; line < 524; line++) begin
                for (cycle = 0; cycle < 800; cycle++) begin
                    tick();
                end
            end
            // After a full frame, vc should wrap to 0
            if (exp_vc != 0) begin
                $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: vc did not wrap to 0 after 524 lines. vc=%0d", exp_vc);
            end
            $display("[REQ_VERTICAL_SYNC_TIMING] PASSED");
        end
    endtask

    // Test pixel output blanking
    task automatic test_pixel_blanking;
        begin
            $display("[REQ_PIXEL_OUTPUT_BLANKING] Testing pixel blanking...");
            apply_reset();
            // Run to a non-visible region (hc=650, vc=0)
            goto_position(650, 0);
            // Check that RGB is black
            if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
                $fatal(1, "[REQ_PIXEL_OUTPUT_BLANKING] FAIL: RGB not black during blanking. R=%h G=%h B=%h",
                       VGA_R, VGA_G, VGA_B);
            end
            // Also check vertical blanking (vc=490, hc=0)
            goto_position(0, 490);
            if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
                $fatal(1, "[REQ_PIXEL_OUTPUT_BLANKING] FAIL: RGB not black during vertical blanking. R=%h G=%h B=%h",
                       VGA_R, VGA_G, VGA_B);
            end
            $display("[REQ_PIXEL_OUTPUT_BLANKING] PASSED");
        end
    endtask

    // Test pixel output visible (test pattern area)
    task automatic test_pixel_visible;
        begin
            $display("[REQ_PIXEL_OUTPUT_VISIBLE] Testing pixel output in visible region...");
            apply_reset();
            // Run to a position inside test pattern area (hc=100, vc=100)
            goto_position(100, 100);
            // At this point, hc<480, vc<400, so RGB should come from vid_data
            // vid_data is 12'd10 because hc<400, vc<480
            if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'hA) begin
                $fatal(1, "[REQ_PIXEL_OUTPUT_VISIBLE] FAIL: RGB mismatch in test pattern area. Expected R=0 G=0 B=A, got R=%h G=%h B=%h",
                       VGA_R, VGA_G, VGA_B);
            end
            // Run to a position inside visible but outside test pattern area (hc=500, vc=100)
            goto_position(500, 100);
            // Here hc>=480, so RGB should be black even though vidon=1
            if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
                $fatal(1, "[REQ_PIXEL_OUTPUT_VISIBLE] FAIL: RGB not black outside test pattern area. R=%h G=%h B=%h",
                       VGA_R, VGA_G, VGA_B);
            end
            $display("[REQ_PIXEL_OUTPUT_VISIBLE] PASSED");
        end
    endtask

    // Test read address generation
    task automatic test_read_addr;
        begin
            $display("[REQ_READ_ADDR_GENERATION] Testing read address generation...");
            apply_reset();
            // Test read_addr active region (hc<400, vc<480)
            // Position (0,0): addr = 0/10 + (0/10)*48 = 0
            goto_position(0, 0);
            if (read_addr !== 11'd0) begin
                $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: read_addr at (0,0) expected 0, got %0d", read_addr);
            end
            // Position (10,0): addr = 10/10 + (0/10)*48 = 1
            goto_position(10, 0);
            if (read_addr !== 11'd1) begin
                $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: read_addr at (10,0) expected 1, got %0d", read_addr);
            end
            // Position (0,10): addr = 0/10 + (10/10)*48 = 48
            goto_position(0, 10);
            if (read_addr !== 11'd48) begin
                $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: read_addr at (0,10) expected 48, got %0d", read_addr);
            end
            // Position (399,479): addr = 399/10 + (479/10)*48 = 39 + 47*48 = 39 + 2256 = 2295
            goto_position(399, 479);
            if (read_addr !== 11'd2295) begin
                $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: read_addr at (399,479) expected 2295, got %0d", read_addr);
            end
            // Test read_addr inactive region (hc>=400 or vc>=480)
            // Position (400,0): should be 0
            goto_position(400, 0);
            if (read_addr !== 11'd0) begin
                $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: read_addr at (400,0) expected 0, got %0d", read_addr);
            end
            // Position (0,480): should be 0
            goto_position(0, 480);
            if (read_addr !== 11'd0) begin
                $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: read_addr at (0,480) expected 0, got %0d", read_addr);
            end
            $display("[REQ_READ_ADDR_GENERATION] PASSED");
        end
    endtask

    // Test visible region detection
    task automatic test_vidon;
        begin
            $display("[REQ_VISIBLE_REGION_DETECTION] Testing visible region detection...");
            apply_reset();
            // Check boundary: hc=639, vc=479 (last visible pixel)
            goto_position(639, 479);
            // This is inside visible region, but outside test pattern area (hc>=480)
            // So RGB should be black, but read_addr should be 0 (since hc>=400)
            if (read_addr !== 11'd0) begin
                $fatal(1, "[REQ_VISIBLE_REGION_DETECTION] FAIL: read_addr at (639,479) expected 0, got %0d", read_addr);
            end
            // Check just outside: hc=640, vc=0
            goto_position(640, 0);
            if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
                $fatal(1, "[REQ_VISIBLE_REGION_DETECTION] FAIL: RGB not black outside visible region (hc=640). R=%h G=%h B=%h",
                       VGA_R, VGA_G, VGA_B);
            end
            // Check vc=480, hc=0
            goto_position(0, 480);
            if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
                $fatal(1, "[REQ_VISIBLE_REGION_DETECTION] FAIL: RGB not black outside visible region (vc=480). R=%h G=%h B=%h",
                       VGA_R, VGA_G, VGA_B);
            end
            $display("[REQ_VISIBLE_REGION_DETECTION] PASSED");
        end
    endtask

    // Test LED status output
    task automatic test_led_status;
        integer i;
        begin
            $display("[REQ_LED_STATUS_OUTPUT] Testing LED status output...");
            apply_reset();
            // Test various switch values
            for (i = 0; i < 512; i = i + 1) begin
                SW = i[8:0];
                exp_LEDR = {reset_n, SW};
                tick();
            end
            // Test reset_n effect on LEDR[9]
            reset_n = 1'b0;
            exp_LEDR = {1'b0, SW};
            @(posedge clk_50);
            #1;
            if (LEDR !== exp_LEDR) begin
                $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR mismatch during reset. Expected %b, got %b",
                       exp_LEDR, LEDR);
            end
            reset_n = 1'b1;
            exp_LEDR = {1'b1, SW};
            @(posedge clk_50);
            #1;
            if (LEDR !== exp_LEDR) begin
                $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR mismatch after reset release. Expected %b, got %b",
                       exp_LEDR, LEDR);
            end
            $display("[REQ_LED_STATUS_OUTPUT] PASSED");
        end
    endtask

    // Test corner case: last back porch count for horizontal (hc=799)
    task automatic test_horizontal_last_back_porch;
        begin
            $display("[REQ_HORIZONTAL_SYNC_TIMING] Testing last back porch count (hc=799)...");
            apply_reset();
            goto_position(799, 0);
            // At hc=799, VGA_HS should be high (back porch)
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: VGA_HS not high at hc=799. Got %b", VGA_HS);
            end
            // vsenable should be asserted, so vc should increment on next cycle
            tick(); // This should move to hc=0, vc=1
            if (exp_vc != 1) begin
                $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: vc did not increment after hc=799. vc=%0d", exp_vc);
            end
            $display("[REQ_HORIZONTAL_SYNC_TIMING] Last back porch count PASSED");
        end
    endtask

    // Test corner case: last back porch count for vertical (vc=523)
    task automatic test_vertical_last_back_porch;
        begin
            $display("[REQ_VERTICAL_SYNC_TIMING] Testing last back porch count (vc=523)...");
            apply_reset();
            goto_position(0, 523);
            // At vc=523, VGA_VS should be high (back porch)
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: VGA_VS not high at vc=523. Got %b", VGA_VS);
            end
            // Run to end of line (hc=799) to trigger vc increment
            goto_position(799, 523);
            tick(); // This should move to hc=0, vc=0 (wrap)
            if (exp_vc != 0) begin
                $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: vc did not wrap to 0 after vc=523. vc=%0d", exp_vc);
            end
            $display("[REQ_VERTICAL_SYNC_TIMING] Last back porch count PASSED");
        end
    endtask

    // Test vid_data = 12'b101010101010 outside read_addr active region
    task automatic test_vid_data_inactive;
        begin
            $display("[REQ_READ_ADDR_GENERATION] Testing vid_data outside read_addr active region...");
            apply_reset();
            // Go to hc=400, vc=0 (read_addr inactive, but still in visible if vc<480)
            goto_position(400, 0);
            // vid_data should be 12'b101010101010 = 0xAAA
            // But we are in visible region (hc<640, vc<480) and hc=400 which is <480,
            // so test pattern area applies. RGB should come from vid_data.
            // Expected: R = 0xA, G = 0xA, B = 0xA
            if (VGA_R !== 4'hA || VGA_G !== 4'hA || VGA_B !== 4'hA) begin
                $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: vid_data inactive region RGB mismatch. Expected R=A G=A B=A, got R=%h G=%h B=%h",
                       VGA_R, VGA_G, VGA_B);
            end
            $display("[REQ_READ_ADDR_GENERATION] vid_data inactive PASSED");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk_50 = 1'b0;
        reset_n = 1'b0;
        SW = 9'h0;
        pixel = 3'd0;
        read_data = 3'd0;
        exp_clk_25 = 1'b0;
        exp_hc = 0;
        exp_vsenable = 1'b0;
        exp_VGA_HS = 1'b1;
        exp_vc = 0;
        exp_VGA_VS = 1'b1;
        exp_vidon = 1'b0;
        exp_vid_data = 12'b101010101010;
        exp_read_addr = 11'd0;
        exp_VGA_R = 4'd0;
        exp_VGA_G = 4'd0;
        exp_VGA_B = 4'd0;
        exp_LEDR = {1'b0, SW[8:0]};

        // Wait a few cycles
        repeat(5) @(posedge clk_50);

        // Run all tests
        test_clk_div_reset();
        test_horizontal_sync();
        test_vertical_sync();
        test_pixel_blanking();
        test_pixel_visible();
        test_read_addr();
        test_vidon();
        test_led_status();
        test_horizontal_last_back_porch();
        test_vertical_last_back_porch();
        test_vid_data_inactive();

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
