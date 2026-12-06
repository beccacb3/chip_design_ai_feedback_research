module tb_REQ_WAIT_STATE;

    // Parameters
    localparam point_width = 16;
    localparam subpixel_width = 16;

    // DUT Signals
    reg clk_i;
    reg rst_i;
    reg signed [point_width-1:-subpixel_width] pixel0_x_i;
    reg signed [point_width-1:-subpixel_width] pixel0_y_i;
    reg signed [point_width-1:-subpixel_width] pixel1_x_i;
    reg signed [point_width-1:-subpixel_width] pixel1_y_i;
    reg draw_line_i;
    reg read_pixel_i;
    wire busy_o;
    wire valid_o;
    wire signed [point_width-1:0] major_o;
    wire signed [point_width-1:0] minor_o;
    wire x_major_o;

    // Instantiate the DUT
    bresenham_line dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .pixel0_x_i(pixel0_x_i),
        .pixel0_y_i(pixel0_y_i),
        .pixel1_x_i(pixel1_x_i),
        .pixel1_y_i(pixel1_y_i),
        .draw_line_i(draw_line_i),
        .read_pixel_i(read_pixel_i),
        .busy_o(busy_o),
        .valid_o(valid_o),
        .major_o(major_o),
        .minor_o(minor_o),
        .x_major_o(x_major_o)
    );

    // Clock generation
    initial begin
        clk_i = 0;
        forever #5 clk_i = ~clk_i; // 10 time units clock period
    end

    // Reset task
    task reset();
        begin
            rst_i = 1;
            draw_line_i = 0;
            read_pixel_i = 0;
            #10;
            rst_i = 0;
            #10;
        end
    endtask

    // Test task for drawing line
    task test_line(
        input signed [point_width-1:-subpixel_width] x0,
        input signed [point_width-1:-subpixel_width] y0,
        input signed [point_width-1:-subpixel_width] x1,
        input signed [point_width-1:-subpixel_width] y1
    );
        begin
            pixel0_x_i = x0;
            pixel0_y_i = y0;
            pixel1_x_i = x1;
            pixel1_y_i = y1;
            draw_line_i = 1;
            #10; // Wait for one clock cycle
            draw_line_i = 0;
            #10; // Allow processing time
        end
    endtask

    // Check function
    task check_state(
        input logic expected_busy,
        input logic expected_valid,
        input logic expected_x_major,
        input signed [point_width-1:0] expected_major,
        input signed [point_width-1:0] expected_minor
    );
        begin
            if (busy_o !== expected_busy) 
                $fatal(1, "FAIL: [REQ_WAIT_STATE] Expected busy_o = %0b, got %0b", expected_busy, busy_o);
            if (valid_o !== expected_valid) 
                $fatal(1, "FAIL: [REQ_WAIT_STATE] Expected valid_o = %0b, got %0b", expected_valid, valid_o);
            if (x_major_o !== expected_x_major) 
                $fatal(1, "FAIL: [REQ_WAIT_STATE] Expected x_major_o = %0b, got %0b", expected_x_major, x_major_o);
            if (major_o !== expected_major) 
                $fatal(1, "FAIL: [REQ_WAIT_STATE] Expected major_o = %0d, got %0d", expected_major, major_o);
            if (minor_o !== expected_minor) 
                $fatal(1, "FAIL: [REQ_WAIT_STATE] Expected minor_o = %0d, got %0d", expected_minor, minor_o);
        end
    endtask

    // Test scenarios
    initial begin
        reset();

        // Test case: Normal line (x_normal)
        test_line(0, 0, 10, 5);
        #20; // Wait for DUT to process
        check_state(1, 0, 1, 0, 0); // busy_o high, valid_o low, x_major_o high, major_o = 0, minor_o = 0

        // Test case: Reversed line (x_reversed)
        test_line(10, 5, 0, 0);
        #20; // Wait for DUT to process
        check_state(1, 0, 1, 10, 5); // busy_o high, valid_o low, x_major_o high, major_o = 10, minor_o = 5

        // Test case: Vertical line (y_normal)
        test_line(5, 0, 5, 10);
        #20; // Wait for DUT to process
        check_state(1, 0, 0, 5, 0); // busy_o high, valid_o low, x_major_o low, major_o = 5, minor_o = 0

        // Test case: Reversed vertical line (y_reversed)
        test_line(5, 10, 5, 0);
        #20; // Wait for DUT to process
        check_state(1, 0, 0, 5, 10); // busy_o high, valid_o low, x_major_o low, major_o = 5, minor_o = 10

        // Test case: Horizontal line
        test_line(0, 5, 10, 5);
        #20; // Wait for DUT to process
        check_state(1, 0, 1, 0, 5); // busy_o high, valid_o low, x_major_o high, major_o = 0, minor_o = 5

        // Test case: Single point
        test_line(5, 5, 5, 5);
        #20; // Wait for DUT to process
        check_state(1, 0, 1, 5, 5); // busy_o high, valid_o low, x_major_o high, major_o = 5, minor_o = 5

        // End of tests
        $display("PASS: [REQ_WAIT_STATE]");
        $finish;
    end

endmodule
