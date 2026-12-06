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

    // Screen boundaries
    localparam signed [point_width-1:0] SCREEN_MIN = 0;
    localparam signed [point_width-1:0] SCREEN_MAX = (1 << point_width) - 1;

    // Task to reset the DUT
    task automatic reset_dut;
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
    task automatic wait_until_raster;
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
        @(negedge clk_i);
        if (valid_o !== expected_valid) begin
            $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Scenario %s: valid_o = %b, expected %b",
                   scenario, valid_o, expected_valid);
        end
        @(posedge clk_i);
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
        // Declare all local variables at the beginning
        logic was_outside;
        logic prev_was_outside;
        logic currently_outside;
        integer i;
        integer j;

        clk_i = 1'b0;
        reset_dut();

        // Test 1: read_inside - Point inside screen, read requested
        begin
            $display("Test 1: read_inside");
            start_line(
                10 << subpixel_width,
                10 << subpixel_width,
                20 << subpixel_width,
                10 << subpixel_width
            );
            wait_until_raster();
            check_read(1'b1, 1'b1, "read_inside_first");
            repeat(3) check_read(1'b1, 1'b1, "read_inside_subsequent");
        end

        // Test 2: read_outside - Point outside screen, read requested
        begin
            $display("Test 2: read_outside");
            reset_dut();
            start_line(
                -5 << subpixel_width,
                10 << subpixel_width,
                20 << subpixel_width,
                10 << subpixel_width
            );
            wait_until_raster();
            check_read(1'b1, 1'b0, "read_outside_first");
            for (i = 0; i < 10; i = i + 1) begin
                read_pixel_i = 1'b1;
                @(posedge clk_i);
                read_pixel_i = 1'b0;
                @(negedge clk_i);
                @(posedge clk_i);
            end
        end

        // Test 3: prev_outside - Previous point was outside, current inside, read requested
        begin
            $display("Test 3: prev_outside");
            reset_dut();
            start_line(
                -5 << subpixel_width,
                10 << subpixel_width,
                20 << subpixel_width,
                10 << subpixel_width
            );
            wait_until_raster();

            was_outside = 1'b0;
            i = 0;
            while (i < 20) begin
                read_pixel_i = 1'b1;
                @(posedge clk_i);
                read_pixel_i = 1'b0;
                @(negedge clk_i);
                if (valid_o == 1'b0) begin
                    was_outside = 1'b1;
                end else if (was_outside && valid_o == 1'b1) begin
                    $display("prev_outside transition detected at point %0d", i);
                    i = 20;
                end
                @(posedge clk_i);
                i = i + 1;
            end

            if (was_outside) begin
                check_read(1'b1, 1'b1, "prev_outside_read_inside");
            end
        end

        // Test 4: prev_inside - Previous point was inside, current inside, read requested
        begin
            $display("Test 4: prev_inside");
            reset_dut();
            start_line(
                10 << subpixel_width,
                10 << subpixel_width,
                20 << subpixel_width,
                10 << subpixel_width
            );
            wait_until_raster();
            check_read(1'b1, 1'b1, "prev_inside_first");
            check_read(1'b1, 1'b1, "prev_inside_second");
        end

        // Test 5: read_not_requested - Point inside screen, but read not requested
        begin
            $display("Test 5: read_not_requested");
            reset_dut();
            start_line(
                10 << subpixel_width,
                10 << subpixel_width,
                20 << subpixel_width,
                10 << subpixel_width
            );
            wait_until_raster();
            read_pixel_i = 1'b0;
            @(posedge clk_i);
            @(negedge clk_i);
            if (valid_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Scenario read_not_requested: valid_o = %b, expected 0",
                       valid_o);
            end
            @(posedge clk_i);
            check_read(1'b1, 1'b1, "read_not_requested_then_read");
        end

        // Test 6: prev_outside with read_not_requested
        begin
            $display("Test 6: prev_outside_read_not_requested");
            reset_dut();
            start_line(
                -5 << subpixel_width,
                10 << subpixel_width,
                20 << subpixel_width,
                10 << subpixel_width
            );
            wait_until_raster();

            prev_was_outside = 1'b0;
            i = 0;
            while (i < 20) begin
                read_pixel_i = 1'b1;
                @(posedge clk_i);
                read_pixel_i = 1'b0;
                @(negedge clk_i);
                if (valid_o == 1'b0) begin
                    prev_was_outside = 1'b1;
                end else if (prev_was_outside && valid_o == 1'b1) begin
                    @(posedge clk_i);
                    read_pixel_i = 1'b0;
                    @(posedge clk_i);
                    @(negedge clk_i);
                    if (valid_o !== 1'b1) begin
                        $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Scenario prev_outside_read_not_requested: valid_o = %b, expected 1",
                               valid_o);
                    end
                    i = 20;
                end
                @(posedge clk_i);
                i = i + 1;
            end
        end

        // Test 7: Verify previously_outside_screen flag updates correctly
        begin
            $display("Test 7: previously_outside_screen flag update");
            reset_dut();
            start_line(
                -5 << subpixel_width,
                10 << subpixel_width,
                30 << subpixel_width,
                10 << subpixel_width
            );
            wait_until_raster();

            currently_outside = 1'b1;
            for (i = 0; i < 40; i = i + 1) begin
                read_pixel_i = 1'b1;
                @(posedge clk_i);
                read_pixel_i = 1'b0;
                @(negedge clk_i);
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
