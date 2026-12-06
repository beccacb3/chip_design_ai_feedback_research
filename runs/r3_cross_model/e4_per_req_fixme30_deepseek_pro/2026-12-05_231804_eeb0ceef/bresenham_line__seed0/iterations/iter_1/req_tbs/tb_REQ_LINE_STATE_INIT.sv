module tb_REQ_LINE_STATE_INIT;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;
    localparam WAIT_STATE = 0;
    localparam LINE_PREP_STATE = 1;
    localparam LINE_STATE = 2;
    localparam RASTER_STATE = 3;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_x_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel0_y_i;
    logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] pixel1_x_i;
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

    // Helper function: extract integer part from fixed-point
    function automatic logic signed [POINT_WIDTH-1:0] get_int_part(input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] val);
        return val[POINT_WIDTH-1:0];
    endfunction

    // Helper function: check if a pixel is inside screen (non-negative integer part)
    function automatic logic is_inside_screen(input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x, y);
        return (get_int_part(x) >= 0) && (get_int_part(y) >= 0);
    endfunction

    // Task: reset the DUT
    task automatic reset_dut();
        rst_i = 1;
        draw_line_i = 0;
        read_pixel_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        @(posedge clk_i);
        rst_i = 0;
        @(posedge clk_i);
    endtask

    // Task: drive draw_line_i pulse and wait for line_prep_state to complete
    task automatic start_line_draw(
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0,
        input logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x1, y1
    );
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1;
        @(posedge clk_i);
        draw_line_i = 0;
        // Wait for line_prep_state to finish (busy_o goes high during line_prep_state)
        // After line_prep_state, DUT goes to line_state on next cycle
        // We need to wait until we are in line_state
        // The DUT transitions: wait_state -> line_prep_state (on draw_line_i) -> line_state (next cycle) -> raster_state (next cycle)
        // So after asserting draw_line_i, we wait 2 cycles to be in line_state
        @(posedge clk_i); // transition to line_prep_state
        @(posedge clk_i); // transition to line_state
    endtask

    // Task: verify line_state outputs and transition
    task automatic verify_line_state(
        input logic expected_x_major,
        input logic signed [POINT_WIDTH-1:0] expected_major,
        input logic signed [POINT_WIDTH-1:0] expected_minor,
        input logic signed [POINT_WIDTH-1:0] expected_major_goal,
        input logic expected_valid,
        input string scenario_name
    );
        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: x_major_o mismatch. Expected %b, got %b",
                   scenario_name, expected_x_major, x_major_o);
        end

        // Check major_o
        if (major_o !== expected_major) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: major_o mismatch. Expected %d, got %d",
                   scenario_name, expected_major, major_o);
        end

        // Check minor_o
        if (minor_o !== expected_minor) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: minor_o mismatch. Expected %d, got %d",
                   scenario_name, expected_minor, minor_o);
        end

        // Check busy_o is high
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: busy_o should be high, got %b",
                   scenario_name, busy_o);
        end

        // Check valid_o
        if (valid_o !== expected_valid) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: valid_o mismatch. Expected %b, got %b",
                   scenario_name, expected_valid, valid_o);
        end

        // Check transition to raster_state on next cycle
        @(posedge clk_i);
        // After line_state, DUT should be in raster_state (busy_o still high)
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_STATE_INIT] %s: Did not transition to raster_state (busy_o not high after line_state)",
                   scenario_name);
        end
        // valid_o should be low in raster_state until read_pixel_i is asserted
        // (not strictly required by this REQ, but we check that we left line_state)
    endtask

    // Main test sequence
    initial begin
        clk_i = 0;
        reset_dut();

        // ============================================
        // Scenario 1: x_major_init, left_inside
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic expected_x_major;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor, expected_major_goal;
            logic expected_valid;

            // x_major: |dx| >= |dy|
            // left_inside: left pixel (x0,y0) has non-negative integer parts
            x0 = 32'sh0001_0000; // 1.0
            y0 = 32'sh0002_0000; // 2.0
            x1 = 32'sh0005_0000; // 5.0
            y1 = 32'sh0003_0000; // 3.0

            expected_x_major = 1'b1;
            expected_major = get_int_part(x0); // 1
            expected_minor = get_int_part(y0); // 2
            expected_major_goal = get_int_part(x1); // 5
            expected_valid = is_inside_screen(x0, y0); // 1

            start_line_draw(x0, y0, x1, y1);
            verify_line_state(expected_x_major, expected_major, expected_minor,
                            expected_major_goal, expected_valid, "x_major_init_left_inside");
        end

        // Reset between tests
        reset_dut();

        // ============================================
        // Scenario 2: x_major_init, left_outside
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic expected_x_major;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor, expected_major_goal;
            logic expected_valid;

            // x_major: |dx| >= |dy|
            // left_outside: left pixel (x0,y0) has negative integer part
            x0 = 32'shFFFF_0000; // -1.0
            y0 = 32'sh0002_0000; // 2.0
            x1 = 32'sh0005_0000; // 5.0
            y1 = 32'sh0003_0000; // 3.0

            expected_x_major = 1'b1;
            expected_major = get_int_part(x0); // -1
            expected_minor = get_int_part(y0); // 2
            expected_major_goal = get_int_part(x1); // 5
            expected_valid = is_inside_screen(x0, y0); // 0

            start_line_draw(x0, y0, x1, y1);
            verify_line_state(expected_x_major, expected_major, expected_minor,
                            expected_major_goal, expected_valid, "x_major_init_left_outside");
        end

        // Reset between tests
        reset_dut();

        // ============================================
        // Scenario 3: y_major_init, left_inside
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic expected_x_major;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor, expected_major_goal;
            logic expected_valid;

            // y_major: |dy| > |dx|
            // left_inside: left pixel (x0,y0) has non-negative integer parts
            x0 = 32'sh0001_0000; // 1.0
            y0 = 32'sh0002_0000; // 2.0
            x1 = 32'sh0003_0000; // 3.0
            y1 = 32'sh0006_0000; // 6.0

            expected_x_major = 1'b0;
            expected_major = get_int_part(y0); // 2
            expected_minor = get_int_part(x0); // 1
            expected_major_goal = get_int_part(y1); // 6
            expected_valid = is_inside_screen(x0, y0); // 1

            start_line_draw(x0, y0, x1, y1);
            verify_line_state(expected_x_major, expected_major, expected_minor,
                            expected_major_goal, expected_valid, "y_major_init_left_inside");
        end

        // Reset between tests
        reset_dut();

        // ============================================
        // Scenario 4: y_major_init, left_outside
        // ============================================
        begin
            logic signed [POINT_WIDTH-1:-SUBPIXEL_WIDTH] x0, y0, x1, y1;
            logic expected_x_major;
            logic signed [POINT_WIDTH-1:0] expected_major, expected_minor, expected_major_goal;
            logic expected_valid;

            // y_major: |dy| > |dx|
            // left_outside: left pixel (x0,y0) has negative integer part in y
            x0 = 32'sh0001_0000; // 1.0
            y0 = 32'shFFFF_0000; // -1.0
            x1 = 32'sh0003_0000; // 3.0
            y1 = 32'sh0006_0000; // 6.0

            expected_x_major = 1'b0;
            expected_major = get_int_part(y0); // -1
            expected_minor = get_int_part(x0); // 1
            expected_major_goal = get_int_part(y1); // 6
            expected_valid = is_inside_screen(x0, y0); // 0

            start_line_draw(x0, y0, x1, y1);
            verify_line_state(expected_x_major, expected_major, expected_minor,
                            expected_major_goal, expected_valid, "y_major_init_left_outside");
        end

        // All tests passed
        $display("PASS: [REQ_LINE_STATE_INIT]");
        $finish;
    end

endmodule
