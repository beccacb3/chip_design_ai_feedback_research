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
    initial begin
        clk_50 = 0;
        forever #10 clk_50 = ~clk_50;
    end

    // VGA timing constants for 640x480 @ 60Hz (25 MHz pixel clock)
    // Horizontal: 800 pixels total (96 sync, 48 back porch, 640 visible, 16 front porch)
    // Vertical: 525 lines total (2 sync, 33 back porch, 480 visible, 10 front porch)
    localparam H_TOTAL      = 800;
    localparam H_SYNC_END   = 96;
    localparam H_BACK_END   = 144;  // 96 + 48
    localparam H_VISIBLE    = 640;
    localparam H_FRONT_START = 784; // 800 - 16

    localparam V_TOTAL      = 525;
    localparam V_SYNC_END   = 2;
    localparam V_BACK_END   = 35;   // 2 + 33
    localparam V_VISIBLE    = 480;
    localparam V_FRONT_START = 515; // 525 - 10

    // Expected value computation functions
    function automatic [10:0] expected_read_addr(input integer hc, vc);
        if (hc < 400 && vc < 480) begin
            expected_read_addr = (hc/10) + (vc/10)*48;
        end else begin
            expected_read_addr = 11'd0;
        end
    endfunction

    function automatic [3:0] expected_R(input integer hc, vc);
        if (hc < 400 && vc < 480) begin
            // vid_data = 12'd10 = 12'b0000_0000_1010 -> R=0, G=0, B=10
            expected_R = 4'd0;
        end else begin
            // vid_data = 12'b101010101010 -> R=10, G=10, B=10
            expected_R = 4'd10;
        end
    endfunction

    function automatic [3:0] expected_G(input integer hc, vc);
        if (hc < 400 && vc < 480) begin
            expected_G = 4'd0;
        end else begin
            expected_G = 4'd10;
        end
    endfunction

    function automatic [3:0] expected_B(input integer hc, vc);
        if (hc < 400 && vc < 480) begin
            expected_B = 4'd10;
        end else begin
            expected_B = 4'd10;
        end
    endfunction

    // Task to wait for N 25 MHz cycles (2*N 50 MHz cycles)
    task automatic wait_25mhz_cycles(input integer n);
        integer j;
        for (j = 0; j < n; j = j + 1) begin
            @(posedge clk_50);
            @(posedge clk_50);
        end
    endtask

    // Task to wait for VS falling edge with timeout
    task automatic wait_vs_falling(input integer timeout_cycles);
        integer cnt;
        cnt = 0;
        while (VGA_VS !== 1'b0) begin
            @(posedge clk_50);
            cnt = cnt + 1;
            if (cnt > timeout_cycles) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Timeout waiting for VS falling edge");
            end
        end
    endtask

    // Task to wait for VS rising edge with timeout
    task automatic wait_vs_rising(input integer timeout_cycles);
        integer cnt;
        cnt = 0;
        while (VGA_VS !== 1'b1) begin
            @(posedge clk_50);
            cnt = cnt + 1;
            if (cnt > timeout_cycles) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Timeout waiting for VS rising edge");
            end
        end
    endtask

    // Task to wait for HS falling edge with timeout
    task automatic wait_hs_falling(input integer timeout_cycles);
        integer cnt;
        cnt = 0;
        while (VGA_HS !== 1'b0) begin
            @(posedge clk_50);
            cnt = cnt + 1;
            if (cnt > timeout_cycles) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Timeout waiting for HS falling edge");
            end
        end
    endtask

    // Task to wait for HS rising edge with timeout
    task automatic wait_hs_rising(input integer timeout_cycles);
        integer cnt;
        cnt = 0;
        while (VGA_HS !== 1'b1) begin
            @(posedge clk_50);
            cnt = cnt + 1;
            if (cnt > timeout_cycles) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Timeout waiting for HS rising edge");
            end
        end
    endtask

    // Task to synchronize to the start of a frame (first active pixel: hc=0, vc=0)
    // Strategy: Wait for VS falling edge (end of frame), then VS rising edge (start of new frame),
    // then count HS pulses through the vertical back porch to reach vc=0.
    // Then count horizontal back porch pixels to reach hc=0.
    task automatic sync_to_frame_start();
        integer line_cnt;
        integer pixel_cnt;
        integer timeout;

        timeout = 2000000;

        // Wait for VS falling edge (end of previous frame)
        wait_vs_falling(timeout);

        // Wait for VS rising edge (start of new frame, vc counter just reset to 0)
        wait_vs_rising(timeout);

        // Now we are at the beginning of the vertical sync pulse end / back porch start.
        // The DUT's vc counter is 0 at this point (or will be after sync).
        // We need to wait until vc reaches 0 in the visible sense.
        // Actually, after VS rising edge, vc is at the end of sync pulse (vc = V_SYNC_END = 2).
        // We need to wait for vc to wrap around to 0 at the start of the next frame.
        // Simpler: wait for the next VS falling edge, then VS rising edge again,
        // then count through vertical back porch lines.

        // Wait for next VS falling edge
        wait_vs_falling(timeout);

        // Wait for VS rising edge (now vc = 0 at the start of vertical back porch)
        wait_vs_rising(timeout);

        // Now vc = 0. We need to count V_BACK_END HS pulses to reach vc = V_BACK_END,
        // but we want vc = 0 (first visible line). Actually, after VS rising, vc increments
        // through back porch. The first visible line is when vc = V_BACK_END.
        // Wait for V_BACK_END HS falling edges to reach the first visible line.
        for (line_cnt = 0; line_cnt < V_BACK_END; line_cnt = line_cnt + 1) begin
            wait_hs_falling(timeout);
            wait_hs_rising(timeout);
        end

        // Now vc = V_BACK_END = 35 (first visible line).
        // We need to wait for hc to reach H_BACK_END (first visible pixel).
        // At this point, we just passed an HS rising edge, so hc is near 0.
        // Wait for H_BACK_END 25 MHz cycles to reach hc = H_BACK_END.
        for (pixel_cnt = 0; pixel_cnt < H_BACK_END; pixel_cnt = pixel_cnt + 1) begin
            @(posedge clk_50);
            @(posedge clk_50);
        end

        // Now hc = H_BACK_END = 144, vc = V_BACK_END = 35.
        // But the spec's active region for read_addr is hc < 400 && vc < 480.
        // The DUT's vidon is based on hc < 640 && vc < 480 (visible area).
        // We need to align our monitor counters with the DUT's hc/vc.
        // Since we are at hc=144, vc=35, we set our monitor counters accordingly.
    endtask

    // Main test sequence
    initial begin
        integer monitor_hc, monitor_vc;
        integer frame_count;
        integer pixel_count;
        integer total_pixels_per_frame;
        integer timeout;
        reg [10:0] exp_addr;
        reg [3:0]  exp_R, exp_G, exp_B;

        // Initialize inputs
        reset_n   = 0;
        SW        = 9'd0;
        pixel     = 3'd0;
        read_data = 3'd0;

        // Apply reset for sufficient time
        wait_25mhz_cycles(20);
        reset_n = 1;
        wait_25mhz_cycles(20);

        // Synchronize to the start of a frame
        sync_to_frame_start();

        // After sync_to_frame_start, we are at hc = H_BACK_END, vc = V_BACK_END
        monitor_hc = H_BACK_END;
        monitor_vc = V_BACK_END;

        total_pixels_per_frame = H_TOTAL * V_TOTAL;
        timeout = total_pixels_per_frame * 3; // Test up to 3 frames worth of pixels

        $display("Starting pixel-by-pixel verification...");

        // Test pixels across multiple frames
        for (pixel_count = 0; pixel_count < timeout; pixel_count = pixel_count + 1) begin
            // Compute expected values based on current monitor_hc and monitor_vc
            exp_addr = expected_read_addr(monitor_hc, monitor_vc);
            exp_R    = expected_R(monitor_hc, monitor_vc);
            exp_G    = expected_G(monitor_hc, monitor_vc);
            exp_B    = expected_B(monitor_hc, monitor_vc);

            // Sample DUT outputs on negedge clk_50 to avoid race conditions
            // (DUT updates on posedge clk_50 via clk_25 toggle)
            @(negedge clk_50);

            // Check read_addr
            if (read_addr !== exp_addr) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr mismatch at hc=%0d, vc=%0d: got %0d, expected %0d",
                       monitor_hc, monitor_vc, read_addr, exp_addr);
            end

            // Check VGA outputs
            if (VGA_R !== exp_R || VGA_G !== exp_G || VGA_B !== exp_B) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] VGA mismatch at hc=%0d, vc=%0d: R=%0d (exp %0d), G=%0d (exp %0d), B=%0d (exp %0d)",
                       monitor_hc, monitor_vc, VGA_R, exp_R, VGA_G, exp_G, VGA_B, exp_B);
            end

            // Advance to next 25 MHz cycle (one more posedge to complete the cycle)
            @(posedge clk_50);

            // Update monitor counters
            monitor_hc = monitor_hc + 1;
            if (monitor_hc == H_TOTAL) begin
                monitor_hc = 0;
                monitor_vc = monitor_vc + 1;
                if (monitor_vc == V_TOTAL) begin
                    monitor_vc = 0;
                    frame_count = frame_count + 1;
                    $display("Completed frame %0d", frame_count);
                    // Test at least 2 full frames
                    if (frame_count >= 2) begin
                        // Successfully tested 2 frames
                        $display("PASS: [REQ_READ_ADDR_GENERATION]");
                        $finish;
                    end
                end
            end
        end

        // If we reach here, timeout occurred
        $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Test timed out after %0d pixels", timeout);
    end

endmodule
