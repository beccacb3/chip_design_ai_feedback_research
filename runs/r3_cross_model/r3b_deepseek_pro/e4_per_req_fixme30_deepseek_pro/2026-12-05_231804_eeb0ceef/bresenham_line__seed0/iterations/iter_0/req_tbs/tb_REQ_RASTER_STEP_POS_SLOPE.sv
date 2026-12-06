module tb_REQ_RASTER_STEP_POS_SLOPE;

    // DUT parameters
    localparam POINT_WIDTH = 16;
    localparam SUBPIXEL_WIDTH = 16;

    // DUT signals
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

    // Local helper for subpixel width
    localparam SUBWIDTH = SUBPIXEL_WIDTH;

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
        clk_i = 0;
        rst_i = 1;
        draw_line_i = 0;
        read_pixel_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;

        // Reset
        repeat(5) @(posedge clk_i);
        rst_i = 0;
        repeat(2) @(posedge clk_i);

        // Run all test scenarios
        test_pos_slope_x_major();
        test_pos_slope_y_major();
        test_pos_slope_inc_minor();
        test_pos_slope_no_inc_minor();

        $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
        $finish;
    end

    // ------------------------------------------------------------
    // Task: reset_dut
    // ------------------------------------------------------------
    task automatic reset_dut();
        rst_i = 1;
        draw_line_i = 0;
        read_pixel_i = 0;
        repeat(3) @(posedge clk_i);
        rst_i = 0;
        repeat(2) @(posedge clk_i);
    endtask

    // ------------------------------------------------------------
    // Task: start_line
    // Sets endpoints and pulses draw_line_i
    // ------------------------------------------------------------
    task automatic start_line(
        input signed [POINT_WIDTH-1:-SUBWIDTH] x0,
        input signed [POINT_WIDTH-1:-SUBWIDTH] y0,
        input signed [POINT_WIDTH-1:-SUBWIDTH] x1,
        input signed [POINT_WIDTH-1:-SUBWIDTH] y1
    );
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        @(posedge clk_i);
        draw_line_i = 1;
        @(posedge clk_i);
        draw_line_i = 0;
    endtask

    // ------------------------------------------------------------
    // Task: read_next_pixel
    // Pulses read_pixel_i and waits for valid_o
    // ------------------------------------------------------------
    task automatic read_next_pixel();
        @(posedge clk_i);
        read_pixel_i = 1;
        @(posedge clk_i);
        read_pixel_i = 0;
        // Wait for valid_o to be asserted
        while (!valid_o) begin
            @(posedge clk_i);
        end
    endtask

    // ------------------------------------------------------------
    // Task: check_pixel
    // Checks major_o, minor_o, x_major_o against expected values
    // ------------------------------------------------------------
    task automatic check_pixel(
        input logic expected_x_major,
        input logic signed [POINT_WIDTH-1:0] expected_major,
        input logic signed [POINT_WIDTH-1:0] expected_minor,
        input string context
    );
        if (x_major_o !== expected_x_major) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: x_major_o mismatch. Expected %b, got %b",
                   context, expected_x_major, x_major_o);
        end
        if (major_o !== expected_major) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: major_o mismatch. Expected %d, got %d",
                   context, expected_major, major_o);
        end
        if (minor_o !== expected_minor) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] %s: minor_o mismatch. Expected %d, got %d",
                   context, expected_minor, minor_o);
        end
    endtask

    // ------------------------------------------------------------
    // Scenario: pos_slope_x_major
    // X-major line with positive minor slope.
    // Line from (0,0) to (3,2). Delta_major=3, delta_minor=2.
    // Expected sequence:
    //   (0,0) -> (1,1) -> (2,1) -> (3,2)
    // eps starts at 0.
    // Step 1: major=1, eps+delta_minor=2 < delta_major=3 => no minor inc, eps=2
    // Step 2: major=2, eps+delta_minor=4 >=3 => minor inc to 2, eps=4-3=1
    // Step 3: major=3, eps+delta_minor=3 >=3 => minor inc to 3? Wait, goal is 3, minor should be 2 at major=3.
    // Let's recalc: start (0,0). eps=0.
    // major=1: 2*eps + delta_minor = 2 < 3 => no inc, eps=2. minor=0? Wait, Bresenham typically increments minor when error crosses threshold.
    // Actually standard Bresenham: error = delta_minor - delta_major? Let's derive from spec:
    // "If the doubled error term plus delta_minor is at least delta_major, the minor coordinate must be incremented and the error term adjusted; otherwise, only the error term is updated."
    // doubled error term = 2*eps.
    // Condition: 2*eps + delta_minor >= delta_major.
    // If true: minor++, eps = eps + delta_minor - delta_major.
    // If false: eps = eps + delta_minor.
    // Start: eps=0, major=0, minor=0.
    // Step to major=1: 2*0 + 2 = 2 < 3 => no inc, eps=2. minor=0.
    // Step to major=2: 2*2 + 2 = 6 >= 3 => inc minor to 1, eps=2+2-3=1.
    // Step to major=3: 2*1 + 2 = 4 >= 3 => inc minor to 2, eps=1+2-3=0.
    // So sequence: (0,0), (1,0), (2,1), (3,2).
    // ------------------------------------------------------------
    task automatic test_pos_slope_x_major();
        logic signed [POINT_WIDTH-1:0] exp_major, exp_minor;
        string ctx;

        reset_dut();
        start_line(16'sd0, 16'sd0, 16'sd3, 16'sd2);

        // Wait for busy to go high then low? Actually we just read pixels.
        // First pixel is output in line_state or raster_state? Spec: line_state sets up initial pixel.
        // We'll read until valid.
        ctx = "pos_slope_x_major";

        // Pixel 0: (0,0)
        read_next_pixel();
        check_pixel(1'b1, 16'sd0, 16'sd0, {ctx, " pixel0"});

        // Pixel 1: (1,0)
        read_next_pixel();
        check_pixel(1'b1, 16'sd1, 16'sd0, {ctx, " pixel1"});

        // Pixel 2: (2,1)
        read_next_pixel();
        check_pixel(1'b1, 16'sd2, 16'sd1, {ctx, " pixel2"});

        // Pixel 3: (3,2)
        read_next_pixel();
        check_pixel(1'b1, 16'sd3, 16'sd2, {ctx, " pixel3"});

        // After goal, valid should deassert eventually. We don't check further.
        $display("PASS: pos_slope_x_major");
    endtask

    // ------------------------------------------------------------
    // Scenario: pos_slope_y_major
    // Y-major line with positive minor slope.
    // Line from (0,0) to (2,3). Delta_major=3 (y), delta_minor=2 (x).
    // Expected sequence:
    //   (0,0) -> (1,1) -> (1,2) -> (2,3)
    // eps=0.
    // major=1: 2*0+2=2 <3 => no inc, eps=2. minor=0.
    // major=2: 2*2+2=6 >=3 => inc minor to 1, eps=2+2-3=1.
    // major=3: 2*1+2=4 >=3 => inc minor to 2, eps=1+2-3=0.
    // Sequence: (0,0), (0,1), (1,2), (2,3) where major=y, minor=x.
    // ------------------------------------------------------------
    task automatic test_pos_slope_y_major();
        logic signed [POINT_WIDTH-1:0] exp_major, exp_minor;
        string ctx;

        reset_dut();
        start_line(16'sd0, 16'sd0, 16'sd2, 16'sd3);

        ctx = "pos_slope_y_major";

        // Pixel 0: (0,0) -> major=y=0, minor=x=0
        read_next_pixel();
        check_pixel(1'b0, 16'sd0, 16'sd0, {ctx, " pixel0"});

        // Pixel 1: (0,1) -> major=y=1, minor=x=0
        read_next_pixel();
        check_pixel(1'b0, 16'sd1, 16'sd0, {ctx, " pixel1"});

        // Pixel 2: (1,2) -> major=y=2, minor=x=1
        read_next_pixel();
        check_pixel(1'b0, 16'sd2, 16'sd1, {ctx, " pixel2"});

        // Pixel 3: (2,3) -> major=y=3, minor=x=2
        read_next_pixel();
        check_pixel(1'b0, 16'sd3, 16'sd2, {ctx, " pixel3"});

        $display("PASS: pos_slope_y_major");
    endtask

    // ------------------------------------------------------------
    // Scenario: pos_slope_inc_minor
    // Explicitly test the condition where minor increments.
    // X-major line from (0,0) to (2,2). Delta_major=2, delta_minor=2.
    // eps=0.
    // major=1: 2*0+2=2 >=2 => inc minor to 1, eps=0+2-2=0.
    // major=2: 2*0+2=2 >=2 => inc minor to 2, eps=0+2-2=0.
    // Sequence: (0,0), (1,1), (2,2).
    // ------------------------------------------------------------
    task automatic test_pos_slope_inc_minor();
        string ctx;

        reset_dut();
        start_line(16'sd0, 16'sd0, 16'sd2, 16'sd2);

        ctx = "pos_slope_inc_minor";

        read_next_pixel();
        check_pixel(1'b1, 16'sd0, 16'sd0, {ctx, " pixel0"});

        read_next_pixel();
        check_pixel(1'b1, 16'sd1, 16'sd1, {ctx, " pixel1"});

        read_next_pixel();
        check_pixel(1'b1, 16'sd2, 16'sd2, {ctx, " pixel2"});

        $display("PASS: pos_slope_inc_minor");
    endtask

    // ------------------------------------------------------------
    // Scenario: pos_slope_no_inc_minor
    // Explicitly test the condition where minor does NOT increment.
    // X-major line from (0,0) to (3,1). Delta_major=3, delta_minor=1.
    // eps=0.
    // major=1: 2*0+1=1 <3 => no inc, eps=1. minor=0.
    // major=2: 2*1+1=3 >=3 => inc minor to 1, eps=1+1-3=-1? Wait, eps can be negative? Spec says error term adjusted.
    // Let's recalc: eps = eps + delta_minor - delta_major = 1+1-3 = -1.
    // major=3: 2*(-1)+1 = -1 <3 => no inc, eps = -1+1 = 0. minor=1.
    // Sequence: (0,0), (1,0), (2,1), (3,1).
    // So at major=1, minor does not increment.
    // ------------------------------------------------------------
    task automatic test_pos_slope_no_inc_minor();
        string ctx;

        reset_dut();
        start_line(16'sd0, 16'sd0, 16'sd3, 16'sd1);

        ctx = "pos_slope_no_inc_minor";

        read_next_pixel();
        check_pixel(1'b1, 16'sd0, 16'sd0, {ctx, " pixel0"});

        read_next_pixel();
        check_pixel(1'b1, 16'sd1, 16'sd0, {ctx, " pixel1"});

        read_next_pixel();
        check_pixel(1'b1, 16'sd2, 16'sd1, {ctx, " pixel2"});

        read_next_pixel();
        check_pixel(1'b1, 16'sd3, 16'sd1, {ctx, " pixel3"});

        $display("PASS: pos_slope_no_inc_minor");
    endtask

endmodule
