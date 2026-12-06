module tb_REQ_LINE_STATE_INIT;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;

    // DUT interface signals
    logic clk_i;
    logic rst_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_x_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_x_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_y_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_y_i;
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

    // Helper function to extract integer part from fixed-point
    function automatic logic signed [POINT_WIDTH-1:0] int_part(input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] val);
        return val[POINT_WIDTH-1:0];
    endfunction

    // Task to apply reset
    task automatic apply_reset;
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
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0,
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y0,
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x1,
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] y1
    );
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1'b1;
        @(posedge clk_i);
        draw_line_i = 1'b0;
    endtask

    // Task to wait until DUT enters line_state and sample outputs
    task automatic wait_for_line_state_and_sample(
        output logic x_major_val,
        output logic signed [POINT_WIDTH-1:0] major_val,
        output logic signed [POINT_WIDTH-1:0] minor_val,
        output logic busy_val,
        output logic valid_val
    );
        // After draw_line_i, DUT goes: wait_state -> line_prep_state -> line_state -> raster_state
        // Wait for busy_o to go high (indicates left wait_state, entered line_prep_state)
        while (!busy_o) @(posedge clk_i);
        // Now we are in line_prep_state or just entered it
        // Wait one more cycle for line_state to execute and update outputs
        @(posedge clk_i);
        // Now outputs should reflect line_state initialization
        x_major_val = x_major_o;
        major_val = major_o;
        minor_val = minor_o;
        busy_val = busy_o;
        valid_val = valid_o;
    endtask

    // Function to check if a pixel is inside screen
    // Screen boundaries: integer coordinates 0 to (2^POINT_WIDTH - 1)
    function automatic logic is_inside_screen(input logic signed [POINT_WIDTH-1:0] x, y);
        // Use unsigned comparison for screen boundary check
        // Screen range: 0 to 65535 (unsigned)
        return (x >= 0) && (x < (1 << POINT_WIDTH)) && (y >= 0) && (y < (1 << POINT_WIDTH));
    endfunction

    // Main test sequence
    initial begin
        clk_i = 1'b0;
        apply_reset();

        // ============================================
        // Scenario 1: x_major_init, left_inside
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor;
            logic expected_valid;

            // Choose points where dx > dy, so x_major
            // left_pixel is the one with smaller x (since x_major)
            x0 = 32'd10 << SUBPIXEL_WIDTH;  // x=10, subpixel=0
            y0 = 32'd20 << SUBPIXEL_WIDTH;  // y=20
            x1 = 32'd100 << SUBPIXEL_WIDTH; // x=100
            y1 = 32'd30 << SUBPIXEL_WIDTH;  // y=30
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

        // ============================================
        // Scenario 2: y_major_init, left_inside
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor;
            logic expected_valid;

            // Choose points where dy > dx, so y_major
            // left_pixel is the one with smaller y (since y_major)
            x0 = 32'd50 << SUBPIXEL_WIDTH;  // x=50
            y0 = 32'd10 << SUBPIXEL_WIDTH;  // y=10
            x1 = 32'd60 << SUBPIXEL_WIDTH;  // x=60
            y1 = 32'd200 << SUBPIXEL_WIDTH; // y=200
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

        // ============================================
        // Scenario 3: left_outside (x_major case, negative x)
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor;
            logic expected_valid;

            // x_major, left pixel outside screen (negative x)
            x0 = -32'd5 << SUBPIXEL_WIDTH;  // x=-5 (outside)
            y0 = 32'd20 << SUBPIXEL_WIDTH;  // y=20 (inside)
            x1 = 32'd100 << SUBPIXEL_WIDTH; // x=100 (inside)
            y1 = 32'd30 << SUBPIXEL_WIDTH;  // y=30 (inside)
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

        // ============================================
        // Scenario 4: left_outside (y_major case, negative y)
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor;
            logic expected_valid;

            // y_major, left pixel outside screen (negative y)
            x0 = 32'd50 << SUBPIXEL_WIDTH;  // x=50 (inside)
            y0 = -32'd10 << SUBPIXEL_WIDTH; // y=-10 (outside)
            x1 = 32'd60 << SUBPIXEL_WIDTH;  // x=60 (inside)
            y1 = 32'd200 << SUBPIXEL_WIDTH; // y=200 (inside)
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

        // ============================================
        // Scenario 5: left_outside with x beyond max (x > 65535)
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor;
            logic expected_valid;

            // x_major, left pixel x > 65535 (outside)
            x0 = 32'd70000 << SUBPIXEL_WIDTH; // x=70000 (outside, > 65535)
            y0 = 32'd20 << SUBPIXEL_WIDTH;    // y=20 (inside)
            x1 = 32'd80000 << SUBPIXEL_WIDTH; // x=80000 (outside)
            y1 = 32'd30 << SUBPIXEL_WIDTH;    // y=30 (inside)
            // dx=10000, dy=10 -> x_major
            // left_pixel is (70000,20) because x0 < x1
            // x=70000 is outside screen (max is 65535)

            start_draw(x0, y0, x1, y1);
            wait_for_line_state_and_sample(x_major_val, major_val, minor_val, busy_val, valid_val);

            if (x_major_val !== 1'b1)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_xmax: Expected x_major_o=1, got %b", x_major_val);

            expected_major = int_part(x0); // 70000 truncated to 16 bits = 4464
            expected_minor = int_part(y0); // 20
            if (major_val !== expected_major)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_xmax: Expected major_o=%d, got %d", expected_major, major_val);
            if (minor_val !== expected_minor)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_xmax: Expected minor_o=%d, got %d", expected_minor, minor_val);
            if (busy_val !== 1'b1)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_xmax: Expected busy_o=1, got %b", busy_val);

            // The integer part of x is 70000, which is outside (>65535)
            expected_valid = 1'b0;
            if (valid_val !== expected_valid)
                $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] left_outside_xmax: Expected valid_o=%b, got %b", expected_valid, valid_val);

            apply_reset();
        end

        // ============================================
        // Scenario 6: left_inside with boundary values (x=0, y=0)
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor;
            logic expected_valid;

            // x_major, left pixel at (0,0) - inside screen
            x0 = 32'd0; // x=0
            y0 = 32'd0; // y=0
            x1 = 32'd100 << SUBPIXEL_WIDTH; // x=100
            y1 = 32'd50 << SUBPIXEL_WIDTH;  // y=50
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

        // ============================================
        // Scenario 7: left_inside with boundary values (x=65535, y=65535)
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor;
            logic expected_valid;

            // y_major, left pixel at (65535,65535) - inside screen
            x0 = 32'd65535 << SUBPIXEL_WIDTH; // x=65535
            y0 = 32'd65535 << SUBPIXEL_WIDTH; // y=65535
            x1 = 32'd65535 << SUBPIXEL_WIDTH; // x=65535
            y1 = 32'd100 << SUBPIXEL_WIDTH;   // y=100
            // dx=0, dy=-65435 -> y_major (absolute dy=65435)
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

        // ============================================
        // Scenario 8: left_outside with y beyond max
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic x_major_val;
            logic signed [POINT_WIDTH-1:0] major_val, minor_val;
            logic busy_val, valid_val;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor;
            logic expected_valid;

            // y_major, left pixel y > 65535 (outside)
            x0 = 32'd50 << SUBPIXEL_WIDTH;    // x=50 (inside)
            y0 = 32'd70000 << SUBPIXEL_WIDTH; // y=70000 (outside)
            x1 = 32'd60 << SUBPIXEL_WIDTH;    // x=60 (inside)
            y1 = 32'd80000 << SUBPIXEL_WIDTH; // y=80000 (outside)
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
