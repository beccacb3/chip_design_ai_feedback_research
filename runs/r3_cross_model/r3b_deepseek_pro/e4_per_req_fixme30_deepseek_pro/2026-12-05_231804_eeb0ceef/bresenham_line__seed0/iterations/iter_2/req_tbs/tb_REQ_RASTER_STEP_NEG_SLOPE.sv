module tb_REQ_RASTER_STEP_NEG_SLOPE;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;

    // Timeout constant
    localparam int TIMEOUT_CYCLES = 10000;

    // DUT interface signals
    logic clk_i;
    logic rst_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_x_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_y_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_x_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_y_i;
    logic draw_line_i;
    logic read_pixel_i;
    logic busy_o;
    logic x_major_o;
    logic signed [POINT_WIDTH-1:0] major_o;
    logic signed [POINT_WIDTH-1:0] minor_o;
    logic valid_o;

    // DUT instantiation
    bresenham_line #(
        .point_width(POINT_WIDTH),
        .subpixel_width(SUBPIXEL_WIDTH)
    ) dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .pixel0_x_i(pixel0_x_i),
        .pixel0_y_i(pixel0_y_i),
        .pixel1_x_i(pixel1_x_i),
        .pixel1_y_i(pixel1_y_i),
        .draw_line_i(draw_line_i),
        .read_pixel_i(read_pixel_i),
        .busy_o(busy_o),
        .x_major_o(x_major_o),
        .major_o(major_o),
        .minor_o(minor_o),
        .valid_o(valid_o)
    );

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Test control
    initial begin
        // Initialize inputs
        clk_i = 0;
        rst_i = 1;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;

        // Apply reset and hold for a few cycles
        repeat (5) @(posedge clk_i);
        rst_i = 0;
        repeat (5) @(posedge clk_i);

        // Run all test scenarios
        test_neg_slope_y_major();
        test_neg_slope_x_major();
        test_neg_slope_inc_minor();
        test_neg_slope_no_inc_minor();

        $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
        $finish;
    end

    // Helper task: reset DUT and wait for idle
    task automatic reset_and_wait_idle();
        int cycle_count;
        rst_i = 1;
        draw_line_i = 0;
        read_pixel_i = 0;
        repeat (5) @(posedge clk_i);
        rst_i = 0;
        repeat (5) @(posedge clk_i);
        // Wait until not busy with timeout
        cycle_count = 0;
        while (busy_o) begin
            @(posedge clk_i);
            cycle_count++;
            if (cycle_count > TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Timeout waiting for DUT to become idle after reset");
            end
        end
    endtask

    // Helper task: start a line drawing operation
    // Uses non-blocking assignments to avoid races with DUT clock edge
    task automatic start_line(
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0,
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y0,
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x1,
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y1
    );
        int cycle_count;
        // Drive inputs with non-blocking assignments before the clock edge
        pixel0_x_i <= x0;
        pixel0_y_i <= y0;
        pixel1_x_i <= x1;
        pixel1_y_i <= y1;
        draw_line_i <= 1;
        @(posedge clk_i);
        draw_line_i <= 0;
        // Wait for busy to assert with timeout
        cycle_count = 0;
        while (!busy_o) begin
            @(posedge clk_i);
            cycle_count++;
            if (cycle_count > TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Timeout waiting for busy_o to assert after draw_line_i");
            end
        end
    endtask

    // Helper task: read next valid pixel
    // Asserts read_pixel_i, waits for valid_o, captures outputs,
    // then deasserts read_pixel_i on the following cycle.
    task automatic read_pixel(
        output logic signed [POINT_WIDTH-1:0] maj,
        output logic signed [POINT_WIDTH-1:0] min,
        output logic x_maj
    );
        int cycle_count;
        // Assert read_pixel_i using non-blocking assignment
        read_pixel_i <= 1;
        cycle_count = 0;
        // Wait for valid_o with timeout
        while (!valid_o) begin
            @(posedge clk_i);
            cycle_count++;
            if (cycle_count > TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Timeout waiting for valid_o after read_pixel_i");
            end
        end
        // Capture outputs at the same edge where valid_o is high
        maj = major_o;
        min = minor_o;
        x_maj = x_major_o;
        // Deassert read_pixel_i on the next cycle
        @(posedge clk_i);
        read_pixel_i <= 0;
        // Wait one more cycle for DUT to process deassertion
        @(posedge clk_i);
    endtask

    // Helper task: read all remaining pixels until not busy
    task automatic read_all_pixels(
        output logic signed [POINT_WIDTH-1:0] maj_q[$],
        output logic signed [POINT_WIDTH-1:0] min_q[$],
        output logic x_maj_q[$]
    );
        logic signed [POINT_WIDTH-1:0] maj, min;
        logic x_maj;
        int cycle_count;
        cycle_count = 0;
        while (busy_o) begin
            read_pixel(maj, min, x_maj);
            maj_q.push_back(maj);
            min_q.push_back(min);
            x_maj_q.push_back(x_maj);
            cycle_count++;
            if (cycle_count > TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Timeout reading pixels - too many pixels or busy_o stuck high");
            end
        end
    endtask

    // ============================================================
    // Scenario: neg_slope_y_major
    // Y-major line with negative minor slope.
    // For y-major, major coordinate (Y) should decrement each step.
    // ============================================================
    task automatic test_neg_slope_y_major();
        logic signed [POINT_WIDTH-1:0] maj_q[$];
        logic signed [POINT_WIDTH-1:0] min_q[$];
        logic x_maj_q[$];
        int i;

        $display("Running test_neg_slope_y_major...");
        reset_and_wait_idle();

        // Line: (0,0) to (2,-5) -> dx=2, dy=-5, |dy|>|dx| => y-major
        // x_major_o should be 0
        start_line(16'sd0, 16'sd0, 16'sd2, -16'sd5);
        read_all_pixels(maj_q, min_q, x_maj_q);

        // Check that we got at least some pixels
        if (maj_q.size() == 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: No pixels read from DUT");
        end

        // Check x_major_o is 0 for all pixels
        foreach (x_maj_q[i]) begin
            if (x_maj_q[i] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: x_major_o should be 0 for y-major line, got %b at pixel %0d", x_maj_q[i], i);
            end
        end

        // For y-major with negative slope, major (Y) should decrement each step
        for (i = 1; i < maj_q.size(); i++) begin
            if (maj_q[i] >= maj_q[i-1]) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: major_o should decrement each step for y-major neg slope. maj_q[%0d]=%0d, maj_q[%0d]=%0d", i-1, maj_q[i-1], i, maj_q[i]);
            end
        end

        // Check first and last major values
        if (maj_q[0] !== 16'sd0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: first major should be 0, got %0d", maj_q[0]);
        end
        if (maj_q[$] !== -16'sd5) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_y_major: last major should be -5, got %0d", maj_q[$]);
        end

        $display("  neg_slope_y_major PASSED");
    endtask

    // ============================================================
    // Scenario: neg_slope_x_major
    // X-major line with negative minor slope.
    // For x-major, major coordinate (X) should increment each step.
    // ============================================================
    task automatic test_neg_slope_x_major();
        logic signed [POINT_WIDTH-1:0] maj_q[$];
        logic signed [POINT_WIDTH-1:0] min_q[$];
        logic x_maj_q[$];
        int i;

        $display("Running test_neg_slope_x_major...");
        reset_and_wait_idle();

        // Line: (0,0) to (5,-2) -> dx=5, dy=-2, |dx|>|dy| => x-major
        // x_major_o should be 1
        start_line(16'sd0, 16'sd0, 16'sd5, -16'sd2);
        read_all_pixels(maj_q, min_q, x_maj_q);

        // Check that we got at least some pixels
        if (maj_q.size() == 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: No pixels read from DUT");
        end

        // Check x_major_o is 1 for all pixels
        foreach (x_maj_q[i]) begin
            if (x_maj_q[i] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: x_major_o should be 1 for x-major line, got %b at pixel %0d", x_maj_q[i], i);
            end
        end

        // For x-major with negative slope, major (X) should increment each step
        for (i = 1; i < maj_q.size(); i++) begin
            if (maj_q[i] <= maj_q[i-1]) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: major_o should increment each step for x-major neg slope. maj_q[%0d]=%0d, maj_q[%0d]=%0d", i-1, maj_q[i-1], i, maj_q[i]);
            end
        end

        // Check first and last major values
        if (maj_q[0] !== 16'sd0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: first major should be 0, got %0d", maj_q[0]);
        end
        if (maj_q[$] !== 16'sd5) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_x_major: last major should be 5, got %0d", maj_q[$]);
        end

        $display("  neg_slope_x_major PASSED");
    endtask

    // ============================================================
    // Scenario: neg_slope_inc_minor
    // Verify that when error condition is met, minor coordinate
    // is decremented (negative slope) and error term is updated.
    // Use a line where minor increment occurs at known steps.
    // ============================================================
    task automatic test_neg_slope_inc_minor();
        logic signed [POINT_WIDTH-1:0] maj_q[$];
        logic signed [POINT_WIDTH-1:0] min_q[$];
        logic x_maj_q[$];
        int i;
        int minor_changes;

        $display("Running test_neg_slope_inc_minor...");
        reset_and_wait_idle();

        // Line: (0,0) to (3,-3) -> dx=3, dy=-3, equal deltas
        // Bresenham for dx=3, dy=-3: should have minor decrements
        // Expected pixels (x,y): (0,0), (1,-1), (2,-2), (3,-3)
        start_line(16'sd0, 16'sd0, 16'sd3, -16'sd3);
        read_all_pixels(maj_q, min_q, x_maj_q);

        // Check that we got at least some pixels
        if (maj_q.size() == 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: No pixels read from DUT");
        end

        // Count how many times minor changes
        minor_changes = 0;
        for (i = 1; i < min_q.size(); i++) begin
            if (min_q[i] !== min_q[i-1]) begin
                minor_changes++;
                // For negative slope, minor should decrement
                if (min_q[i] >= min_q[i-1]) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: minor should decrement on change. min_q[%0d]=%0d, min_q[%0d]=%0d", i-1, min_q[i-1], i, min_q[i]);
                end
            end
        end

        // We expect at least some minor changes for a diagonal line
        if (minor_changes == 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: expected minor to change at least once for diagonal line");
        end

        // Verify final minor value
        if (min_q[$] !== -16'sd3) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_inc_minor: final minor should be -3, got %0d", min_q[$]);
        end

        $display("  neg_slope_inc_minor PASSED");
    endtask

    // ============================================================
    // Scenario: neg_slope_no_inc_minor
    // Verify that when error condition is NOT met, minor coordinate
    // stays the same while major updates correctly.
    // Use a shallow negative slope line where minor changes rarely.
    // ============================================================
    task automatic test_neg_slope_no_inc_minor();
        logic signed [POINT_WIDTH-1:0] maj_q[$];
        logic signed [POINT_WIDTH-1:0] min_q[$];
        logic x_maj_q[$];
        int i;
        int minor_unchanged_steps;

        $display("Running test_neg_slope_no_inc_minor...");
        reset_and_wait_idle();

        // Line: (0,0) to (10,-1) -> dx=10, dy=-1, very shallow negative slope
        // x-major, minor should stay at 0 for many steps, then change to -1
        start_line(16'sd0, 16'sd0, 16'sd10, -16'sd1);
        read_all_pixels(maj_q, min_q, x_maj_q);

        // Check that we got at least some pixels
        if (maj_q.size() == 0) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: No pixels read from DUT");
        end

        // Count consecutive steps where minor does not change
        minor_unchanged_steps = 0;
        for (i = 1; i < min_q.size(); i++) begin
            if (min_q[i] === min_q[i-1]) begin
                minor_unchanged_steps++;
            end else begin
                // When it does change, it must decrement (negative slope)
                if (min_q[i] >= min_q[i-1]) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: minor should decrement on change. min_q[%0d]=%0d, min_q[%0d]=%0d", i-1, min_q[i-1], i, min_q[i]);
                end
            end
        end

        // For dx=10, dy=-1, we expect many steps with no minor change
        if (minor_unchanged_steps < 5) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: expected many steps with no minor change for shallow line, got %0d unchanged steps", minor_unchanged_steps);
        end

        // Verify major increments each step (x-major)
        for (i = 1; i < maj_q.size(); i++) begin
            if (maj_q[i] <= maj_q[i-1]) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: major should increment each step for x-major. maj_q[%0d]=%0d, maj_q[%0d]=%0d", i-1, maj_q[i-1], i, maj_q[i]);
            end
        end

        // Verify final values
        if (maj_q[$] !== 16'sd10) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: final major should be 10, got %0d", maj_q[$]);
        end
        if (min_q[$] !== -16'sd1) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] neg_slope_no_inc_minor: final minor should be -1, got %0d", min_q[$]);
        end

        $display("  neg_slope_no_inc_minor PASSED");
    endtask

endmodule
