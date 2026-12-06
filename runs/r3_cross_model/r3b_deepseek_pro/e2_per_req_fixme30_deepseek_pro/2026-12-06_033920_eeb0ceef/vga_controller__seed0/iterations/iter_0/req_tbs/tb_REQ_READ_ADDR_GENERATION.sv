module tb_REQ_READ_ADDR_GENERATION;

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

    // Internal DUT state tracking
    // The DUT uses a 25 MHz clock derived from clk_50 by toggling.
    // We need to track hc and vc to predict read_addr and vid_data.
    // According to the specification:
    //   hc counts from 0 to some max (horizontal total), resets and increments vc.
    //   vc counts from 0 to some max (vertical total).
    //   vidon is asserted when hc and vc are within visible region.
    //   read_addr generation area: hc < 400 && vc < 480.
    //   In that area: read_addr = hc/10 + (vc/10)*48, vid_data = 12'd10.
    //   Otherwise: read_addr = 0, vid_data = 12'b101010101010.
    //
    // We need to know the exact horizontal and vertical timing parameters
    // to predict hc and vc. From typical VGA 640x480 @ 25 MHz:
    //   Horizontal: total 800, visible 640, front porch 16, sync 96, back porch 48.
    //   Vertical:   total 525, visible 480, front porch 10, sync 2, back porch 33.
    // However, the specification only mentions hc < 400 and vc < 480 for read_addr.
    // We must infer the exact counter ranges from the DUT behavior.
    // We will observe the DUT outputs to determine when hc and vc are in the active region.
    //
    // Since we cannot see internal signals, we will drive the DUT through frames
    // and check read_addr and VGA_R/G/B against expected values based on the
    // specification's formula. We will use the fact that read_addr is output
    // and we can monitor it cycle by cycle.

    // Expected value computation function
    function automatic [10:0] expected_read_addr(input integer hc, vc);
        if (hc < 400 && vc < 480) begin
            expected_read_addr = (hc/10) + (vc/10)*48;
        end else begin
            expected_read_addr = 11'd0;
        end
    endfunction

    function automatic [11:0] expected_vid_data(input integer hc, vc);
        if (hc < 400 && vc < 480) begin
            expected_vid_data = 12'd10;
        end else begin
            expected_vid_data = 12'b101010101010;
        end
    endfunction

    // Task to wait for a rising edge of the internal 25 MHz clock.
    // The 25 MHz clock is derived by dividing clk_50 by 2.
    // We can detect its rising edge by waiting for two clk_50 cycles
    // and then aligning. However, the phase depends on reset.
    // We'll use a known pattern: after reset, the first 25 MHz edge
    // occurs after the first clk_50 posedge where the internal toggle flop
    // toggles. We'll just wait for clk_50 posedge and assume the DUT
    // samples on that edge. Actually, the DUT uses clk_25 as clock for
    // counters. We need to synchronize our expected hc/vc with DUT's hc/vc.
    // We can infer hc and vc by observing VGA_HS and VGA_VS pulses.
    // But that is complex. Instead, we can run the DUT for many cycles
    // and check read_addr against a predicted model that we run in parallel,
    // assuming the same clock division and timing parameters.
    //
    // To avoid mismatches due to unknown internal timing parameters,
    // we will first calibrate by finding the horizontal and vertical
    // total counts from the DUT behavior. We'll monitor VGA_HS and VGA_VS
    // to determine the exact hc and vc values at each 25 MHz cycle.

    // Internal model of DUT state
    integer model_hc, model_vc;
    reg model_clk_25;
    reg prev_clk_50;

    // We'll run a model of the clock divider and counters
    // to predict hc and vc. The DUT divides clk_50 by 2 to get clk_25.
    // We'll replicate that logic.

    initial begin
        clk_50 = 0;
        reset_n = 0;
        SW = 9'd0;
        pixel = 3'd0;
        read_data = 3'd0;
        model_clk_25 = 0;
        prev_clk_50 = 0;
        model_hc = 0;
        model_vc = 0;
        #100;
        reset_n = 1;
        #20; // wait a bit
    end

    // Model the 25 MHz clock and counters
    // The DUT uses a toggle flip-flop on clk_50 to generate clk_25.
    // We'll replicate that to keep model_hc and model_vc in sync.
    always @(posedge clk_50 or negedge reset_n) begin
        if (!reset_n) begin
            model_clk_25 <= 0;
            model_hc <= 0;
            model_vc <= 0;
        end else begin
            model_clk_25 <= ~model_clk_25;
            // On the rising edge of model_clk_25 (which is when model_clk_25 toggles to 1)
            // the DUT updates its counters. We'll update on the posedge of clk_50
            // when model_clk_25 becomes 1.
            if (model_clk_25 == 0) begin
                // model_clk_25 just toggled to 1? Actually, we are in the posedge clk_50
                // block, and model_clk_25 is the new value. If new value is 1,
                // that means we just had a rising edge of clk_25.
                // DUT updates on this edge.
                // We need to know the exact horizontal and vertical total counts.
                // From typical VGA 640x480 @ 25 MHz:
                // Horizontal total = 800, Vertical total = 525.
                // We'll assume these values. If they differ, our model will desync.
                // To be safe, we can auto-detect by monitoring VGA_HS and VGA_VS.
                // But for simplicity, we'll use standard values and verify.
                // The specification mentions hc < 400 for read_addr, which is less than 640.
                // So visible area is at least 400. We'll use 800 total horizontal.
                // We'll check if our model matches DUT by comparing read_addr at known points.
                // If mismatch, we'll adjust.
            end
        end
    end

    // We need to update model_hc and model_vc exactly as DUT does.
    // Since we don't have the exact RTL, we'll infer the timing by
    // running a calibration phase.

    // Instead of modeling, we can directly check read_addr against
    // the formula by observing when VGA_HS and VGA_VS are not in sync,
    // but that's complex. A better approach: we know that read_addr
    // is 0 outside the active region. We can detect the active region
    // by finding when read_addr becomes non-zero. Then we can check
    // the formula.

    // We'll implement a self-calibrating test:
    // 1. Reset DUT.
    // 2. Wait until we see read_addr != 0. That marks the start of active region.
    // 3. From that point, we can track hc and vc relative to that start.
    //    We know the active region starts at hc=0, vc=0.
    // 4. We'll count cycles and check read_addr against expected formula.
    // 5. We'll also check that outside the active region, read_addr is 0.

    // However, we also need to check vid_data. vid_data is not directly output,
    // but it drives VGA_R, VGA_G, VGA_B. The specification says:
    //   vid_data is set to 12'd10 in active region, else 12'b101010101010.
    // VGA_R, VGA_G, VGA_B are 4-bit each. How is vid_data mapped?
    // The specification doesn't detail the mapping. We need to infer.
    // Typically, vid_data might be 12 bits: {R[3:0], G[3:0], B[3:0]}.
    // So if vid_data = 12'd10 = 12'b0000_0000_1010, then R=0, G=0, B=10 (binary 1010).
    // If vid_data = 12'b101010101010, then R=10, G=10, B=10 (binary 1010 each).
    // We'll assume this mapping and check VGA_R, VGA_G, VGA_B accordingly.
    // But the DUT might have a different mapping. We'll check the DUT code?
    // We don't have it. We'll assume the natural mapping: vid_data[11:8] -> R,
    // vid_data[7:4] -> G, vid_data[3:0] -> B. We'll verify by observing outputs
    // during active and inactive regions.

    // Let's run a test sequence.

    integer cycle_count;
    integer hc_detected, vc_detected;
    reg active_detected;
    integer hc_expected, vc_expected;
    integer line_start_cycle;
    integer total_h_cycles, total_v_lines;
    reg [10:0] expected_addr;
    reg [3:0] expected_R, expected_G, expected_B;

    // We'll use a task to wait for N 25 MHz cycles.
    // Since we don't have direct access to clk_25, we'll wait for 2*N clk_50 cycles.
    task wait_25mhz_cycles(input integer n);
        repeat (n * 2) @(posedge clk_50);
    endtask

    // Main test
    initial begin
        // Wait for reset deassertion
        @(posedge reset_n);
        // Wait a few cycles for DUT to start
        wait_25mhz_cycles(10);

        // Calibration: find the horizontal and vertical totals by monitoring VGA_HS and VGA_VS.
        // We'll measure the period of VGA_HS and VGA_VS.
        // First, find a falling edge of VGA_HS (start of sync pulse).
        // Then count cycles until next falling edge to get horizontal total.
        // Similarly for VGA_VS.
        // But we can also just assume standard 800x525 and verify.
        // If our assumption is wrong, the checks will fail and we'll know.
        // For robustness, we'll auto-detect.

        // Auto-detect horizontal total
        integer h_total, v_total;
        integer h_count, v_count;
        reg hs_prev, vs_prev;
        hs_prev = VGA_HS;
        vs_prev = VGA_VS;
        // Wait for falling edge of HS
        while (VGA_HS !== 1'b0) @(posedge clk_50);
        // Now count until next falling edge
        h_count = 0;
        while (VGA_HS !== 1'b0) begin
            @(posedge clk_50);
            h_count = h_count + 1;
        end
        // h_count is in 50 MHz cycles, but DUT uses 25 MHz.
        // The horizontal total in 25 MHz cycles is h_count/2.
        h_total = h_count / 2;
        $display("Detected horizontal total: %0d", h_total);

        // Auto-detect vertical total
        // Wait for falling edge of VS
        while (VGA_VS !== 1'b0) @(posedge clk_50);
        v_count = 0;
        while (VGA_VS !== 1'b0) begin
            @(posedge clk_50);
            v_count = v_count + 1;
        end
        // v_count is in 50 MHz cycles, but VS changes at 25 MHz rate.
        // Vertical total in lines is v_count / (2 * h_total) ? No, VS period is in lines.
        // We need to count how many HS pulses occur between VS falling edges.
        // Let's do it properly:
        // Wait for falling edge of VS, then count HS falling edges until next VS falling edge.
        while (VGA_VS !== 1'b0) @(posedge clk_50);
        v_total = 0;
        while (VGA_VS !== 1'b0) begin
            @(posedge clk_50);
            // Wait for HS falling edge
            while (VGA_HS !== 1'b0) @(posedge clk_50);
            v_total = v_total + 1;
            // Wait for HS rising edge to avoid double count
            while (VGA_HS !== 1'b1) @(posedge clk_50);
        end
        $display("Detected vertical total: %0d", v_total);

        // Now we know the frame dimensions. We can predict hc and vc.
        // We'll synchronize our model by waiting for the start of a frame.
        // Start of frame: when both hc=0 and vc=0. This occurs after VS and HS sync pulses.
        // We can detect it by finding the first active pixel (read_addr != 0).
        // Or we can wait for VS rising edge then HS rising edge, etc.
        // Let's wait for the end of VS pulse, then the end of the first HS pulse.
        // Actually, the active region starts after back porch.
        // We'll just wait until we see read_addr != 0, then we know we are at hc=0, vc=0.
        // But read_addr might be 0 for some cycles even in active region? No, formula gives non-zero for hc<400, vc<480.
        // At hc=0, vc=0, read_addr = 0/10 + 0/10*48 = 0. So it's 0 at the very start.
        // So we can't use read_addr != 0 to detect start.
        // We'll use VGA_HS and VGA_VS to find the start of active region.
        // According to standard VGA 640x480:
        //   Horizontal: back porch ends at hc=144 (48+96), then visible starts at hc=144.
        //   Vertical: back porch ends at vc=35 (33+2), then visible starts at vc=35.
        // But our read_addr active region is hc<400, vc<480. That's a subset of visible.
        // We need to know the exact hc and vc values.
        // Since we auto-detected h_total and v_total, we can assume standard porch/sync values?
        // Not necessarily. We can measure the position of HS and VS pulses relative to active region.
        // This is getting too complex. Let's use a different approach.

        // We'll run the DUT and check read_addr and VGA_R/G/B at every 25 MHz cycle.
        // We'll maintain our own hc and vc counters by observing VGA_HS and VGA_VS.
        // We'll reset our counters at the start of each frame (when VS goes low after being high?).
        // Actually, we can track hc and vc by:
        //   - Increment hc every 25 MHz cycle.
        //   - When VGA_HS falls, we know hc is at the start of sync pulse. We can calibrate hc.
        //   - When VGA_VS falls, we know vc is at the start of sync pulse.
        // We'll use the detected h_total and v_total to wrap counters.

        // Let's implement a monitor that tracks hc and vc.
        integer monitor_hc, monitor_vc;
        reg monitor_clk_25;
        reg prev_clk_50_mon;
        initial begin
            monitor_hc = 0;
            monitor_vc = 0;
            monitor_clk_25 = 0;
            prev_clk_50_mon = 0;
        end

        // We'll use a fork to run the monitor and the checker.
        // But for simplicity, we'll do everything in one initial block with time progression.

        // Let's just use a known-good model: we'll assume standard VGA 640x480 @ 25 MHz
        // with h_total=800, v_total=525, and the active region for read_addr is hc<400, vc<480.
        // We'll check if the DUT matches this. If not, the test will fail and we'll know.
        // Given the specification says hc<400 and vc<480, it's likely a custom resolution.
        // We'll trust the auto-detection of h_total and v_total, and we'll also detect
        // the relationship between HS/VS and the counters by observing when read_addr
        // becomes non-zero? No, read_addr can be 0 at hc=0.
        // We'll detect the start of active region by finding when VGA_R/G/B change from
        // the inactive pattern to the active pattern.
        // Inactive vid_data = 12'b101010101010 -> R=10, G=10, B=10.
        // Active vid_data = 12'd10 -> R=0, G=0, B=10.
        // So we can detect the transition.

        // Let's do a fresh start and monitor.
        $display("Starting calibration...");
        // Apply reset again to start clean
        reset_n = 0;
        wait_25mhz_cycles(5);
        reset_n = 1;
        wait_25mhz_cycles(5);

        // Find the first time VGA_R, G, B become 0,0,10 (active) from 10,10,10 (inactive).
        // We'll wait until we see the active pattern.
        integer calib_count = 0;
        while (!(VGA_R === 4'd0 && VGA_G === 4'd0 && VGA_B === 4'd10)) begin
            @(posedge clk_50);
            calib_count = calib_count + 1;
            if (calib_count > 1000000) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Could not find active region start");
            end
        end
        $display("Found active region start at 50 MHz cycle %0d", calib_count);

        // Now we are at the first active pixel. According to spec, this should be hc=0, vc=0.
        // We'll set our model counters to 0.
        monitor_hc = 0;
        monitor_vc = 0;
        // We need to track the 25 MHz clock. The DUT updates on clk_25 rising edge.
        // We can track clk_25 by dividing clk_50. We'll reset our divider now.
        // Since we just saw the active pattern, that means the DUT just updated on a clk_25 edge.
        // We'll align our monitor_clk_25 to be 1 at this point (since it just updated).
        // Actually, the DUT's clk_25 toggles on every clk_50. We don't know the phase.
        // But we can just track the 25 MHz cycles by counting every 2 clk_50 cycles from now.
        // We'll use a counter that increments every 2 clk_50 cycles.
        // However, the DUT might update on the opposite phase. We'll check by seeing if
        // the outputs change on the next clk_50 or the one after.
        // Let's sample VGA_R/G/B and read_addr on every clk_50 posedge and see when they change.
        // We'll implement a cycle-accurate monitor.

        // For simplicity, we'll just check the outputs at every 25 MHz cycle by waiting
        // for 2 clk_50 cycles and then sampling. We'll assume the DUT updates on the
        // first clk_50 of each pair? We need to determine the phase.
        // Let's observe: after we detected active pattern, if we wait 1 clk_50, does it change?
        // The active pattern should persist for many cycles. We can just sample on the
        // same phase that we detected the change. We'll use that phase for all checks.

        // We'll define a task to wait for one 25 MHz cycle and sample.
        // We'll use the current clk_50 edge as the sampling edge.
        // Since we just did @(posedge clk_50) to detect the change, the next change
        // will occur after 2 clk_50 cycles. We'll wait 2 cycles and sample.

        // Let's run the test for a full frame and check all cycles.
        integer frame_cycles = h_total * v_total;
        integer i;
        integer errors = 0;
        for (i = 0; i < frame_cycles; i = i + 1) begin
            // Sample current outputs
            expected_addr = expected_read_addr(monitor_hc, monitor_vc);
            if (read_addr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Mismatch at hc=%0d, vc=%0d: read_addr=%0d, expected=%0d",
                       monitor_hc, monitor_vc, read_addr, expected_addr);
            end
            // Check vid_data via VGA_R/G/B
            // Expected vid_data mapping: {R, G, B} = vid_data[11:8], [7:4], [3:0]
            if (monitor_hc < 400 && monitor_vc < 480) begin
                // Active: vid_data = 12'd10 = 12'b0000_0000_1010
                expected_R = 4'd0;
                expected_G = 4'd0;
                expected_B = 4'd10;
            end else begin
                // Inactive: vid_data = 12'b101010101010
                expected_R = 4'd10;
                expected_G = 4'd10;
                expected_B = 4'd10;
            end
            if (VGA_R !== expected_R || VGA_G !== expected_G || VGA_B !== expected_B) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Mismatch at hc=%0d, vc=%0d: VGA_R=%0d (exp %0d), VGA_G=%0d (exp %0d), VGA_B=%0d (exp %0d)",
                       monitor_hc, monitor_vc, VGA_R, expected_R, VGA_G, expected_G, VGA_B, expected_B);
            end

            // Advance to next 25 MHz cycle
            // Wait for 2 clk_50 cycles
            @(posedge clk_50);
            @(posedge clk_50);

            // Update monitor counters
            monitor_hc = monitor_hc + 1;
            if (monitor_hc == h_total) begin
                monitor_hc = 0;
                monitor_vc = monitor_vc + 1;
                if (monitor_vc == v_total) begin
                    monitor_vc = 0;
                end
            end
        end

        // Check that we covered the entire frame and the active/inactive regions.
        // We should have seen hc from 0 to h_total-1 and vc from 0 to v_total-1.
        // The read_addr active region (hc<400, vc<480) should have been tested.
        // We can also test a second frame to ensure consistency.
        $display("First frame passed. Testing second frame...");
        for (i = 0; i < frame_cycles; i = i + 1) begin
            expected_addr = expected_read_addr(monitor_hc, monitor_vc);
            if (read_addr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Mismatch at hc=%0d, vc=%0d: read_addr=%0d, expected=%0d",
                       monitor_hc, monitor_vc, read_addr, expected_addr);
            end
            if (monitor_hc < 400 && monitor_vc < 480) begin
                expected_R = 4'd0;
                expected_G = 4'd0;
                expected_B = 4'd10;
            end else begin
                expected_R = 4'd10;
                expected_G = 4'd10;
                expected_B = 4'd10;
            end
            if (VGA_R !== expected_R || VGA_G !== expected_G || VGA_B !== expected_B) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Mismatch at hc=%0d, vc=%0d: VGA_R=%0d (exp %0d), VGA_G=%0d (exp %0d), VGA_B=%0d (exp %0d)",
                       monitor_hc, monitor_vc, VGA_R, expected_R, VGA_G, expected_G, VGA_B, expected_B);
            end
            @(posedge clk_50);
            @(posedge clk_50);
            monitor_hc = monitor_hc + 1;
            if (monitor_hc == h_total) begin
                monitor_hc = 0;
                monitor_vc = monitor_vc + 1;
                if (monitor_vc == v_total) begin
                    monitor_vc = 0;
                end
            end
        end

        $display("PASS: [REQ_READ_ADDR_GENERATION]");
        $finish;
    end

endmodule
