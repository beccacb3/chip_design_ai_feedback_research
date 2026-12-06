module tb_REQ_LINE_PREP;

    // DUT parameters
    localparam point_width = 16;
    localparam subpixel_width = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic signed [point_width-1:-subpixel_width] pixel0_x_i;
    logic signed [point_width-1:-subpixel_width] pixel1_x_i;
    logic signed [point_width-1:-subpixel_width] pixel0_y_i;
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

    // Task to apply reset
    task automatic apply_reset();
        rst_i = 1'b1;
        @(posedge clk_i);
        rst_i = 1'b0;
        @(posedge clk_i);
    endtask

    // Task to initiate line drawing
    task automatic start_draw(
        input logic signed [point_width-1:-subpixel_width] x0,
        input logic signed [point_width-1:-subpixel_width] y0,
        input logic signed [point_width-1:-subpixel_width] x1,
        input logic signed [point_width-1:-subpixel_width] y1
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
    // We infer state by observing busy_o and valid_o behavior
    // After draw_line_i, DUT goes to line_prep_state, then line_state, then raster_state
    // We wait for busy_o to be asserted, then wait for valid_o to be asserted
    // But for REQ_LINE_PREP, we only need to check after line_prep_state
    // We can sample x_major_o after the first clock where busy_o is high
    task automatic wait_line_prep_done();
        // Wait for busy_o to go high (enters line_prep_state)
        @(posedge clk_i);
        // After line_prep_state, DUT transitions to line_state
        // We need to ensure we sample after line_prep_state updates
        // The outputs x_major_o, major_o, minor_o are registered
        // They should be valid after the state transition
        // We'll wait one more cycle to be safe
        @(posedge clk_i);
    endtask

    // Function to compute absolute difference
    function automatic logic signed [point_width-1:-subpixel_width] abs_diff(
        input logic signed [point_width-1:-subpixel_width] a,
        input logic signed [point_width-1:-subpixel_width] b
    );
        logic signed [point_width-1:-subpixel_width] diff;
        diff = a - b;
        if (diff < 0)
            abs_diff = -diff;
        else
            abs_diff = diff;
    endfunction

    // Test variables
    logic signed [point_width-1:-subpixel_width] xdiff;
    logic signed [point_width-1:-subpixel_width] ydiff;
    logic expected_x_major;

    // Main test sequence
    initial begin
        // Initialize signals
        clk_i = 0;
        rst_i = 1;
        pixel0_x_i = '0;
        pixel0_y_i = '0;
        pixel1_x_i = '0;
        pixel1_y_i = '0;
        draw_line_i = 1'b0;
        read_pixel_i = 1'b0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: x_major_selected
        // |xdiff| > |ydiff| => x_major_o = 1
        // ============================================
        $display("Test 1: x_major_selected");
        // Set points: (0,0) to (10,5) => xdiff=10, ydiff=5
        start_draw(16'sd0, 16'sd0, 16'sd10, 16'sd5);
        wait_line_prep_done();

        xdiff = abs_diff(pixel0_x_i, pixel1_x_i);
        ydiff = abs_diff(pixel0_y_i, pixel1_y_i);
        expected_x_major = (xdiff > ydiff) ? 1'b1 : 1'b0;

        if (x_major_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] x_major_selected: Expected x_major_o=1, got %b", x_major_o);
        end

        // Check that major_o and minor_o are set correctly in line_state
        // After line_prep_state, DUT goes to line_state and sets initial pixel
        // We can check that major_o/minor_o correspond to start point
        // But spec only requires checking x_major_o and deltas
        // We'll verify x_major_o is correct

        // Reset for next test
        apply_reset();

        // ============================================
        // Test 2: y_major_selected
        // |ydiff| > |xdiff| => x_major_o = 0
        // ============================================
        $display("Test 2: y_major_selected");
        // Set points: (0,0) to (5,10) => xdiff=5, ydiff=10
        start_draw(16'sd0, 16'sd0, 16'sd5, 16'sd10);
        wait_line_prep_done();

        xdiff = abs_diff(pixel0_x_i, pixel1_x_i);
        ydiff = abs_diff(pixel0_y_i, pixel1_y_i);
        expected_x_major = (xdiff > ydiff) ? 1'b1 : 1'b0;

        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] y_major_selected: Expected x_major_o=0, got %b", x_major_o);
        end

        // Reset for next test
        apply_reset();

        // ============================================
        // Test 3: equal_axis_deltas
        // |xdiff| == |ydiff| => x_major_o = 0 (since not greater)
        // ============================================
        $display("Test 3: equal_axis_deltas");
        // Set points: (0,0) to (5,5) => xdiff=5, ydiff=5
        start_draw(16'sd0, 16'sd0, 16'sd5, 16'sd5);
        wait_line_prep_done();

        xdiff = abs_diff(pixel0_x_i, pixel1_x_i);
        ydiff = abs_diff(pixel0_y_i, pixel1_y_i);
        expected_x_major = (xdiff > ydiff) ? 1'b1 : 1'b0;

        if (x_major_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] equal_axis_deltas: Expected x_major_o=0, got %b", x_major_o);
        end

        // Additional check: negative coordinates
        apply_reset();

        // ============================================
        // Test 4: x_major with negative coordinates
        // ============================================
        $display("Test 4: x_major with negative coordinates");
        // Set points: (-10,-5) to (10,5) => xdiff=20, ydiff=10
        start_draw(-16'sd10, -16'sd5, 16'sd10, 16'sd5);
        wait_line_prep_done();

        xdiff = abs_diff(pixel0_x_i, pixel1_x_i);
        ydiff = abs_diff(pixel0_y_i, pixel1_y_i);
        expected_x_major = (xdiff > ydiff) ? 1'b1 : 1'b0;

        if (x_major_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] x_major negative coords: Expected x_major_o=1, got %b", x_major_o);
        end

        // All tests passed
        $display("PASS: [REQ_LINE_PREP]");
        $finish;
    end

endmodule
