// Self-checking testbench for bresenham_line module
// Tests all behaviors and corner cases described in the specification

module tb_bresenham_line;

    // DUT parameters
    parameter point_width = 16;
    parameter subpixel_width = 16;
    parameter wait_state = 0;
    parameter line_prep_state = 1;
    parameter line_state = 2;
    parameter raster_state = 3;

    // Clock and reset
    reg clk_i;
    reg rst_i;

    // DUT inputs
    reg signed [point_width-1:-subpixel_width] pixel0_x_i;
    reg signed [point_width-1:-subpixel_width] pixel0_y_i;
    reg signed [point_width-1:-subpixel_width] pixel1_x_i;
    reg signed [point_width-1:-subpixel_width] pixel1_y_i;
    reg draw_line_i;
    reg read_pixel_i;

    // DUT outputs
    wire busy_o;
    wire valid_o;
    wire signed [point_width-1:0] major_o;
    wire signed [point_width-1:0] minor_o;
    wire x_major_o;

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

    // Test control
    integer test_num;
    integer i;

    // Helper function to convert fixed-point to integer pixel coordinate
    function automatic integer fp_to_pixel(input signed [point_width-1:-subpixel_width] fp_val);
        fp_to_pixel = fp_val >>> subpixel_width;
    endfunction

    // Task to apply reset and wait for stabilization
    task automatic apply_reset();
        rst_i = 1'b1;
        draw_line_i = 1'b0;
        read_pixel_i = 1'b0;
        pixel0_x_i = '0;
        pixel0_y_i = '0;
        pixel1_x_i = '0;
        pixel1_y_i = '0;
        @(posedge clk_i);
        rst_i = 1'b0;
        // Wait additional cycles for DUT to settle into wait_state
        @(posedge clk_i);
        @(posedge clk_i);
    endtask

    // Task to wait for busy to go low
    task automatic wait_not_busy();
        integer timeout;
        timeout = 0;
        while (busy_o && timeout < 10000) begin
            @(posedge clk_i);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: Timeout waiting for busy_o to go low");
        end
    endtask

    // Task to wait for valid_o to go high (with timeout)
    task automatic wait_for_valid();
        integer timeout;
        timeout = 0;
        while (!valid_o && timeout < 10000) begin
            @(posedge clk_i);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: Timeout waiting for valid_o to go high");
        end
    endtask

    // Task to start a line drawing operation and capture x_major_o
    // Returns x_major_o after DUT has entered line_prep_state and computed it
    task automatic start_line(
        input signed [point_width-1:-subpixel_width] x0,
        input signed [point_width-1:-subpixel_width] y0,
        input signed [point_width-1:-subpixel_width] x1,
        input signed [point_width-1:-subpixel_width] y1,
        output integer captured_x_major
    );
        // Wait until not busy
        wait_not_busy();
        
        // Set inputs
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1'b1;
        @(posedge clk_i);
        draw_line_i = 1'b0;
        
        // Wait for DUT to enter line_prep_state and compute x_major_o
        // The DUT samples draw_line_i, transitions to line_prep_state,
        // and computes x_major_o. We need to wait enough cycles for this.
        // Wait for busy_o to go high, then sample x_major_o
        @(posedge clk_i);
        @(posedge clk_i);
        // Now x_major_o should be stable
        captured_x_major = x_major_o;
    endtask

    // Task to read a pixel and verify
    // Waits for valid_o to go high, then checks outputs
    task automatic read_and_verify_pixel(
        input signed [point_width-1:0] exp_major,
        input signed [point_width-1:0] exp_minor,
        input exp_valid
    );
        if (exp_valid) begin
            // Wait for valid_o to be asserted
            wait_for_valid();
        end else begin
            // When expecting invalid, just wait one cycle and check
            @(posedge clk_i);
        end
        
        // Assert read_pixel_i to acknowledge and advance
        read_pixel_i = 1'b1;
        @(posedge clk_i);
        read_pixel_i = 1'b0;
        
        // Check outputs on the cycle after read_pixel_i is deasserted
        // (or on the same cycle if valid was already high)
        if (valid_o !== exp_valid) begin
            $fatal(1, "FAIL: valid_o mismatch. Expected %b, got %b", exp_valid, valid_o);
        end
        
        if (exp_valid) begin
            if (major_o !== exp_major) begin
                $fatal(1, "FAIL: major_o mismatch. Expected %d, got %d", exp_major, major_o);
            end
            if (minor_o !== exp_minor) begin
                $fatal(1, "FAIL: minor_o mismatch. Expected %d, got %d", exp_minor, minor_o);
            end
        end
    endtask

    // Task to compute expected Bresenham line pixels and verify
    task automatic verify_bresenham_line(
        input signed [point_width-1:-subpixel_width] x0_fp,
        input signed [point_width-1:-subpixel_width] y0_fp,
        input signed [point_width-1:-subpixel_width] x1_fp,
        input signed [point_width-1:-subpixel_width] y1_fp,
        input integer expected_x_major
    );
        integer x0, y0, x1, y1;
        integer dx, dy;
        integer err, e2;
        integer major_goal;
        integer delta_major, delta_minor;
        integer minor_slope_positive;
        integer x_major;
        integer major_val, minor_val;
        integer pixel_idx;
        integer max_pixels;
        integer start_major, start_minor;
        
        // Convert to integer pixel coordinates
        x0 = fp_to_pixel(x0_fp);
        y0 = fp_to_pixel(y0_fp);
        x1 = fp_to_pixel(x1_fp);
        y1 = fp_to_pixel(y1_fp);
        
        // Determine major axis
        dx = (x1 > x0) ? (x1 - x0) : (x0 - x1);
        dy = (y1 > y0) ? (y1 - y0) : (y0 - y1);
        
        if (dx >= dy) begin
            x_major = 1;
            delta_major = dx;
            delta_minor = dy;
            if (x1 >= x0) begin
                major_goal = x1;
                major_val = x0;
                minor_val = y0;
                minor_slope_positive = (y1 >= y0) ? 1 : 0;
            end else begin
                major_goal = x0;
                major_val = x1;
                minor_val = y1;
                minor_slope_positive = (y0 >= y1) ? 1 : 0;
            end
        end else begin
            x_major = 0;
            delta_major = dy;
            delta_minor = dx;
            if (y1 >= y0) begin
                major_goal = y1;
                major_val = y0;
                minor_val = x0;
                minor_slope_positive = (x1 >= x0) ? 1 : 0;
            end else begin
                major_goal = y0;
                major_val = y1;
                minor_val = x1;
                minor_slope_positive = (x0 >= x1) ? 1 : 0;
            end
        end
        
        // Verify x_major_o matches expected
        if (expected_x_major !== x_major) begin
            $fatal(1, "FAIL: x_major_o mismatch. Expected %b, got %b", x_major, expected_x_major);
        end
        
        // Compute expected pixels using Bresenham algorithm
        err = 2 * delta_minor - delta_major;
        max_pixels = delta_major + 1;
        
        for (pixel_idx = 0; pixel_idx < max_pixels; pixel_idx = pixel_idx + 1) begin
            // Read and verify pixel
            read_and_verify_pixel(major_val, minor_val, 1'b1);
            
            // Update for next pixel
            if (major_val == major_goal) begin
                // Last pixel reached
                if (pixel_idx != max_pixels - 1) begin
                    $fatal(1, "FAIL: Reached major_goal before expected pixel count");
                end
            end else begin
                // Bresenham step
                if (err > 0) begin
                    if (minor_slope_positive)
                        minor_val = minor_val + 1;
                    else
                        minor_val = minor_val - 1;
                    err = err + 2 * (delta_minor - delta_major);
                end else begin
                    err = err + 2 * delta_minor;
                end
                if (x_major) begin
                    if (x1 >= x0)
                        major_val = major_val + 1;
                    else
                        major_val = major_val - 1;
                end else begin
                    if (y1 >= y0)
                        major_val = major_val + 1;
                    else
                        major_val = major_val - 1;
                end
            end
        end
        
        // After all pixels, read one more time to verify valid goes low
        read_and_verify_pixel('0, '0, 1'b0);
        
        // Verify busy goes low after completion
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: busy_o should be low after line completion");
        end
    endtask

    // Test: Reset behavior
    task automatic test_reset();
        integer dummy_x_major;
        $display("Test %0d: Reset behavior", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        
        // After reset, busy should be low, valid should be low
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: busy_o should be 0 after reset");
        end
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: valid_o should be 0 after reset");
        end
    endtask

    // Test: Simple horizontal line (x-major, positive slope)
    task automatic test_horizontal_line();
        integer captured_x_major;
        $display("Test %0d: Horizontal line (x-major)", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        start_line(16'sh0000, 16'sh0000, 16'sh0005_0000, 16'sh0000, captured_x_major);
        verify_bresenham_line(16'sh0000, 16'sh0000, 16'sh0005_0000, 16'sh0000, captured_x_major);
    endtask

    // Test: Simple vertical line (y-major, positive slope)
    task automatic test_vertical_line();
        integer captured_x_major;
        $display("Test %0d: Vertical line (y-major)", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        start_line(16'sh0000, 16'sh0000, 16'sh0000, 16'sh0005_0000, captured_x_major);
        verify_bresenham_line(16'sh0000, 16'sh0000, 16'sh0000, 16'sh0005_0000, captured_x_major);
    endtask

    // Test: Diagonal line (x-major, positive slope)
    task automatic test_diagonal_x_major();
        integer captured_x_major;
        $display("Test %0d: Diagonal line (x-major, positive slope)", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        start_line(16'sh0000, 16'sh0000, 16'sh0005_0000, 16'sh0003_0000, captured_x_major);
        verify_bresenham_line(16'sh0000, 16'sh0000, 16'sh0005_0000, 16'sh0003_0000, captured_x_major);
    endtask

    // Test: Diagonal line (y-major, positive slope)
    task automatic test_diagonal_y_major();
        integer captured_x_major;
        $display("Test %0d: Diagonal line (y-major, positive slope)", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        start_line(16'sh0000, 16'sh0000, 16'sh0003_0000, 16'sh0005_0000, captured_x_major);
        verify_bresenham_line(16'sh0000, 16'sh0000, 16'sh0003_0000, 16'sh0005_0000, captured_x_major);
    endtask

    // Test: Line with negative slope (x-major)
    task automatic test_negative_slope_x_major();
        integer captured_x_major;
        $display("Test %0d: Negative slope (x-major)", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        start_line(16'sh0000, 16'sh0005_0000, 16'sh0005_0000, 16'sh0000, captured_x_major);
        verify_bresenham_line(16'sh0000, 16'sh0005_0000, 16'sh0005_0000, 16'sh0000, captured_x_major);
    endtask

    // Test: Line with negative slope (y-major)
    task automatic test_negative_slope_y_major();
        integer captured_x_major;
        $display("Test %0d: Negative slope (y-major)", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        start_line(16'sh0000, 16'sh0005_0000, 16'sh0003_0000, 16'sh0000, captured_x_major);
        verify_bresenham_line(16'sh0000, 16'sh0005_0000, 16'sh0003_0000, 16'sh0000, captured_x_major);
    endtask

    // Test: Line drawn right-to-left (x-major)
    task automatic test_right_to_left();
        integer captured_x_major;
        $display("Test %0d: Right-to-left line (x-major)", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        start_line(16'sh0005_0000, 16'sh0000, 16'sh0000, 16'sh0000, captured_x_major);
        verify_bresenham_line(16'sh0005_0000, 16'sh0000, 16'sh0000, 16'sh0000, captured_x_major);
    endtask

    // Test: Line drawn bottom-to-top (y-major)
    task automatic test_bottom_to_top();
        integer captured_x_major;
        $display("Test %0d: Bottom-to-top line (y-major)", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        start_line(16'sh0000, 16'sh0005_0000, 16'sh0000, 16'sh0000, captured_x_major);
        verify_bresenham_line(16'sh0000, 16'sh0005_0000, 16'sh0000, 16'sh0000, captured_x_major);
    endtask

    // Test: Single pixel line (start == end)
    task automatic test_single_pixel();
        integer captured_x_major;
        $display("Test %0d: Single pixel line", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        start_line(16'sh0003_0000, 16'sh0003_0000, 16'sh0003_0000, 16'sh0003_0000, captured_x_major);
        verify_bresenham_line(16'sh0003_0000, 16'sh0003_0000, 16'sh0003_0000, 16'sh0003_0000, captured_x_major);
    endtask

    // Test: Busy signal behavior
    task automatic test_busy_behavior();
        integer captured_x_major;
        $display("Test %0d: Busy signal behavior", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        
        // Start a line
        start_line(16'sh0000, 16'sh0000, 16'sh0003_0000, 16'sh0000, captured_x_major);
        
        // busy_o should be high while line is being drawn
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: busy_o should be high after draw_line_i");
        end
        
        // Read all pixels
        read_and_verify_pixel(0, 0, 1'b1);
        read_and_verify_pixel(1, 0, 1'b1);
        read_and_verify_pixel(2, 0, 1'b1);
        read_and_verify_pixel(3, 0, 1'b1);
        read_and_verify_pixel('0, '0, 1'b0);
        
        // busy_o should be low after completion
        if (busy_o !== 1'b0) begin
            $fatal(1, "FAIL: busy_o should be low after line completion");
        end
    endtask

    // Test: Draw line while busy (should be ignored or queued)
    task automatic test_draw_while_busy();
        integer captured_x_major;
        $display("Test %0d: Draw line while busy", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        
        // Start first line
        start_line(16'sh0000, 16'sh0000, 16'sh0003_0000, 16'sh0000, captured_x_major);
        
        // Try to start another line while busy
        draw_line_i = 1'b1;
        @(posedge clk_i);
        draw_line_i = 1'b0;
        
        // Complete first line
        read_and_verify_pixel(0, 0, 1'b1);
        read_and_verify_pixel(1, 0, 1'b1);
        read_and_verify_pixel(2, 0, 1'b1);
        read_and_verify_pixel(3, 0, 1'b1);
        read_and_verify_pixel('0, '0, 1'b0);
        
        // Now start a new line and verify it works
        start_line(16'sh0000, 16'sh0000, 16'sh0000, 16'sh0002_0000, captured_x_major);
        verify_bresenham_line(16'sh0000, 16'sh0000, 16'sh0000, 16'sh0002_0000, captured_x_major);
    endtask

    // Test: Subpixel precision
    task automatic test_subpixel_precision();
        integer captured_x_major;
        $display("Test %0d: Subpixel precision", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        // Use subpixel values that should round to same integer pixels
        start_line(16'sh0000_8000, 16'sh0000_8000, 16'sh0003_8000, 16'sh0000_8000, captured_x_major);
        verify_bresenham_line(16'sh0000_8000, 16'sh0000_8000, 16'sh0003_8000, 16'sh0000_8000, captured_x_major);
    endtask

    // Test: Negative coordinates
    task automatic test_negative_coordinates();
        integer captured_x_major;
        $display("Test %0d: Negative coordinates", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        start_line(-16'sh0003_0000, -16'sh0003_0000, -16'sh0000, -16'sh0000, captured_x_major);
        verify_bresenham_line(-16'sh0003_0000, -16'sh0003_0000, -16'sh0000, -16'sh0000, captured_x_major);
    endtask

    // Test: Steep line (dy >> dx)
    task automatic test_steep_line();
        integer captured_x_major;
        $display("Test %0d: Steep line (dy >> dx)", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        start_line(16'sh0000, 16'sh0000, 16'sh0001_0000, 16'sh000A_0000, captured_x_major);
        verify_bresenham_line(16'sh0000, 16'sh0000, 16'sh0001_0000, 16'sh000A_0000, captured_x_major);
    endtask

    // Test: Shallow line (dx >> dy)
    task automatic test_shallow_line();
        integer captured_x_major;
        $display("Test %0d: Shallow line (dx >> dy)", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        start_line(16'sh0000, 16'sh0000, 16'sh000A_0000, 16'sh0001_0000, captured_x_major);
        verify_bresenham_line(16'sh0000, 16'sh0000, 16'sh000A_0000, 16'sh0001_0000, captured_x_major);
    endtask

    // Test: read_pixel_i without valid data
    task automatic test_read_without_valid();
        $display("Test %0d: read_pixel_i without valid data", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        
        // Try to read without starting a line
        read_pixel_i = 1'b1;
        @(posedge clk_i);
        read_pixel_i = 1'b0;
        @(posedge clk_i);
        
        // valid_o should be low
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: valid_o should be low when no line is being drawn");
        end
    endtask

    // Test: Multiple consecutive lines
    task automatic test_multiple_lines();
        integer captured_x_major;
        $display("Test %0d: Multiple consecutive lines", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        
        // First line
        start_line(16'sh0000, 16'sh0000, 16'sh0003_0000, 16'sh0000, captured_x_major);
        verify_bresenham_line(16'sh0000, 16'sh0000, 16'sh0003_0000, 16'sh0000, captured_x_major);
        
        // Second line
        start_line(16'sh0000, 16'sh0000, 16'sh0000, 16'sh0003_0000, captured_x_major);
        verify_bresenham_line(16'sh0000, 16'sh0000, 16'sh0000, 16'sh0003_0000, captured_x_major);
        
        // Third line
        start_line(16'sh0002_0000, 16'sh0002_0000, 16'sh0005_0000, 16'sh0005_0000, captured_x_major);
        verify_bresenham_line(16'sh0002_0000, 16'sh0002_0000, 16'sh0005_0000, 16'sh0005_0000, captured_x_major);
    endtask

    // Test: Exact 45-degree diagonal
    task automatic test_45_degree();
        integer captured_x_major;
        $display("Test %0d: 45-degree diagonal", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        start_line(16'sh0000, 16'sh0000, 16'sh0005_0000, 16'sh0005_0000, captured_x_major);
        verify_bresenham_line(16'sh0000, 16'sh0000, 16'sh0005_0000, 16'sh0005_0000, captured_x_major);
    endtask

    // Test: Large coordinate values
    task automatic test_large_coordinates();
        integer captured_x_major;
        $display("Test %0d: Large coordinate values", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        start_line(16'sh0100_0000, 16'sh0100_0000, 16'sh0105_0000, 16'sh0103_0000, captured_x_major);
        verify_bresenham_line(16'sh0100_0000, 16'sh0100_0000, 16'sh0105_0000, 16'sh0103_0000, captured_x_major);
    endtask

    // Test: Zero-length line with subpixel offset
    task automatic test_zero_length_subpixel();
        integer captured_x_major;
        $display("Test %0d: Zero-length line with subpixel offset", test_num);
        test_num = test_num + 1;
        
        apply_reset();
        start_line(16'sh0005_8000, 16'sh0005_8000, 16'sh0005_8000, 16'sh0005_8000, captured_x_major);
        verify_bresenham_line(16'sh0005_8000, 16'sh0005_8000, 16'sh0005_8000, 16'sh0005_8000, captured_x_major);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk_i = 1'b0;
        rst_i = 1'b0;
        draw_line_i = 1'b0;
        read_pixel_i = 1'b0;
        pixel0_x_i = '0;
        pixel0_y_i = '0;
        pixel1_x_i = '0;
        pixel1_y_i = '0;
        test_num = 1;
        
        // Apply initial reset
        apply_reset();
        
        // Run all tests
        test_reset();
        test_horizontal_line();
        test_vertical_line();
        test_diagonal_x_major();
        test_diagonal_y_major();
        test_negative_slope_x_major();
        test_negative_slope_y_major();
        test_right_to_left();
        test_bottom_to_top();
        test_single_pixel();
        test_busy_behavior();
        test_draw_while_busy();
        test_subpixel_precision();
        test_negative_coordinates();
        test_steep_line();
        test_shallow_line();
        test_read_without_valid();
        test_multiple_lines();
        test_45_degree();
        test_large_coordinates();
        test_zero_length_subpixel();
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
