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

    // Internal DUT state tracking (based on specification)
    // We need to model hc, vc, clk_25, vidon, vid_data, read_addr
    // to independently verify the DUT behavior.

    // Expected values
    reg [10:0] exp_read_addr;
    reg [11:0] exp_vid_data;  // 12-bit vid_data as per spec

    // Internal DUT state model
    reg        clk_25_model;
    reg [9:0]  hc_model;      // horizontal counter (0 to 799 typical for VGA)
    reg [9:0]  vc_model;      // vertical counter (0 to 524 typical for VGA)
    reg        vsenable_model;
    reg        vidon_model;

    // Constants for VGA 640x480 @ 60Hz timing (from specification context)
    // Horizontal: 800 pixels total (0-799)
    // Vertical: 525 lines total (0-524)
    // Visible area: hc < 640, vc < 480
    // Read address generation area: hc < 400 && vc < 480
    localparam H_TOTAL = 800;
    localparam V_TOTAL = 525;
    localparam H_VISIBLE = 640;
    localparam V_VISIBLE = 480;
    localparam H_READ_MAX = 400;
    localparam V_READ_MAX = 480;

    // Task to update the model state on clk_25 rising edge
    task automatic update_model();
        // Toggle clk_25 model (divided by 2 from clk_50)
        clk_25_model = ~clk_25_model;

        if (clk_25_model) begin
            // Increment horizontal counter
            if (hc_model == H_TOTAL - 1) begin
                hc_model = 0;
                vsenable_model = 1;
            end else begin
                hc_model = hc_model + 1;
                vsenable_model = 0;
            end

            // Increment vertical counter
            if (vsenable_model) begin
                if (vc_model == V_TOTAL - 1) begin
                    vc_model = 0;
                end else begin
                    vc_model = vc_model + 1;
                end
            end

            // Determine vidon
            vidon_model = (hc_model < H_VISIBLE) && (vc_model < V_VISIBLE);

            // Compute expected read_addr and vid_data based on specification
            if ((hc_model < H_READ_MAX) && (vc_model < V_READ_MAX)) begin
                // read_addr_active scenario
                exp_read_addr = (hc_model / 10) + (vc_model / 10) * 48;
                exp_vid_data  = 12'd10;
            end else begin
                // read_addr_inactive scenario
                exp_read_addr = 11'd0;
                exp_vid_data  = 12'b101010101010;
            end
        end
    endtask

    // Task to check outputs against expected values
    task automatic check_outputs();
        // Check read_addr
        if (read_addr !== exp_read_addr) begin
            $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr mismatch at time %0t: hc=%0d, vc=%0d, expected=%0d, got=%0d",
                   $time, hc_model, vc_model, exp_read_addr, read_addr);
        end

        // Check vid_data through VGA_R, VGA_G, VGA_B outputs
        // vid_data is 12 bits: bits [11:8] = VGA_R, [7:4] = VGA_G, [3:0] = VGA_B
        // But VGA_R/G/B are 4-bit outputs. When vidon is true, they should reflect vid_data.
        // When vidon is false, outputs should be 0 (black).
        if (vidon_model) begin
            // During visible area, VGA outputs should match vid_data
            if ({VGA_R, VGA_G, VGA_B} !== exp_vid_data) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] vid_data mismatch at time %0t: hc=%0d, vc=%0d, expected=12'h%03h, got=12'h%03h",
                       $time, hc_model, vc_model, exp_vid_data, {VGA_R, VGA_G, VGA_B});
            end
        end else begin
            // Outside visible area, outputs should be 0
            if ({VGA_R, VGA_G, VGA_B} !== 12'h000) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] VGA outputs not zero outside visible area at time %0t: hc=%0d, vc=%0d, got=12'h%03h",
                       $time, hc_model, vc_model, {VGA_R, VGA_G, VGA_B});
            end
        end
    endtask

    // Task to run simulation for a specified number of clk_50 cycles
    task automatic run_cycles(input integer cycles);
        integer i;
        for (i = 0; i < cycles; i = i + 1) begin
            @(posedge clk_50);
            // Update model on clk_50 posedge (clk_25 toggles on clk_50 posedge)
            update_model();
            // Check outputs after a small delay to allow DUT to settle
            #1;
            check_outputs();
        end
    endtask

    // Task to reset the DUT and model
    task automatic do_reset();
        reset_n = 0;
        // Initialize model state
        clk_25_model = 0;
        hc_model = 0;
        vc_model = 0;
        vsenable_model = 0;
        vidon_model = 0;
        exp_read_addr = 0;
        exp_vid_data = 12'b101010101010;

        // Apply reset for a few cycles
        repeat(5) @(posedge clk_50);
        reset_n = 1;
        // Wait a couple more cycles for reset to propagate
        repeat(2) @(posedge clk_50);
    endtask

    // Initial block
    initial begin
        // Initialize inputs
        clk_50    = 0;
        reset_n   = 1;
        SW        = 9'h0;
        pixel     = 3'h0;
        read_data = 3'h0;

        // Apply reset
        do_reset();

        // Run simulation for enough cycles to cover:
        // - read_addr_active scenario (hc < 400 && vc < 480)
        // - read_addr_inactive scenario (otherwise)
        // We need to cover at least one full frame to see both scenarios.
        // Total cycles per frame: H_TOTAL * V_TOTAL * 2 (clk_50 cycles) = 800*525*2 = 840,000
        // That's too many. We'll run enough to see transitions.
        // We'll run for a portion of the frame that covers:
        // 1. Start of frame: hc=0, vc=0 -> read_addr_active
        // 2. hc crossing 400 -> read_addr_inactive (horizontal)
        // 3. vc crossing 480 -> read_addr_inactive (vertical)
        // 4. hc < 400 but vc >= 480 -> read_addr_inactive
        // 5. hc >= 400 but vc < 480 -> read_addr_inactive

        // Run for first 410 horizontal pixels of first line (active region)
        run_cycles(410 * 2);  // *2 because clk_50 cycles = 2 * clk_25 cycles

        // Now hc should be around 410, vc=0 -> read_addr_inactive (hc >= 400)
        // Run to end of line
        run_cycles((H_TOTAL - 410) * 2);

        // Now hc=0, vc=1. Run through many lines until vc=479
        // We need to run (479-1) * H_TOTAL * 2 cycles
        run_cycles(478 * H_TOTAL * 2);

        // Now hc=0, vc=479. Run through this line (active until hc=400)
        run_cycles(400 * 2);

        // Now hc=400, vc=479 -> read_addr_inactive (hc >= 400)
        // Run to end of line
        run_cycles((H_TOTAL - 400) * 2);

        // Now hc=0, vc=480 -> read_addr_inactive (vc >= 480)
        // Run a few lines in vertical blanking
        run_cycles(5 * H_TOTAL * 2);

        // Now run to end of frame and start of next frame to verify wrap-around
        // We are at vc=485 approximately. Run to end of frame (vc=524)
        run_cycles((V_TOTAL - 485) * H_TOTAL * 2);

        // Now we should be at hc=0, vc=0 again (start of new frame)
        // Verify read_addr_active again
        run_cycles(100 * 2);

        // Additional corner case: check boundary at hc=399, vc=479 (last active pixel)
        // We are at hc=100, vc=0. Run to hc=399, vc=479
        // First, run to end of current line
        run_cycles((H_TOTAL - 100) * 2);
        // Now hc=0, vc=1. Run 478 lines
        run_cycles(478 * H_TOTAL * 2);
        // Now hc=0, vc=479. Run 399 pixels
        run_cycles(399 * 2);
        // Now hc=399, vc=479 -> read_addr_active (last active pixel)
        // Run one more pixel to hc=400
        run_cycles(1 * 2);
        // Now hc=400, vc=479 -> read_addr_inactive

        // All checks passed
        $display("PASS: [REQ_READ_ADDR_GENERATION]");
        $finish;
    end

endmodule
