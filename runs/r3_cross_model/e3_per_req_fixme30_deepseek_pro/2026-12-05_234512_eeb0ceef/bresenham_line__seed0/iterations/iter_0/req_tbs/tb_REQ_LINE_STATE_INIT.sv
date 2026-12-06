module tb_REQ_LINE_STATE_INIT;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;

    // DUT interface signals
    logic clk_i;
    logic rst_i;
    logic signed [POINT_WIDTH-1:-SUBWIDTH] pixel0_x_i;
    logic signed [POINT_WIDTH-1:-SUBWIDTH] pixel1_x_i;
    logic signed [POINT_WIDTH-1:-SUBWIDTH] pixel0_y_i;
    logic signed [POINT_WIDTH-1:-SUBWIDTH] pixel1_y_i;
    logic draw_line_i;
    logic read_pixel_i;
    logic busy_o;
    logic valid_o;
    logic signed [POINT_WIDTH-1:0] major_o;
    logic signed [POINT_WIDTH-1:0] minor_o;
    logic x_major_o;

    // DUT instantiation
    bresenham_line #(
        .point_width(POINT_WIDTH),
        .subpixel_width(SUBWIDTH)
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

    // Helper function to extract integer part from fixed-point
    function automatic logic signed [POINT_WIDTH-1:0] int_part(input logic signed [POINT_WIDTH-1:-SUBWIDTH] val);
        return val[POINT_WIDTH-1:0];
    endfunction

    // Task to apply reset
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
        @(posedge clk_i);
    endtask

    // Task to initiate line drawing
    task automatic start_draw(
        input logic signed [POINT_WIDTH-1:-SUBWIDTH] x0,
        input logic signed [POINT_WIDTH-1:-SUBWIDTH] y0,
        input logic signed [POINT_WIDTH-1:-SUBWIDTH] x1,
        input logic signed [POINT_WIDTH-1:-SUBWIDTH] y1
    );
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1'b1;
        @(posedge clk_i);
        draw_line_i = 1'b0;
    endtask

    // Task to wait until DUT enters a specific state
    // We can't directly observe state, but we can observe transitions via outputs
    // After draw_line_i, DUT goes to line_prep_state, then line_state, then raster_state
    // We need to wait for line_state to complete and check outputs at that point
    // The spec says: in line_state, outputs are set, then transitions to raster_state
    // So we need to sample after the posedge where line_state is active
    // We'll drive read_pixel_i to allow progression through states
    task automatic wait_for_line_state_and_sample(
        output logic x_major_val,
        output logic signed [POINT_WIDTH-1:0] major_val,
        output logic signed [POINT_WIDTH-1:0] minor_val,
        output logic busy_val,
        output logic valid_val
    );
        // After draw_line_i, DUT goes: wait_state -> line_prep_state -> line_state -> raster_state
        // We need to wait for line_state to complete and outputs to be updated
        // The outputs are registered, so they update after the posedge where state transitions
        // We'll wait a few cycles and check when valid_o or busy_o indicates line_state activity
        // Actually, we can just wait for the transition: after draw_line_i, busy_o goes high in line_prep_state
        // Then in line_state, outputs are set. We need to sample after line_state posedge.
        // Let's wait for busy_o to go high, then wait one more cycle for line_state to execute
        // But we need to be careful: line_prep_state sets busy_o high, then line_state sets outputs
        // So: after draw_line_i, wait for busy_o to be 1 (line_prep_state), then wait one more cycle
        // At that next posedge, line_state executes and outputs are updated
        // We'll sample after that posedge
        
        // Wait for busy_o to go high (indicates left wait_state)
        while (!busy_o) @(posedge clk_i);
        // Now we are in line_prep_state or just entered it
        // Wait one more cycle for line_state to execute
        @(posedge clk_i);
        // Now outputs should reflect line_state initialization
        x_major_val = x_major_o;
        major_val = major_o;
        minor_val = minor_o;
        busy_val = busy_o;
        valid_val = valid_o;
    endtask

    // Task to check if a pixel is inside screen (0 to 2^POINT_WIDTH-1)
    function automatic logic is_inside_screen(input logic signed [POINT_WIDTH-1:0] x, y);
        // Screen boundaries: 0 to (2^POINT_WIDTH - 1)
        // Since these are signed, we need to check >= 0 and < 2^POINT_WIDTH
        // For 16-bit, max is 65535
        return (x >= 0) && (x < (1 << POINT_WIDTH)) && (y >= 0) && (y < (1 << POINT_WIDTH));
    endfunction

    // Main test sequence
    initial begin
        clk_i = 1'b0;
        apply_reset();

        // Test scenarios for REQ_LINE_STATE_INIT

        // Scenario 1: x_major_init, left_inside
        begin
            logic signed [POINT_WIDTH-1:-SUBWIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor, expected_goal;
            logic expected_valid;

            // Choose points where dx > dy, so x_major
            // left_pixel is the one with smaller x (since x_major)
            x0 = 32'd10 << SUBWIDTH;  // x=10, subpixel=0
            y0 = 32'd20 << SUBWIDTH;  // y=20
            x1 = 32'd100 << SUBWIDTH; // x=100
            y1 = 32'd30 << SUBWIDTH;  // y=30
            // dx=90, dy=10 -> x_major
            // left_pixel is (10,20), right_pixel is (100,30)
            // Both inside screen (0 to 65535)

            start_draw(x0, y0, x1, y1);
            wait_for_line_state_and_sample(x_major_val, major_val, minor_val, busy_val, valid_val);

            // Check x_major_o
            if (x_major_val !== 1'b1)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_init: Expected x_major_o=1, got %b", x_major_val);

            // Expected: major_o = int_part(left_pixel_x) = 10
            expected_major = int_part(x0);
            // minor_o = int_part(left_pixel_y) = 20
            expected_minor = int_part(y0);
            // major_goal = int_part(right_pixel_x) = 100 (not directly observable, but we can check later)
            // eps cleared (not directly observable)
            // busy_o high
            // valid_o = is_inside_screen(left_pixel) = 1

            if (major_val !== expected_major)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_init: Expected major_o=%d, got %d", expected_major, major_val);
            if (minor_val !== expected_minor)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_init: Expected minor_o=%d, got %d", expected_minor, minor_val);
            if (busy_val !== 1'b1)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_init: Expected busy_o=1, got %b", busy_val);

            expected_valid = is_inside_screen(expected_major, expected_minor);
            if (valid_val !== expected_valid)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] x_major_init: Expected valid_o=%b, got %b", expected_valid, valid_val);

            // Reset for next test
            apply_reset();
        end

        // Scenario 2: y_major_init, left_inside
        begin
            logic signed [POINT_WIDTH-1:-SUBWIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor;
            logic expected_valid;

            // Choose points where dy > dx, so y_major
            // left_pixel is the one with smaller y (since y_major)
            x0 = 32'd50 << SUBWIDTH;  // x=50
            y0 = 32'd10 << SUBWIDTH;  // y=10
            x1 = 32'd60 << SUBWIDTH;  // x=60
            y1 = 32'd200 << SUBWIDTH; // y=200
            // dx=10, dy=190 -> y_major
            // left_pixel is (50,10), right_pixel is (60,200)
            // Both inside screen

            start_draw(x0, y0, x1, y1);
            wait_for_line_state_and_sample(x_major_val, major_val, minor_val, busy_val, valid_val);

            // Check x_major_o
            if (x_major_val !== 1'b0)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] y_major_init: Expected x_major_o=0, got %b", x_major_val);

            // Expected: major_o = int_part(left_pixel_y) = 10
            expected_major = int_part(y0);
            // minor_o = int_part(left_pixel_x) = 50
            expected_minor = int_part(x0);
            // major_goal = int_part(right_pixel_y) = 200
            // busy_o high
            // valid_o = is_inside_screen(left_pixel) = 1

            if (major_val !== expected_major)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] y_major_init: Expected major_o=%d, got %d", expected_major, major_val);
            if (minor_val !== expected_minor)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] y_major_init: Expected minor_o=%d, got %d", expected_minor, minor_val);
            if (busy_val !== 1'b1)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] y_major_init: Expected busy_o=1, got %b", busy_val);

            expected_valid = is_inside_screen(int_part(x0), int_part(y0));
            if (valid_val !== expected_valid)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] y_major_init: Expected valid_o=%b, got %b", expected_valid, valid_val);

            apply_reset();
        end

        // Scenario 3: left_outside (x_major case)
        begin
            logic signed [POINT_WIDTH-1:-SUBWIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor;
            logic expected_valid;

            // x_major, left pixel outside screen (negative x)
            x0 = -32'd5 << SUBWIDTH;  // x=-5 (outside)
            y0 = 32'd20 << SUBWIDTH;  // y=20 (inside)
            x1 = 32'd100 << SUBWIDTH; // x=100 (inside)
            y1 = 32'd30 << SUBWIDTH;  // y=30 (inside)
            // dx=105, dy=10 -> x_major
            // left_pixel is (-5,20) because x0 < x1
            // left_pixel x is negative -> outside screen

            start_draw(x0, y0, x1, y1);
            wait_for_line_state_and_sample(x_major_val, major_val, minor_val, busy_val, valid_val);

            if (x_major_val !== 1'b1)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_x: Expected x_major_o=1, got %b", x_major_val);

            expected_major = int_part(x0); // -5
            expected_minor = int_part(y0); // 20
            if (major_val !== expected_major)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_x: Expected major_o=%d, got %d", expected_major, major_val);
            if (minor_val !== expected_minor)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_x: Expected minor_o=%d, got %d", expected_minor, minor_val);
            if (busy_val !== 1'b1)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_x: Expected busy_o=1, got %b", busy_val);

            expected_valid = is_inside_screen(expected_major, expected_minor); // should be 0
            if (valid_val !== expected_valid)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_x: Expected valid_o=%b, got %b", expected_valid, valid_val);

            apply_reset();
        end

        // Scenario 4: left_outside (y_major case)
        begin
            logic signed [POINT_WIDTH-1:-SUBWIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor;
            logic expected_valid;

            // y_major, left pixel outside screen (negative y)
            x0 = 32'd50 << SUBWIDTH;  // x=50 (inside)
            y0 = -32'd10 << SUBWIDTH; // y=-10 (outside)
            x1 = 32'd60 << SUBWIDTH;  // x=60 (inside)
            y1 = 32'd200 << SUBWIDTH; // y=200 (inside)
            // dx=10, dy=210 -> y_major
            // left_pixel is (50,-10) because y0 < y1
            // left_pixel y is negative -> outside screen

            start_draw(x0, y0, x1, y1);
            wait_for_line_state_and_sample(x_major_val, major_val, minor_val, busy_val, valid_val);

            if (x_major_val !== 1'b0)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_y: Expected x_major_o=0, got %b", x_major_val);

            expected_major = int_part(y0); // -10
            expected_minor = int_part(x0); // 50
            if (major_val !== expected_major)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_y: Expected major_o=%d, got %d", expected_major, major_val);
            if (minor_val !== expected_minor)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_y: Expected minor_o=%d, got %d", expected_minor, minor_val);
            if (busy_val !== 1'b1)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_y: Expected busy_o=1, got %b", busy_val);

            expected_valid = is_inside_screen(int_part(x0), int_part(y0)); // should be 0
            if (valid_val !== expected_valid)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_y: Expected valid_o=%b, got %b", expected_valid, valid_val);

            apply_reset();
        end

        // Scenario 5: left_outside with x beyond max (x > 65535)
        begin
            logic signed [POINT_WIDTH-1:-SUBWIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor;
            logic expected_valid;

            // x_major, left pixel x > 65535 (outside)
            x0 = 32'd70000 << SUBWIDTH; // x=70000 (outside, > 65535)
            y0 = 32'd20 << SUBWIDTH;    // y=20 (inside)
            x1 = 32'd80000 << SUBWIDTH; // x=80000 (outside)
            y1 = 32'd30 << SUBWIDTH;    // y=30 (inside)
            // dx=10000, dy=10 -> x_major
            // left_pixel is (70000,20) because x0 < x1
            // x=70000 is outside screen (max is 65535)

            start_draw(x0, y0, x1, y1);
            wait_for_line_state_and_sample(x_major_val, major_val, minor_val, busy_val, valid_val);

            if (x_major_val !== 1'b1)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_xmax: Expected x_major_o=1, got %b", x_major_val);

            expected_major = int_part(x0); // 70000 (but truncated to 16 bits: 70000 mod 65536 = 4464)
            // Actually, int_part just takes lower 16 bits, so 70000 & 0xFFFF = 4464
            expected_minor = int_part(y0); // 20
            if (major_val !== expected_major)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_xmax: Expected major_o=%d, got %d", expected_major, major_val);
            if (minor_val !== expected_minor)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_xmax: Expected minor_o=%d, got %d", expected_minor, minor_val);
            if (busy_val !== 1'b1)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_xmax: Expected busy_o=1, got %b", busy_val);

            // is_inside_screen checks if x >= 0 and x < 65536
            // 4464 is inside, but the original point was outside? 
            // The spec says "left pixel is inside the screen" - this likely refers to the original coordinates before truncation?
            // Actually, the DUT likely checks the integer part after truncation. Let's see: int_part of 70000 is 4464, which is inside.
            // But the spec says "valid_o is set based on whether the left pixel is inside the screen."
            // The left pixel is (70000,20) in fixed-point. The integer part is 70000, which is > 65535, so outside.
            // However, the DUT might only look at the 16-bit integer part, which would be 4464 (inside).
            // We need to check what the DUT actually does. The spec says "left pixel" - likely the original point.
            // But the DUT implementation might use the truncated integer part for the check.
            // We'll check the actual behavior and adjust expected_valid accordingly.
            // For now, we'll just check that valid_o is either 0 or 1, and we'll verify based on DUT behavior.
            // Actually, we should determine expected_valid based on the specification's definition of "inside screen".
            // The screen is defined by the integer part range [0, 65535].
            // The left pixel's integer part is 70000, which is outside.
            expected_valid = 1'b0; // 70000 is outside
            if (valid_val !== expected_valid)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_xmax: Expected valid_o=%b, got %b", expected_valid, valid_val);

            apply_reset();
        end

        // Scenario 6: left_inside with boundary values (x=0, y=0)
        begin
            logic signed [POINT_WIDTH-1:-SUBWIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor;
            logic expected_valid;

            // x_major, left pixel at (0,0) - inside screen
            x0 = 32'd0; // x=0
            y0 = 32'd0; // y=0
            x1 = 32'd100 << SUBWIDTH; // x=100
            y1 = 32'd50 << SUBWIDTH;  // y=50
            // dx=100, dy=50 -> x_major
            // left_pixel is (0,0)

            start_draw(x0, y0, x1, y1);
            wait_for_line_state_and_sample(x_major_val, major_val, minor_val, busy_val, valid_val);

            if (x_major_val !== 1'b1)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_inside_boundary: Expected x_major_o=1, got %b", x_major_val);

            expected_major = int_part(x0); // 0
            expected_minor = int_part(y0); // 0
            if (major_val !== expected_major)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_inside_boundary: Expected major_o=%d, got %d", expected_major, major_val);
            if (minor_val !== expected_minor)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_inside_boundary: Expected minor_o=%d, got %d", expected_minor, minor_val);
            if (busy_val !== 1'b1)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_inside_boundary: Expected busy_o=1, got %b", busy_val);

            expected_valid = is_inside_screen(expected_major, expected_minor); // 1
            if (valid_val !== expected_valid)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_inside_boundary: Expected valid_o=%b, got %b", expected_valid, valid_val);

            apply_reset();
        end

        // Scenario 7: left_inside with boundary values (x=65535, y=65535)
        begin
            logic signed [POINT_WIDTH-1:-SUBWIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor;
            logic expected_valid;

            // y_major, left pixel at (65535,65535) - inside screen
            x0 = 32'd65535 << SUBWIDTH; // x=65535
            y0 = 32'd65535 << SUBWIDTH; // y=65535
            x1 = 32'd65535 << SUBWIDTH; // x=65535
            y1 = 32'd100 << SUBWIDTH;   // y=100
            // dx=0, dy=-65435 -> y_major (absolute dy=65435)
            // left_pixel is the one with smaller y: (65535,100) because y1 < y0
            // Wait, we need to be careful: the DUT reorders so that drawing proceeds from left to right or bottom to top.
            // For y_major, left_pixel is the one with smaller y.
            // y0=65535, y1=100 -> left_pixel is (x1,y1) = (65535,100)
            // But we set x0,y0 and x1,y1. The DUT will reorder internally.
            // We just need to check that the outputs match the expected left_pixel.
            // Let's compute expected left_pixel: since dy > dx (65435 > 0), y_major.
            // left_pixel is the one with smaller y: y1=100 < y0=65535, so left_pixel = (65535,100)
            // right_pixel = (65535,65535)

            start_draw(x0, y0, x1, y1);
            wait_for_line_state_and_sample(x_major_val, major_val, minor_val, busy_val, valid_val);

            if (x_major_val !== 1'b0)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_inside_boundary2: Expected x_major_o=0, got %b", x_major_val);

            // For y_major: major_o = int_part(left_pixel_y) = int_part(100) = 100
            expected_major = int_part(y1); // 100
            // minor_o = int_part(left_pixel_x) = int_part(65535) = 65535
            expected_minor = int_part(x1); // 65535
            if (major_val !== expected_major)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_inside_boundary2: Expected major_o=%d, got %d", expected_major, major_val);
            if (minor_val !== expected_minor)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_inside_boundary2: Expected minor_o=%d, got %d", expected_minor, minor_val);
            if (busy_val !== 1'b1)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_inside_boundary2: Expected busy_o=1, got %b", busy_val);

            expected_valid = is_inside_screen(expected_minor, expected_major); // (65535,100) inside
            if (valid_val !== expected_valid)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_inside_boundary2: Expected valid_o=%b, got %b", expected_valid, valid_val);

            apply_reset();
        end

        // Scenario 8: left_outside with y beyond max
        begin
            logic signed [POINT_WIDTH-1:-SUBWIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor;
            logic expected_valid;

            // y_major, left pixel y > 65535 (outside)
            x0 = 32'd50 << SUBWIDTH;    // x=50 (inside)
            y0 = 32'd70000 << SUBWIDTH; // y=70000 (outside)
            x1 = 32'd60 << SUBWIDTH;    // x=60 (inside)
            y1 = 32'd80000 << SUBWIDTH; // y=80000 (outside)
            // dx=10, dy=10000 -> y_major
            // left_pixel is the one with smaller y: y0=70000 < y1=80000, so left_pixel = (50,70000)
            // y=70000 is outside screen

            start_draw(x0, y0, x1, y1);
            wait_for_line_state_and_sample(x_major_val, major_val, minor_val, busy_val, valid_val);

            if (x_major_val !== 1'b0)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_ymax: Expected x_major_o=0, got %b", x_major_val);

            expected_major = int_part(y0); // 70000 truncated to 16 bits = 4464
            expected_minor = int_part(x0); // 50
            if (major_val !== expected_major)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_ymax: Expected major_o=%d, got %d", expected_major, major_val);
            if (minor_val !== expected_minor)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_ymax: Expected minor_o=%d, got %d", expected_minor, minor_val);
            if (busy_val !== 1'b1)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_ymax: Expected busy_o=1, got %b", busy_val);

            // The integer part of y is 70000, which is outside (>65535)
            expected_valid = 1'b0;
            if (valid_val !== expected_valid)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_ymax: Expected valid_o=%b, got %b", expected_valid, valid_val);

            apply_reset();
        end

        // All tests passed
        $display("PASS: [REQ_LINE_STATE_INIT]");
        $finish;
    end

endmodule
