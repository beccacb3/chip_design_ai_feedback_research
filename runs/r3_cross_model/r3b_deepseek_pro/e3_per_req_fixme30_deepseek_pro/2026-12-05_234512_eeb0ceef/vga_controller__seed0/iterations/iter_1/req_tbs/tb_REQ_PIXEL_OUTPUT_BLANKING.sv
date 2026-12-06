module tb_REQ_PIXEL_OUTPUT_BLANKING;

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

    // Instantiate DUT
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

    // VGA timing constants (from specification / standard 640x480 @ 60Hz)
    // Horizontal: total 800 pixels
    localparam H_TOTAL      = 800;
    localparam H_SYNC_START = 656;
    localparam H_SYNC_END   = 752;
    localparam H_VISIBLE    = 640;
    // Vertical: total 525 lines
    localparam V_TOTAL      = 525;
    localparam V_SYNC_START = 490;
    localparam V_SYNC_END   = 492;
    localparam V_VISIBLE    = 480;

    // Internal DUT state tracking (we infer from specification)
    // DUT uses clk_25 (clk_50 divided by 2). We track hc, vc, vidon.
    // hc increments on clk_25 rising edge, vc increments when hc wraps and vsenable is high.
    // We model the expected behavior to determine when vidon should be 0.

    reg        clk_25_tb;       // modeled 25 MHz clock
    reg [9:0]  hc_tb;           // modeled horizontal counter
    reg [9:0]  vc_tb;           // modeled vertical counter
    reg        vsenable_tb;     // modeled vsenable
    reg        vidon_tb;        // modeled vidon

    // Model the clock divider: toggle on every clk_50 posedge
    always @(posedge clk_50 or negedge reset_n) begin
        if (!reset_n) begin
            clk_25_tb <= 1'b0;
        end else begin
            clk_25_tb <= ~clk_25_tb;
        end
    end

    // Model horizontal and vertical counters
    always @(posedge clk_25_tb or negedge reset_n) begin
        if (!reset_n) begin
            hc_tb <= 10'd0;
            vc_tb <= 10'd0;
            vsenable_tb <= 1'b0;
        end else begin
            // Horizontal counter
            if (hc_tb == (H_TOTAL - 1)) begin
                hc_tb <= 10'd0;
                // vsenable is set when hc reaches end of line
                vsenable_tb <= 1'b1;
            end else begin
                hc_tb <= hc_tb + 10'd1;
                vsenable_tb <= 1'b0;
            end

            // Vertical counter
            if (vsenable_tb) begin
                if (vc_tb == (V_TOTAL - 1)) begin
                    vc_tb <= 10'd0;
                end else begin
                    vc_tb <= vc_tb + 10'd1;
                end
            end
        end
    end

    // Model vidon
    always @* begin
        if ((hc_tb < H_VISIBLE) && (vc_tb < V_VISIBLE))
            vidon_tb = 1'b1;
        else
            vidon_tb = 1'b0;
    end

    // Task to wait for a specific number of clk_25 cycles
    task automatic wait_clk25_cycles;
        input int cycles;
        int i;
        for (i = 0; i < cycles; i++) begin
            @(posedge clk_25_tb);
        end
    endtask

    // Task to apply reset
    task automatic apply_reset;
        reset_n = 1'b0;
        SW = 9'd0;
        pixel = 3'd0;
        read_data = 3'd0;
        repeat(5) @(posedge clk_50);
        reset_n = 1'b1;
        repeat(2) @(posedge clk_50);
    endtask

    // Task to check RGB outputs are zero
    task automatic check_rgb_zero;
        input [8*20-1:0] context;
        if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs not zero during %0s. VGA_R=%0d, VGA_G=%0d, VGA_B=%0d",
                   context, VGA_R, VGA_G, VGA_B);
        end
    endtask

    // Task to check RGB outputs are non-zero (for visible region)
    task automatic check_rgb_nonzero;
        input [8*20-1:0] context;
        if (VGA_R === 4'd0 && VGA_G === 4'd0 && VGA_B === 4'd0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs unexpectedly zero during %0s. Expected non-zero in visible region.",
                   context);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk_50 = 1'b0;
        reset_n = 1'b0;
        SW = 9'd0;
        pixel = 3'd0;
        read_data = 3'd0;

        // Apply reset
        apply_reset();

        // Wait for a few clk_25 cycles to ensure DUT is out of reset and counters are running
        wait_clk25_cycles(10);

        // ============================================
        // Test 1: Horizontal blanking period
        // ============================================
        // Navigate to a point where hc is in horizontal blanking (hc >= 640 and hc < 800)
        // but vc is in visible region (vc < 480) to isolate horizontal blanking.
        // We'll wait until we are in visible region vertically, then wait for horizontal blanking.
        $display("Test 1: Horizontal blanking period check");

        // Wait until we are in visible vertical region (vc < 480)
        while (vc_tb >= V_VISIBLE) begin
            @(posedge clk_25_tb);
        end

        // Now wait until hc enters horizontal blanking (hc >= 640)
        while (hc_tb < H_VISIBLE) begin
            @(posedge clk_25_tb);
        end

        // We are now in horizontal blanking, vidon_tb should be 0
        if (vidon_tb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Model vidon_tb is not 0 during horizontal blanking.");
        end

        // Check RGB outputs
        check_rgb_zero("horizontal blanking");

        // ============================================
        // Test 2: Vertical blanking period
        // ============================================
        // Navigate to vertical blanking (vc >= 480)
        $display("Test 2: Vertical blanking period check");

        // Wait until vc enters vertical blanking
        while (vc_tb < V_VISIBLE) begin
            @(posedge clk_25_tb);
        end

        // We are now in vertical blanking, vidon_tb should be 0
        if (vidon_tb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Model vidon_tb is not 0 during vertical blanking.");
        end

        // Check RGB outputs
        check_rgb_zero("vertical blanking");

        // ============================================
        // Test 3: Visible region (vidon=1) - ensure outputs are NOT zero
        // This confirms that the blanking check is meaningful and the DUT
        // actually drives non-zero in visible region.
        // ============================================
        $display("Test 3: Visible region check (non-zero expected)");

        // Wait until we are in visible region
        while (!((hc_tb < H_VISIBLE) && (vc_tb < V_VISIBLE))) begin
            @(posedge clk_25_tb);
        end

        if (vidon_tb !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Model vidon_tb is not 1 during visible region.");
        end

        // Check that RGB outputs are non-zero (the DUT should be driving some pattern)
        check_rgb_nonzero("visible region");

        // ============================================
        // Test 4: Horizontal sync pulse region (part of blanking)
        // ============================================
        $display("Test 4: Horizontal sync pulse region check");

        // Wait until hc is in horizontal sync pulse (656 to 751)
        while (!(hc_tb >= H_SYNC_START && hc_tb < H_SYNC_END)) begin
            @(posedge clk_25_tb);
        end

        if (vidon_tb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Model vidon_tb is not 0 during horizontal sync pulse.");
        end

        check_rgb_zero("horizontal sync pulse");

        // ============================================
        // Test 5: Vertical sync pulse region (part of blanking)
        // ============================================
        $display("Test 5: Vertical sync pulse region check");

        // Wait until vc is in vertical sync pulse (490 to 491)
        while (!(vc_tb >= V_SYNC_START && vc_tb < V_SYNC_END)) begin
            @(posedge clk_25_tb);
        end

        if (vidon_tb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Model vidon_tb is not 0 during vertical sync pulse.");
        end

        check_rgb_zero("vertical sync pulse");

        // ============================================
        // Test 6: Back porch region (horizontal)
        // ============================================
        $display("Test 6: Horizontal back porch region check");

        // Wait until hc is in back porch (752 to 799)
        while (!(hc_tb >= H_SYNC_END && hc_tb < H_TOTAL)) begin
            @(posedge clk_25_tb);
        end

        if (vidon_tb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Model vidon_tb is not 0 during horizontal back porch.");
        end

        check_rgb_zero("horizontal back porch");

        // ============================================
        // Test 7: Front porch region (horizontal)
        // ============================================
        $display("Test 7: Horizontal front porch region check");

        // Wait until hc is in front porch (640 to 655)
        while (!(hc_tb >= H_VISIBLE && hc_tb < H_SYNC_START)) begin
            @(posedge clk_25_tb);
        end

        if (vidon_tb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Model vidon_tb is not 0 during horizontal front porch.");
        end

        check_rgb_zero("horizontal front porch");

        // ============================================
        // Test 8: Back porch region (vertical)
        // ============================================
        $display("Test 8: Vertical back porch region check");

        // Wait until vc is in back porch (492 to 524)
        while (!(vc_tb >= V_SYNC_END && vc_tb < V_TOTAL)) begin
            @(posedge clk_25_tb);
        end

        if (vidon_tb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Model vidon_tb is not 0 during vertical back porch.");
        end

        check_rgb_zero("vertical back porch");

        // ============================================
        // Test 9: Front porch region (vertical)
        // ============================================
        $display("Test 9: Vertical front porch region check");

        // Wait until vc is in front porch (480 to 489)
        while (!(vc_tb >= V_VISIBLE && vc_tb < V_SYNC_START)) begin
            @(posedge clk_25_tb);
        end

        if (vidon_tb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Model vidon_tb is not 0 during vertical front porch.");
        end

        check_rgb_zero("vertical front porch");

        // ============================================
        // Test 10: Corner case - transition from visible to blanking
        // ============================================
        $display("Test 10: Transition from visible to blanking");

        // Wait until we are at the last visible pixel horizontally (hc=639) and visible vertically
        while (!(hc_tb == (H_VISIBLE - 1) && vc_tb < V_VISIBLE)) begin
            @(posedge clk_25_tb);
        end

        // Next clk_25 cycle should enter horizontal blanking
        @(posedge clk_25_tb);
        if (vidon_tb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Model vidon_tb is not 0 after transition to horizontal blanking.");
        end
        check_rgb_zero("transition to horizontal blanking");

        // ============================================
        // Test 11: Corner case - transition from blanking to visible
        // ============================================
        $display("Test 11: Transition from blanking to visible");

        // Wait until we are at the last blanking pixel horizontally (hc=799) and visible vertically
        while (!(hc_tb == (H_TOTAL - 1) && vc_tb < V_VISIBLE)) begin
            @(posedge clk_25_tb);
        end

        // Next clk_25 cycle should enter visible region (hc=0)
        @(posedge clk_25_tb);
        if (vidon_tb !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Model vidon_tb is not 1 after transition to visible region.");
        end
        check_rgb_nonzero("transition to visible region");

        // ============================================
        // Test 12: Corner case - last visible line transition to vertical blanking
        // ============================================
        $display("Test 12: Last visible line to vertical blanking transition");

        // Wait until we are at the last visible line (vc=479) and last visible pixel (hc=639)
        while (!(vc_tb == (V_VISIBLE - 1) && hc_tb == (H_VISIBLE - 1))) begin
            @(posedge clk_25_tb);
        end

        // Next clk_25 cycle: hc becomes 640 (horizontal blanking), vc still 479
        @(posedge clk_25_tb);
        if (vidon_tb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Model vidon_tb is not 0 at end of last visible line.");
        end
        check_rgb_zero("end of last visible line");

        // Continue until vc becomes 480 (vertical blanking)
        while (vc_tb == (V_VISIBLE - 1)) begin
            @(posedge clk_25_tb);
        end
        if (vidon_tb !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Model vidon_tb is not 0 during vertical blanking after last line.");
        end
        check_rgb_zero("vertical blanking after last line");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_PIXEL_OUTPUT_BLANKING]");
        $finish;
    end

endmodule
