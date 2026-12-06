module tb_REQ_WAIT_STATE;

    // DUT parameters
    localparam point_width = 16;
    localparam subpixel_width = 16;

    // DUT interface signals
    logic clk_i;
    logic rst_i;
    logic signed [point_width-1:-subpixel_width] pixel0_x_i;
    logic signed [point_width-1:-subpixel_width] pixel0_y_i;
    logic signed [point_width-1:-subpixel_width] pixel1_x_i;
    logic signed [point_width-1:-subpixel_width] pixel1_y_i;
    logic draw_line_i;
    logic read_pixel_i;
    logic busy_o;
    logic valid_o;
    logic signed [point_width-1:0] major_o;
    logic signed [point_width-1:0] minor_o;
    logic x_major_o;

    // DUT instantiation
    bresenham_line #(
        .point_width(point_width),
        .subpixel_width(subpixel_width)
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

    // Helper function: absolute value
    function automatic int abs_val(input int val);
        return (val < 0) ? -val : val;
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        rst_i <= 1'b1;
        draw_line_i <= 1'b0;
        read_pixel_i <= 1'b0;
        pixel0_x_i <= '0;
        pixel0_y_i <= '0;
        pixel1_x_i <= '0;
        pixel1_y_i <= '0;
        @(posedge clk_i);
        rst_i <= 1'b0;
        @(posedge clk_i);
    endtask

    // Task: wait for N clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk_i);
    endtask

    // Task: check wait_state idle behavior
    task automatic check_wait_state_idle();
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 0 in wait_state, got %b", busy_o);
        end
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 0 in wait_state, got %b", valid_o);
        end
    endtask

    // Task: initiate draw_line and wait for DUT to sample it
    task automatic initiate_draw(
        input int x0, y0, x1, y1
    );
        pixel0_x_i <= x0;
        pixel0_y_i <= y0;
        pixel1_x_i <= x1;
        pixel1_y_i <= y1;
        draw_line_i <= 1'b1;
        @(posedge clk_i);
        draw_line_i <= 1'b0;
        @(posedge clk_i); // DUT samples draw_line_i and transitions to line_prep_state
    endtask

    // Task: wait for valid_o to become 1 with timeout
    task automatic wait_for_valid(input int timeout_cycles, input string scenario_name);
        int cnt;
        cnt = 0;
        while (valid_o !== 1'b1 && cnt < timeout_cycles) begin
            @(posedge clk_i);
            cnt = cnt + 1;
        end
        if (valid_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: valid_o did not assert within %0d cycles", scenario_name, timeout_cycles);
        end
    endtask

    // Task: drain remaining pixels until line completes
    task automatic drain_line(input string scenario_name);
        int timeout;
        timeout = 10000;
        while (busy_o && timeout > 0) begin
            if (valid_o) begin
                read_pixel_i <= 1'b1;
                @(posedge clk_i);
                read_pixel_i <= 1'b0;
                @(posedge clk_i);
            end else begin
                @(posedge clk_i);
            end
            timeout = timeout - 1;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: line did not complete within timeout", scenario_name);
        end
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: busy_o should be 0 after line completion", scenario_name);
        end
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: valid_o should be 0 after line completion", scenario_name);
        end
    endtask

    // Task: run a complete scenario and verify the first output pixel
    task automatic run_scenario(
        input int x0, y0, x1, y1,
        input int expected_first_major, expected_first_minor,
        input int expected_x_major,
        input string scenario_name
    );
        int xdiff, ydiff;
        int left_x, left_y, right_x, right_y;
        int minor_slope_positive_expected;

        xdiff = abs_val(x1 - x0);
        ydiff = abs_val(y1 - y0);

        if (xdiff >= ydiff) begin
            if (x0 <= x1) begin
                left_x = x0; left_y = y0;
                right_x = x1; right_y = y1;
            end else begin
                left_x = x1; left_y = y1;
                right_x = x0; right_y = y0;
            end
            minor_slope_positive_expected = (right_y >= left_y) ? 1 : 0;
        end else begin
            if (y0 <= y1) begin
                left_x = x0; left_y = y0;
                right_x = x1; right_y = y1;
            end else begin
                left_x = x1; left_y = y1;
                right_x = x0; right_y = y0;
            end
            minor_slope_positive_expected = (right_x >= left_x) ? 1 : 0;
        end

        initiate_draw(x0, y0, x1, y1);

        // After initiate_draw, DUT has transitioned to line_prep_state
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: busy_o should be 1 after draw_line_i, got %b", scenario_name, busy_o);
        end
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: valid_o should be 0 after draw_line_i, got %b", scenario_name, valid_o);
        end

        // Wait for DUT to produce first valid pixel
        wait_for_valid(100, scenario_name);

        // Now valid_o is high, check the first pixel coordinates
        if (x_major_o !== expected_x_major) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: x_major_o expected %b, got %b", scenario_name, expected_x_major, x_major_o);
        end

        if (major_o !== expected_first_major) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: first major_o expected %d, got %d", scenario_name, expected_first_major, major_o);
        end
        if (minor_o !== expected_first_minor) begin
            $fatal(1, "FAIL: [REQ_WAIT_STATE] %s: first minor_o expected %d, got %d", scenario_name, expected_first_minor, minor_o);
        end

        // Drain remaining pixels until line completes
        drain_line(scenario_name);
    endtask

    // Main test sequence
    initial begin
        clk_i = 1'b0;
        apply_reset();

        // After reset, should be in wait_state
        check_wait_state_idle();

        // ============================================
        // Scenario: draw_started (basic transition)
        // ============================================
        begin
            // (0,0) to (10,5): xdiff=10, ydiff=5, x_major=1
            // left=(0,0), right=(10,5), minor_slope_positive=1
            // First pixel: (0,0)
            run_scenario(0, 0, 10, 5, 0, 0, 1'b1, "draw_started");
        end

        // ============================================
        // Scenario: x_reversed (x0 > x1, x is major)
        // ============================================
        begin
            // (10,0) to (0,5): xdiff=10, ydiff=5, x_major=1
            // left=(0,5), right=(10,0), minor_slope_positive=0
            // First pixel: (0,5)
            run_scenario(10, 0, 0, 5, 0, 5, 1'b1, "x_reversed");
        end

        // ============================================
        // Scenario: x_normal (x0 <= x1, x is major)
        // ============================================
        begin
            // (0,5) to (10,0): xdiff=10, ydiff=5, x_major=1
            // left=(0,5), right=(10,0), minor_slope_positive=0
            // First pixel: (0,5)
            run_scenario(0, 5, 10, 0, 0, 5, 1'b1, "x_normal");
        end

        // ============================================
        // Scenario: y_reversed (y0 > y1, y is major)
        // ============================================
        begin
            // (0,10) to (5,0): xdiff=5, ydiff=10, x_major=0
            // left=(0,0), right=(5,10), minor_slope_positive=1
            // First pixel: (0,0)
            run_scenario(0, 10, 5, 0, 0, 0, 1'b0, "y_reversed");
        end

        // ============================================
        // Scenario: y_normal (y0 <= y1, y is major)
        // ============================================
        begin
            // (5,0) to (0,10): xdiff=5, ydiff=10, x_major=0
            // left=(0,0), right=(5,10), minor_slope_positive=1
            // First pixel: (0,0)
            run_scenario(5, 0, 0, 10, 0, 0, 1'b0, "y_normal");
        end

        // ============================================
        // Scenario: horizontal_line (y0 == y1)
        // ============================================
        begin
            // (0,5) to (10,5): xdiff=10, ydiff=0, x_major=1
            // left=(0,5), right=(10,5), minor_slope_positive=1
            // First pixel: (0,5)
            run_scenario(0, 5, 10, 5, 0, 5, 1'b1, "horizontal_line");
        end

        // ============================================
        // Scenario: vertical_line (x0 == x1)
        // ============================================
        begin
            // (5,0) to (5,10): xdiff=0, ydiff=10, x_major=0
            // left=(5,0), right=(5,10), minor_slope_positive=1
            // First pixel: (5,0)
            run_scenario(5, 0, 5, 10, 0, 5, 1'b0, "vertical_line");
        end

        // ============================================
        // Scenario: single_point (x0==x1, y0==y1)
        // ============================================
        begin
            // (3,3) to (3,3): xdiff=0, ydiff=0, x_major=1
            // left=(3,3), right=(3,3), minor_slope_positive=1
            // First pixel: (3,3)
            run_scenario(3, 3, 3, 3, 3, 3, 1'b1, "single_point");
        end

        // ============================================
        // Check that draw_line_i is ignored when busy
        // ============================================
        begin
            initiate_draw(0, 0, 10, 10);
            if (busy_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] busy_o should be 1 after draw_line_i");
            end
            // Attempt to start another line while busy
            draw_line_i <= 1'b1;
            @(posedge clk_i);
            draw_line_i <= 1'b0;
            @(posedge clk_i);
            // DUT should ignore and continue with first line
            wait_for_valid(100, "busy_ignore");
            if (valid_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] valid_o should be 1 for first line even after second draw attempt");
            end
            if (major_o !== 0 || minor_o !== 0) begin
                $fatal(1, "FAIL: [REQ_WAIT_STATE] Second draw_line_i should be ignored when busy, got major=%d minor=%d", major_o, minor_o);
            end
            // Drain remaining pixels
            drain_line("busy_ignore");
        end

        $display("PASS: [REQ_WAIT_STATE]");
        $finish;
    end

endmodule
