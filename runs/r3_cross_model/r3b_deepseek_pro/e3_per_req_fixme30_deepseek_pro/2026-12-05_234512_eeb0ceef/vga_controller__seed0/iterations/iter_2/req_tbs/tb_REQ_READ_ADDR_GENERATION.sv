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

    // Expected values
    reg [10:0] exp_read_addr;

    // Internal DUT state model
    reg        clk_25_model;
    reg [9:0]  hc_model;
    reg [9:0]  vc_model;
    reg        vsenable_model;

    // Constants for VGA 640x480 @ 60Hz timing
    localparam H_TOTAL    = 800;
    localparam V_TOTAL    = 525;
    localparam H_READ_MAX = 400;
    localparam V_READ_MAX = 480;

    // Track previous VGA_HS to detect clk_25 rising edges
    reg prev_VGA_HS;
    reg prev_VGA_VS;

    // Task to update the model state based on DUT output transitions
    task automatic update_model();
        // Detect clk_25 rising edge by monitoring VGA_HS changes
        // VGA_HS is synchronous to clk_25, so transitions indicate clk_25 edges
        if (VGA_HS !== prev_VGA_HS || VGA_VS !== prev_VGA_VS) begin
            // A clk_25 edge occurred; update model counters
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

                // Compute expected read_addr based on specification
                if ((hc_model < H_READ_MAX) && (vc_model < V_READ_MAX)) begin
                    // read_addr_active scenario
                    exp_read_addr = (hc_model / 10) + (vc_model / 10) * 48;
                end else begin
                    // read_addr_inactive scenario
                    exp_read_addr = 11'd0;
                end
            end
        end

        prev_VGA_HS = VGA_HS;
        prev_VGA_VS = VGA_VS;
    endtask

    // Task to check read_addr output against expected value
    task automatic check_outputs();
        if (read_addr !== exp_read_addr) begin
            $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr mismatch at time %0t: hc=%0d, vc=%0d, expected=%0d, got=%0d",
                   $time, hc_model, vc_model, exp_read_addr, read_addr);
        end
    endtask

    // Task to run simulation for a specified number of clk_50 cycles
    task automatic run_cycles(input integer cycles);
        integer i;
        for (i = 0; i < cycles; i = i + 1) begin
            @(posedge clk_50);
            update_model();
            // Wait for DUT outputs to settle after clk_25 edge
            #1;
            check_outputs();
        end
    endtask

    // Task to reset the DUT and model
    task automatic do_reset();
        reset_n = 0;
        clk_25_model = 0;
        hc_model = 0;
        vc_model = 0;
        vsenable_model = 0;
        exp_read_addr = 0;
        prev_VGA_HS = 1'bx;
        prev_VGA_VS = 1'bx;

        repeat(5) @(posedge clk_50);
        reset_n = 1;
        // Wait for DUT to come out of reset and stabilize
        repeat(5) @(posedge clk_50);
        // Initialize prev values after reset
        prev_VGA_HS = VGA_HS;
        prev_VGA_VS = VGA_VS;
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

        // Scenario 1: read_addr_active at start of frame (hc=0, vc=0)
        // Run for first 410 horizontal pixels of first line
        run_cycles(410 * 2);

        // Scenario 2: read_addr_inactive when hc >= 400, vc < 480
        // Currently at hc=410, vc=0. Run to end of line.
        run_cycles((H_TOTAL - 410) * 2);

        // Scenario 3: read_addr_active across multiple lines
        // Now at hc=0, vc=1. Run through lines until vc=479.
        run_cycles(478 * H_TOTAL * 2);

        // Now at hc=0, vc=479. Run through active region of this line.
        run_cycles(400 * 2);

        // Scenario 4: read_addr_inactive when hc >= 400, vc < 480
        // Now at hc=400, vc=479. Run to end of line.
        run_cycles((H_TOTAL - 400) * 2);

        // Scenario 5: read_addr_inactive when vc >= 480
        // Now at hc=0, vc=480. Run several lines in vertical blanking.
        run_cycles(5 * H_TOTAL * 2);

        // Scenario 6: read_addr_inactive when both hc >= 400 and vc >= 480
        // Already covered by running through vertical blanking region.

        // Run to end of frame and verify wrap-around to next frame
        run_cycles((V_TOTAL - 485) * H_TOTAL * 2);

        // Scenario 7: read_addr_active at start of new frame
        // Now at hc=0, vc=0. Verify active region again.
        run_cycles(100 * 2);

        // Scenario 8: Boundary check at hc=399, vc=479 (last active pixel)
        // Currently at hc=100, vc=0. Run to end of line.
        run_cycles((H_TOTAL - 100) * 2);
        // Now at hc=0, vc=1. Run 478 lines.
        run_cycles(478 * H_TOTAL * 2);
        // Now at hc=0, vc=479. Run 399 pixels.
        run_cycles(399 * 2);
        // Now at hc=399, vc=479 (last active pixel). Run one more pixel.
        run_cycles(1 * 2);
        // Now at hc=400, vc=479 (first inactive pixel horizontally).

        // Scenario 9: Boundary check at hc=399, vc=480 (vc just past active)
        // Run to end of line, then to hc=399 on next line.
        run_cycles((H_TOTAL - 400) * 2);
        // Now at hc=0, vc=480. Run 399 pixels.
        run_cycles(399 * 2);
        // Now at hc=399, vc=480 (inactive due to vc >= 480).

        // Scenario 10: Boundary check at hc=400, vc=480
        run_cycles(1 * 2);
        // Now at hc=400, vc=480 (inactive due to both conditions).

        // All checks passed
        $display("PASS: [REQ_READ_ADDR_GENERATION]");
        $finish;
    end

endmodule
