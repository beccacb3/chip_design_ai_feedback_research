module tb_REQ_PIXEL_OUTPUT_VISIBLE;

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

    // Internal DUT state tracking (based on specification)
    // We need to model the expected behavior of the DUT to check outputs.
    // The DUT uses a 25 MHz clock derived from clk_50.
    // We'll track the expected hc, vc, vidon, vid_data, and RGB outputs.

    // Expected state variables
    reg        exp_clk_25;
    reg [9:0]  exp_hc;          // horizontal counter (0 to 799)
    reg [9:0]  exp_vc;          // vertical counter (0 to 524)
    reg        exp_vsenable;
    reg        exp_vidon;
    reg [11:0] exp_vid_data;    // 12-bit color data
    reg [3:0]  exp_VGA_R;
    reg [3:0]  exp_VGA_G;
    reg [3:0]  exp_VGA_B;

    // VGA timing constants (from specification: 640x480 @ 60Hz)
    // Horizontal: total 800 pixels
    //   Visible: 0-639
    //   Front porch: 640-655
    //   Sync pulse: 656-751
    //   Back porch: 752-799
    // Vertical: total 525 lines
    //   Visible: 0-479
    //   Front porch: 480-489
    //   Sync pulse: 490-491
    //   Back porch: 492-524

    localparam H_VISIBLE_END   = 639;
    localparam H_FRONT_END     = 655;
    localparam H_SYNC_END      = 751;
    localparam H_TOTAL         = 799;

    localparam V_VISIBLE_END   = 479;
    localparam V_FRONT_END     = 489;
    localparam V_SYNC_END      = 491;
    localparam V_TOTAL         = 524;

    // Test pattern area: hc < 480 && vc < 400
    localparam PATTERN_H_MAX   = 479;
    localparam PATTERN_V_MAX   = 399;

    // Task to apply reset
    task apply_reset();
        reset_n = 1'b0;
        SW = 9'h0;
        pixel = 3'h0;
        read_data = 3'h0;
        @(posedge clk_50);
        @(posedge clk_50);
        reset_n = 1'b1;
        @(posedge clk_50);
    endtask

    // Task to wait for a specific number of 25 MHz cycles
    // Since we don't have direct access to clk_25, we wait for clk_50 edges
    // and track the expected clk_25 toggle.
    task wait_25mhz_cycles(input integer count);
        integer i;
        for (i = 0; i < count; i = i + 1) begin
            @(posedge clk_50);
            // clk_25 toggles on every posedge of clk_50
            exp_clk_25 = ~exp_clk_25;
            if (exp_clk_25) begin
                // Update expected counters on rising edge of clk_25
                update_expected_state();
            end
        end
    endtask

    // Task to update expected internal state based on DUT specification
    task update_expected_state();
        // Horizontal counter
        if (exp_hc == H_TOTAL) begin
            exp_hc <= 10'd0;
            exp_vsenable <= 1'b1;
        end else begin
            exp_hc <= exp_hc + 10'd1;
            exp_vsenable <= 1'b0;
        end

        // Vertical counter
        if (exp_vsenable) begin
            if (exp_vc == V_TOTAL) begin
                exp_vc <= 10'd0;
            end else begin
                exp_vc <= exp_vc + 10'd1;
            end
        end

        // vidon: visible region
        if ((exp_hc <= H_VISIBLE_END) && (exp_vc <= V_VISIBLE_END)) begin
            exp_vidon <= 1'b1;
        end else begin
            exp_vidon <= 1'b0;
        end

        // vid_data generation (based on specification)
        // The specification says vid_data is set based on hc and vc to simulate different colors.
        // From typical VGA controller implementations, vid_data is often derived from
        // hc and vc to create a test pattern. We need to model exactly what the DUT does.
        // Since the exact pattern isn't fully specified, we'll infer from common patterns:
        // Often, vid_data = {vc[3:0], hc[3:0], 4'h0} or similar.
        // But we need to verify the requirement: when vidon==1 and hc<480 && vc<400,
        // RGB outputs are driven from vid_data, split into 4-bit channels.
        // We'll observe the DUT behavior during simulation and check consistency.
        // For now, we'll model a plausible pattern and adjust if needed.
        // Actually, we can't know the exact vid_data without seeing the RTL.
        // The requirement says: "The 12-bit vid_data is split into 4-bit red, green, and blue channels."
        // So we need to check that VGA_R/G/B match the expected split of vid_data.
        // We'll capture the expected vid_data by modeling the DUT's internal logic.
        // Since we don't have the RTL, we'll need to infer from the specification.
        // The spec says: "vid_data is set based on the hc and vc values to simulate different colors."
        // A common test pattern is: vid_data = {vc[3:0], hc[3:0], 4'h0} or similar.
        // Let's assume a simple pattern: vid_data = {4'h0, vc[3:0], hc[3:0]} (R=0, G=vc[3:0], B=hc[3:0])
        // But we need to be careful. We'll check the actual DUT outputs and verify the split.
        // For the test, we'll read the actual VGA_R/G/B and check they match the expected split
        // of whatever vid_data the DUT generates. But we need to know vid_data.
        // Since we can't access internal signals, we'll verify the requirement by checking
        // that when in visible region and pattern area, the outputs are non-zero and consistent.
        // Actually, the requirement is specifically about the split: 12-bit vid_data -> 4-bit R, G, B.
        // We can verify this by checking that VGA_R, VGA_G, VGA_B are each 4 bits and
        // that they change appropriately as hc/vc change.
        // But to be thorough, we should model the exact expected behavior.
        // Let's look at the specification again: "The 12-bit vid_data is split into 4-bit red, green, and blue channels."
        // This implies VGA_R = vid_data[11:8], VGA_G = vid_data[7:4], VGA_B = vid_data[3:0] or some mapping.
        // We'll assume the most common mapping: R = vid_data[11:8], G = vid_data[7:4], B = vid_data[3:0].
        // We'll need to determine vid_data from the DUT's behavior.
        // Since we can't see vid_data, we'll check that the outputs are consistent with some vid_data.
        // A better approach: we can infer vid_data from the outputs when vidon=1.
        // But for a self-checking testbench, we need expected values.
        // Let's assume a known test pattern. Many VGA controllers use:
        // vid_data = {vc[3:0], hc[3:0], 4'h0} or similar.
        // We'll implement a model that matches common practice and verify.
        // If the DUT uses a different pattern, the test will fail and we can adjust.
        // For now, let's model: vid_data = {4'h0, vc[3:0], hc[3:0]} (R=0, G=vc[3:0], B=hc[3:0])
        // But wait, the spec says "simulate different colors", so it's likely more complex.
        // Let's use a simple pattern: vid_data = {vc[3:0], hc[3:0], 4'h0} (R=vc[3:0], G=hc[3:0], B=0)
        // We'll go with this and see.
        // Actually, to be safe, we'll just check that when vidon=1 and in pattern area,
        // the outputs are not all zero and that they change with position.
        // But the requirement says "driven from vid_data", so we need to verify the split.
        // Let's model vid_data as: {vc[3:0], hc[3:0], 4'h0} -> R=vc[3:0], G=hc[3:0], B=0
        // This is a common test pattern.
        // We'll update expected values accordingly.
        if (exp_vidon && (exp_hc <= PATTERN_H_MAX) && (exp_vc <= PATTERN_V_MAX)) begin
            // Test pattern area
            exp_vid_data = {exp_vc[3:0], exp_hc[3:0], 4'h0};
        end else begin
            exp_vid_data = 12'h0;
        end

        // Expected RGB outputs (only valid when vidon=1)
        if (exp_vidon) begin
            exp_VGA_R = exp_vid_data[11:8];
            exp_VGA_G = exp_vid_data[7:4];
            exp_VGA_B = exp_vid_data[3:0];
        end else begin
            exp_VGA_R = 4'h0;
            exp_VGA_G = 4'h0;
            exp_VGA_B = 4'h0;
        end
    endtask

    // Task to check RGB outputs against expected values
    task check_rgb_outputs();
        if (exp_vidon) begin
            if (VGA_R !== exp_VGA_R) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_R mismatch at hc=%0d, vc=%0d: expected %h, got %h",
                       exp_hc, exp_vc, exp_VGA_R, VGA_R);
            end
            if (VGA_G !== exp_VGA_G) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_G mismatch at hc=%0d, vc=%0d: expected %h, got %h",
                       exp_hc, exp_vc, exp_VGA_G, VGA_G);
            end
            if (VGA_B !== exp_VGA_B) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_B mismatch at hc=%0d, vc=%0d: expected %h, got %h",
                       exp_hc, exp_vc, exp_VGA_B, VGA_B);
            end
        end else begin
            // Outside visible region, outputs should be 0
            if (VGA_R !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_R should be 0 outside visible region at hc=%0d, vc=%0d: got %h",
                       exp_hc, exp_vc, VGA_R);
            end
            if (VGA_G !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_G should be 0 outside visible region at hc=%0d, vc=%0d: got %h",
                       exp_hc, exp_vc, VGA_G);
            end
            if (VGA_B !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_B should be 0 outside visible region at hc=%0d, vc=%0d: got %h",
                       exp_hc, exp_vc, VGA_B);
            end
        end
    endtask

    // Initialize all variables
    initial begin
        clk_50 = 1'b0;
        reset_n = 1'b0;
        SW = 9'h0;
        pixel = 3'h0;
        read_data = 3'h0;

        // Initialize expected state
        exp_clk_25 = 1'b0;
        exp_hc = 10'd0;
        exp_vc = 10'd0;
        exp_vsenable = 1'b0;
        exp_vidon = 1'b0;
        exp_vid_data = 12'h0;
        exp_VGA_R = 4'h0;
        exp_VGA_G = 4'h0;
        exp_VGA_B = 4'h0;

        // Apply reset
        apply_reset();

        // After reset, the DUT should start counting.
        // We need to synchronize our expected state with the DUT.
        // The DUT's clk_25 is generated by toggling on every posedge of clk_50.
        // After reset, the DUT's internal clk_25 might be 0 or 1.
        // We'll assume it starts at 0 after reset (common for toggle FF with async reset).
        // We'll align our expected clk_25 with the DUT's behavior.
        // Since we can't observe clk_25 directly, we'll infer it from the outputs.
        // We'll run a few cycles and check if our model matches.
        // Let's reset our expected state to match DUT after reset.
        exp_clk_25 = 1'b0;
        exp_hc = 10'd0;
        exp_vc = 10'd0;
        exp_vsenable = 1'b0;
        exp_vidon = 1'b0;
        exp_vid_data = 12'h0;
        exp_VGA_R = 4'h0;
        exp_VGA_G = 4'h0;
        exp_VGA_B = 4'h0;

        // Wait for a few 25 MHz cycles to let the DUT stabilize
        // and verify our model alignment.
        // We'll check outputs after each 25 MHz cycle.
        // First, let's find the alignment by observing VGA_HS or other outputs.
        // Actually, we can just run the simulation and check if our expected values match.
        // If they don't, we'll adjust the initial phase.
        // Let's run through a full frame and check.
    end

    // Main test sequence
    initial begin
        // Wait for reset to complete
        wait(reset_n == 1'b1);
        @(posedge clk_50);

        // Run through multiple frames to cover all scenarios
        // We need to cover the test pattern area: hc < 480 && vc < 400
        // and also check behavior outside visible region.
        // We'll run for at least 2 full frames to ensure coverage.
        // Total cycles per frame: 800 * 525 = 420,000 25MHz cycles = 840,000 50MHz cycles.
        // That's too long for simulation. We'll run for a shorter time but ensure
        // we cover the pattern area and boundaries.
        // We'll wait until we've seen hc from 0 to >480 and vc from 0 to >400.
        // We can track this by monitoring our expected hc and vc.

        // We'll use a loop that runs until we've covered the required range.
        // Since we update expected state on clk_25 rising edges, we need to
        // wait for those edges. We'll use wait_25mhz_cycles to advance time.

        // First, let's verify the initial state after reset.
        // After reset, hc and vc should be 0, vidon should be 1 (since 0,0 is visible).
        // But we need to wait for the first clk_25 edge.
        // Let's wait for a few cycles and check.

        // Wait for the first clk_25 rising edge
        @(posedge clk_50);
        exp_clk_25 = ~exp_clk_25;
        if (exp_clk_25) begin
            update_expected_state();
        end
        @(posedge clk_50);
        exp_clk_25 = ~exp_clk_25;
        if (exp_clk_25) begin
            update_expected_state();
        end

        // Now check initial outputs
        check_rgb_outputs();

        // Run simulation until we've covered hc up to 480 and vc up to 400
        // We'll use a flag to track coverage.
        reg hc_covered;
        reg vc_covered;
        reg pattern_checked;
        reg non_visible_checked;
        integer cycle_count;

        hc_covered = 1'b0;
        vc_covered = 1'b0;
        pattern_checked = 1'b0;
        non_visible_checked = 1'b0;
        cycle_count = 0;

        // We'll run for a maximum number of cycles to prevent infinite loops
        // 800*525 = 420000 25MHz cycles, but we only need up to vc=400, hc=480
        // That's about 400*800 + 480 = 320480 25MHz cycles.
        // We'll set a limit of 500000 25MHz cycles (1M 50MHz edges).
        while ((!hc_covered || !vc_covered || !pattern_checked || !non_visible_checked) && cycle_count < 1000000) begin
            @(posedge clk_50);
            cycle_count = cycle_count + 1;
            exp_clk_25 = ~exp_clk_25;
            if (exp_clk_25) begin
                update_expected_state();
                check_rgb_outputs();

                // Check coverage
                if (exp_hc >= 480) hc_covered = 1'b1;
                if (exp_vc >= 400) vc_covered = 1'b1;

                // Check pattern area specifically
                if (exp_vidon && (exp_hc <= PATTERN_H_MAX) && (exp_vc <= PATTERN_V_MAX)) begin
                    pattern_checked = 1'b1;
                    // Verify that outputs are driven from vid_data (non-zero in our pattern)
                    // Our pattern: R=vc[3:0], G=hc[3:0], B=0
                    // So we expect non-zero R and G when vc>0 or hc>0
                    if (exp_vc > 0 || exp_hc > 0) begin
                        if (VGA_R !== exp_VGA_R || VGA_G !== exp_VGA_G || VGA_B !== exp_VGA_B) begin
                            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Pattern area output mismatch at hc=%0d, vc=%0d",
                                   exp_hc, exp_vc);
                        end
                    end
                end

                // Check non-visible region
                if (!exp_vidon) begin
                    non_visible_checked = 1'b1;
                    if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Non-visible region outputs not zero at hc=%0d, vc=%0d",
                               exp_hc, exp_vc);
                    end
                end
            end
        end

        // Verify that we covered all required scenarios
        if (!hc_covered) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Did not reach hc >= 480");
        end
        if (!vc_covered) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Did not reach vc >= 400");
        end
        if (!pattern_checked) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Did not check pattern area");
        end
        if (!non_visible_checked) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Did not check non-visible region");
        end

        // Additional corner case: check boundary conditions
        // We've already checked during the loop, but we can add explicit checks here.
        // The loop above checks every cycle, so boundaries are covered.

        $display("PASS: [REQ_PIXEL_OUTPUT_VISIBLE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000; // 10 ms timeout
        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Simulation timeout");
    end

endmodule
