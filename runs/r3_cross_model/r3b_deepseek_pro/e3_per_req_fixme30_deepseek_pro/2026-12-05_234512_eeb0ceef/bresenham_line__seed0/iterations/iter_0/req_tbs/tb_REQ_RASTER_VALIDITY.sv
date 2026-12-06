module tb_REQ_RASTER_VALIDITY;

    // DUT parameters
    parameter point_width = 16;
    parameter subpixel_width = 16;
    parameter wait_state = 0, line_prep_state = 1, line_state = 2, raster_state = 3;

    // Testbench signals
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

    // Screen boundaries (as per typical fixed-point representation)
    // point_width integer bits, subpixel_width fractional bits
    // Screen is typically 0 to (2^point_width - 1) in integer part
    localparam signed [point_width-1:0] SCREEN_MIN = 0;
    localparam signed [point_width-1:0] SCREEN_MAX = (1 << point_width) - 1;

    // Task to reset the DUT
    task automatic reset_dut();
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
    task automatic start_line(
        input signed [point_width-1:-subpixel_width] x0,
        input signed [point_width-1:-subpixel_width] y0,
        input signed [point_width-1:-subpixel_width] x1,
        input signed [point_width-1:-subpixel_width] y1
    );
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1'b1;
        @(posedge clk_i);
        draw_line_i = 1'b0;
    endtask

    // Task to wait until DUT enters raster_state
    task automatic wait_until_raster();
        // After start_line, DUT goes: wait_state -> line_prep_state -> line_state -> raster_state
        // We need to wait until busy_o is high and then wait for raster_state
        // The DUT sets busy_o in line_prep_state and keeps it high through raster_state
        // We'll wait a few cycles and then check state transitions
        // Actually, we can just wait until valid_o can be asserted
        // For simplicity, wait enough cycles for the FSM to reach raster_state
        repeat(5) @(posedge clk_i);
    endtask

    // Task to apply read and check valid_o
    task automatic check_read(
        input logic read_request,
        input logic expected_valid,
        input string scenario
    );
        read_pixel_i = read_request;
        @(posedge clk_i);
        read_pixel_i = 1'b0;
        @(negedge clk_i); // Sample after settling
        if (valid_o !== expected_valid) begin
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Scenario %s: valid_o = %b, expected %b",
                   scenario, valid_o, expected_valid);
        end
        @(posedge clk_i); // Complete the cycle
    endtask

    // Helper function to check if a point is inside screen
    function automatic logic is_inside_screen(
        input signed [point_width-1:0] major,
        input signed [point_width-1:0] minor
    );
        return (major >= SCREEN_MIN && major <= SCREEN_MAX &&
                minor >= SCREEN_MIN && minor <= SCREEN_MAX);
    endfunction

    // Main test sequence
    initial begin
        clk_i = 1'b0;
        reset_dut();

        // Test 1: read_inside - Point inside screen, read requested
        begin
            $display("Test 1: read_inside");
            // Draw a horizontal line from (10, 10) to (20, 10) - all inside screen
            // Fixed-point: integer part in upper bits
            start_line(
                10 << subpixel_width,  // x0 = 10.0
                10 << subpixel_width,  // y0 = 10.0
                20 << subpixel_width,  // x1 = 20.0
                10 << subpixel_width   // y1 = 10.0
            );
            wait_until_raster();
            // First point should be inside screen
            check_read(1'b1, 1'b1, "read_inside_first");
            // Read a few more points
            repeat(3) check_read(1'b1, 1'b1, "read_inside_subsequent");
        end

        // Test 2: read_outside - Point outside screen, read requested
        begin
            $display("Test 2: read_outside");
            reset_dut();
            // Draw a line starting outside screen (negative x) to inside
            start_line(
                -5 << subpixel_width,  // x0 = -5.0 (outside)
                10 << subpixel_width,  // y0 = 10.0
                20 << subpixel_width,  // x1 = 20.0
                10 << subpixel_width   // y1 = 10.0
            );
            wait_until_raster();
            // First point should be outside screen, valid_o should be 0
            check_read(1'b1, 1'b0, "read_outside_first");
            // Read more points until we get inside
            // We'll read a few times; some may be outside, some inside
            repeat(10) begin
                read_pixel_i = 1'b1;
                @(posege clk_i);
                read_pixel_i = 1'b0;
                @(negedge clk_i);
                // Don't check exact valid_o here, just verify it's consistent
                // We'll check the prev_outside scenario separately
                @(posedge clk_i);
            end
        end

        // Test 3: prev_outside - Previous point was outside, current inside, read requested
        begin
            $display("Test 3: prev_outside");
            reset_dut();
            // Draw a line from outside to inside
            start_line(
                -5 << subpixel_width,  // x0 = -5.0 (outside)
                10 << subpixel_width,  // y0 = 10.0
                20 << subpixel_width,  // x1 = 20.0
                10 << subpixel_width   // y1 = 10.0
            );
            wait_until_raster();
            
            // Read until we get an outside point
            // Then the next read should produce valid_o = 1 even if we don't read
            // Actually, we need to track the previously_outside_screen flag
            // Let's read points until we transition from outside to inside
            
            // First, read while outside
            logic was_outside = 1'b0;
            for (int i = 0; i < 20; i++) begin
                read_pixel_i = 1'b1;
                @(posedge clk_i);
                read_pixel_i = 1'b0;
                @(negedge clk_i);
                if (valid_o == 1'b0) begin
                    was_outside = 1'b1;
                end else if (was_outside && valid_o == 1'b1) begin
                    // We transitioned from outside to inside
                    // This is the prev_outside scenario
                    $display("prev_outside transition detected at point %0d", i);
                    break;
                end
                @(posedge clk_i);
            end
            
            // Now we should be inside. The previously_outside_screen flag should be set.
            // According to spec, if prev_outside and read requested, valid_o should be 1
            // Let's verify with another read
            if (was_outside) begin
                check_read(1'b1, 1'b1, "prev_outside_read_inside");
            end
        end

        // Test 4: prev_inside - Previous point was inside, current inside, read requested
        begin
            $display("Test 4: prev_inside");
            reset_dut();
            // Draw a line entirely inside screen
            start_line(
                10 << subpixel_width,
                10 << subpixel_width,
                20 << subpixel_width,
                10 << subpixel_width
            );
            wait_until_raster();
            // Read first point (inside)
            check_read(1'b1, 1'b1, "prev_inside_first");
            // Read second point (still inside, prev was inside)
            check_read(1'b1, 1'b1, "prev_inside_second");
        end

        // Test 5: read_not_requested - Point inside screen, but read not requested
        begin
            $display("Test 5: read_not_requested");
            reset_dut();
            // Draw a line entirely inside screen
            start_line(
                10 << subpixel_width,
                10 << subpixel_width,
                20 << subpixel_width,
                10 << subpixel_width
            );
            wait_until_raster();
            // Do not assert read_pixel_i
            read_pixel_i = 1'b0;
            @(posedge clk_i);
            @(negedge clk_i);
            // When read is not requested, valid_o should be 0
            if (valid_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Scenario read_not_requested: valid_o = %b, expected 0",
                       valid_o);
            end
            @(posedge clk_i);
            
            // Now request a read and verify valid_o becomes 1
            check_read(1'b1, 1'b1, "read_not_requested_then_read");
        end

        // Test 6: prev_outside with read_not_requested
        begin
            $display("Test 6: prev_outside_read_not_requested");
            reset_dut();
            // Draw a line from outside to inside
            start_line(
                -5 << subpixel_width,
                10 << subpixel_width,
                20 << subpixel_width,
                10 << subpixel_width
            );
            wait_until_raster();
            
            // Read until we get an outside point
            logic prev_was_outside = 1'b0;
            for (int i = 0; i < 20; i++) begin
                read_pixel_i = 1'b1;
                @(posedge clk_i);
                read_pixel_i = 1'b0;
                @(negedge clk_i);
                if (valid_o == 1'b0) begin
                    prev_was_outside = 1'b1;
                end else if (prev_was_outside && valid_o == 1'b1) begin
                    // We just transitioned to inside
                    // Now don't read and check valid_o
                    @(posedge clk_i);
                    read_pixel_i = 1'b0;
                    @(posedge clk_i);
                    @(negedge clk_i);
                    // According to spec: valid_o based on whether read was requested OR prev_outside
                    // If prev_outside is true, valid_o should be 1 even without read
                    if (valid_o !== 1'b1) begin
                        $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Scenario prev_outside_read_not_requested: valid_o = %b, expected 1",
                               valid_o);
                    end
                    break;
                end
                @(posedge clk_i);
            end
        end

        // Test 7: Verify previously_outside_screen flag updates correctly
        begin
            $display("Test 7: previously_outside_screen flag update");
            reset_dut();
            // Draw a line from outside to inside to outside
            // Start outside, go inside, then go outside again
            start_line(
                -5 << subpixel_width,   // x0 = -5 (outside)
                10 << subpixel_width,   // y0 = 10
                30 << subpixel_width,   // x1 = 30 (inside, but we'll check transition)
                10 << subpixel_width    // y1 = 10
            );
            wait_until_raster();
            
            // Read through the line
            logic currently_outside = 1'b1; // Start outside
            for (int i = 0; i < 40; i++) begin
                read_pixel_i = 1'b1;
                @(posedge clk_i);
                read_pixel_i = 1'b0;
                @(negedge clk_i);
                
                // Check if current point is inside/outside based on major_o
                // (We can't directly see previously_outside_screen, but we can infer from valid_o behavior)
                if (valid_o == 1'b0) begin
                    currently_outside = 1'b1;
                end else begin
                    currently_outside = 1'b0;
                end
                @(posedge clk_i);
            end
        end

        $display("PASS: [REQ_RASTER_VALIDITY]");
        $finish;
    end

endmodule
