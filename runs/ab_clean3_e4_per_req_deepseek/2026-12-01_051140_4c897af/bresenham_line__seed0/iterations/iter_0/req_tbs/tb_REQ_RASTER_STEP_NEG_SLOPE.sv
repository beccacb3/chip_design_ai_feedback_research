`timescale 1ns/1ps

module tb_REQ_RASTER_STEP_NEG_SLOPE;

parameter point_width = 16;
parameter subpixel_width = 16;
parameter CLK_PERIOD = 10;

// DUT signals
logic clk_i;
logic rst_i;
logic signed [point_width-1:-subpixel_width] pixel0_x_i;
logic signed [point_width-1:-subpixel_width] pixel0_y_i;
logic signed [point_width-1:-subpixel_width] pixel1_x_i;
logic signed [point_width-1:-subpixel_width] pixel1_y_i;
logic draw_line_i;
logic read_pixel_i;
logic busy_o;
logic x_major_o;
logic signed [point_width-1:0] major_o;
logic signed [point_width-1:0] minor_o;
logic valid_o;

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
initial clk_i = 0;
always #(CLK_PERIOD/2) clk_i = ~clk_i;

// Test state
int test_num = 0;
logic signed [point_width-1:0] expected_major;
logic signed [point_width-1:0] expected_minor;
logic expected_x_major;
logic [point_width-1:0] xdiff, ydiff;
logic [point_width-1:0] delta_major, delta_minor;
logic minor_slope_positive;
logic [point_width-1:0] major_goal;
logic [point_width-1:0] eps;
logic [point_width-1:0] eps_delta_minor;
logic [point_width-1:0] major_step;
logic [point_width-1:0] minor_step;

// Task to reset DUT
task reset_dut();
    begin
        rst_i = 1;
        draw_line_i = 0;
        read_pixel_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        @(posedge clk_i);
        #1;
        rst_i = 0;
        @(posedge clk_i);
        #1;
    end
endtask

// Task to start line drawing
task start_line(input logic signed [point_width-1:-subpixel_width] x0,
                input logic signed [point_width-1:-subpixel_width] y0,
                input logic signed [point_width-1:-subpixel_width] x1,
                input logic signed [point_width-1:-subpixel_width] y1);
    begin
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        draw_line_i = 0;
        // Wait for busy to go high
        while (!busy_o) begin
            @(posedge clk_i);
            #1;
        end
    end
endtask

// Task to read next pixel
task read_next_pixel();
    begin
        read_pixel_i = 1;
        @(posedge clk_i);
        #1;
        read_pixel_i = 0;
    end
endtask

// Task to check output
task check_output(input logic signed [point_width-1:0] exp_major,
                  input logic signed [point_width-1:0] exp_minor,
                  input logic exp_x_major,
                  input string scenario);
    begin
        if (major_o !== exp_major) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: major_o = %0d, expected %0d", scenario, major_o, exp_major);
        end
        if (minor_o !== exp_minor) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: minor_o = %0d, expected %0d", scenario, minor_o, exp_minor);
        end
        if (x_major_o !== exp_x_major) begin
            $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] %s: x_major_o = %0b, expected %0b", scenario, x_major_o, exp_x_major);
        end
    end
endtask

// Task to verify negative slope y-major line
task test_neg_slope_y_major();
    begin
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        logic signed [point_width-1:0] exp_major, exp_minor;
        
        test_num++;
        $display("Test %0d: neg_slope_y_major", test_num);
        
        // Line from (0, 10) to (5, 0) - y-major with negative slope
        x0 = 0; y0 = 10; x1 = 5; y1 = 0;
        
        // Calculate expected values
        xdiff = (x1 > x0) ? (x1 - x0) : (x0 - x1);
        ydiff = (y1 > y0) ? (y1 - y0) : (y0 - y1);
        
        // y-major line
        expected_x_major = 0;
        delta_major = ydiff;
        delta_minor = xdiff;
        minor_slope_positive = 0; // negative slope
        major_goal = 0; // y goes from 10 to 0
        major_step = 16'hFFFF; // decrement (two's complement -1)
        minor_step = 16'hFFFF; // decrement when error condition met
        
        // Start line
        start_line(x0, y0, x1, y1);
        
        // Wait for first valid output (line_state)
        while (!valid_o) begin
            @(posedge clk_i);
            #1;
        end
        
        // Check first pixel (start point)
        exp_major = 10; // y0
        exp_minor = 0;  // x0
        check_output(exp_major, exp_minor, expected_x_major, "neg_slope_y_major_first");
        
        // Initialize expected state
        eps = 0;
        
        // Read pixels until line complete
        while (busy_o) begin
            read_next_pixel();
            if (valid_o) begin
                // Update expected values based on Bresenham algorithm
                eps_delta_minor = eps + delta_minor;
                if (eps_delta_minor >= delta_major) begin
                    eps = eps_delta_minor - delta_major;
                    exp_major = exp_major + major_step;
                    exp_minor = exp_minor + minor_step;
                end else begin
                    eps = eps_delta_minor;
                    exp_major = exp_major + major_step;
                end
                check_output(exp_major, exp_minor, expected_x_major, "neg_slope_y_major");
            end
        end
    end
endtask

// Task to verify negative slope x-major line
task test_neg_slope_x_major();
    begin
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        logic signed [point_width-1:0] exp_major, exp_minor;
        
        test_num++;
        $display("Test %0d: neg_slope_x_major", test_num);
        
        // Line from (0, 10) to (10, 0) - x-major with negative slope
        x0 = 0; y0 = 10; x1 = 10; y1 = 0;
        
        // Calculate expected values
        xdiff = (x1 > x0) ? (x1 - x0) : (x0 - x1);
        ydiff = (y1 > y0) ? (y1 - y0) : (y0 - y1);
        
        // x-major line
        expected_x_major = 1;
        delta_major = xdiff;
        delta_minor = ydiff;
        minor_slope_positive = 0; // negative slope
        major_goal = 10; // x goes from 0 to 10
        major_step = 16'h0001; // increment
        minor_step = 16'hFFFF; // decrement when error condition met
        
        // Start line
        start_line(x0, y0, x1, y1);
        
        // Wait for first valid output (line_state)
        while (!valid_o) begin
            @(posedge clk_i);
            #1;
        end
        
        // Check first pixel (start point)
        exp_major = 0; // x0
        exp_minor = 10; // y0
        check_output(exp_major, exp_minor, expected_x_major, "neg_slope_x_major_first");
        
        // Initialize expected state
        eps = 0;
        
        // Read pixels until line complete
        while (busy_o) begin
            read_next_pixel();
            if (valid_o) begin
                // Update expected values based on Bresenham algorithm
                eps_delta_minor = eps + delta_minor;
                if (eps_delta_minor >= delta_major) begin
                    eps = eps_delta_minor - delta_major;
                    exp_major = exp_major + major_step;
                    exp_minor = exp_minor + minor_step;
                end else begin
                    eps = eps_delta_minor;
                    exp_major = exp_major + major_step;
                end
                check_output(exp_major, exp_minor, expected_x_major, "neg_slope_x_major");
            end
        end
    end
endtask

// Task to verify negative slope with minor increment
task test_neg_slope_inc_minor();
    begin
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        logic signed [point_width-1:0] exp_major, exp_minor;
        
        test_num++;
        $display("Test %0d: neg_slope_inc_minor", test_num);
        
        // Line from (0, 10) to (10, 5) - x-major with negative slope
        // This will trigger minor increment (decrement) at some point
        x0 = 0; y0 = 10; x1 = 10; y1 = 5;
        
        // Calculate expected values
        xdiff = (x1 > x0) ? (x1 - x0) : (x0 - x1);
        ydiff = (y1 > y0) ? (y1 - y0) : (y0 - y1);
        
        // x-major line
        expected_x_major = 1;
        delta_major = xdiff;
        delta_minor = ydiff;
        minor_slope_positive = 0; // negative slope
        major_goal = 10; // x goes from 0 to 10
        major_step = 16'h0001; // increment
        minor_step = 16'hFFFF; // decrement when error condition met
        
        // Start line
        start_line(x0, y0, x1, y1);
        
        // Wait for first valid output (line_state)
        while (!valid_o) begin
            @(posedge clk_i);
            #1;
        end
        
        // Check first pixel (start point)
        exp_major = 0; // x0
        exp_minor = 10; // y0
        check_output(exp_major, exp_minor, expected_x_major, "neg_slope_inc_minor_first");
        
        // Initialize expected state
        eps = 0;
        
        // Read pixels until line complete
        while (busy_o) begin
            read_next_pixel();
            if (valid_o) begin
                // Update expected values based on Bresenham algorithm
                eps_delta_minor = eps + delta_minor;
                if (eps_delta_minor >= delta_major) begin
                    eps = eps_delta_minor - delta_major;
                    exp_major = exp_major + major_step;
                    exp_minor = exp_minor + minor_step;
                end else begin
                    eps = eps_delta_minor;
                    exp_major = exp_major + major_step;
                end
                check_output(exp_major, exp_minor, expected_x_major, "neg_slope_inc_minor");
            end
        end
    end
endtask

// Task to verify negative slope without minor increment
task test_neg_slope_no_inc_minor();
    begin
        logic signed [point_width-1:-subpixel_width] x0, y0, x1, y1;
        logic signed [point_width-1:0] exp_major, exp_minor;
        
        test_num++;
        $display("Test %0d: neg_slope_no_inc_minor", test_num);
        
        // Line from (0, 10) to (10, 9) - x-major with very slight negative slope
        // This will not trigger minor increment
        x0 = 0; y0 = 10; x1 = 10; y1 = 9;
        
        // Calculate expected values
        xdiff = (x1 > x0) ? (x1 - x0) : (x0 - x1);
        ydiff = (y1 > y0) ? (y1 - y0) : (y0 - y1);
        
        // x-major line
        expected_x_major = 1;
        delta_major = xdiff;
        delta_minor = ydiff;
        minor_slope_positive = 0; // negative slope
        major_goal = 10; // x goes from 0 to 10
        major_step = 16'h0001; // increment
        minor_step = 16'hFFFF; // decrement when error condition met
        
        // Start line
        start_line(x0, y0, x1, y1);
        
        // Wait for first valid output (line_state)
        while (!valid_o) begin
            @(posedge clk_i);
            #1;
        end
        
        // Check first pixel (start point)
        exp_major = 0; // x0
        exp_minor = 10; // y0
        check_output(exp_major, exp_minor, expected_x_major, "neg_slope_no_inc_minor_first");
        
        // Initialize expected state
        eps = 0;
        
        // Read pixels until line complete
        while (busy_o) begin
            read_next_pixel();
            if (valid_o) begin
                // Update expected values based on Bresenham algorithm
                eps_delta_minor = eps + delta_minor;
                if (eps_delta_minor >= delta_major) begin
                    eps = eps_delta_minor - delta_major;
                    exp_major = exp_major + major_step;
                    exp_minor = exp_minor + minor_step;
                end else begin
                    eps = eps_delta_minor;
                    exp_major = exp_major + major_step;
                end
                check_output(exp_major, exp_minor, expected_x_major, "neg_slope_no_inc_minor");
            end
        end
    end
endtask

// Main test sequence
initial begin
    $display("Starting REQ_RASTER_STEP_NEG_SLOPE tests");
    
    // Reset DUT
    reset_dut();
    
    // Run all test scenarios
    test_neg_slope_y_major();
    test_neg_slope_x_major();
    test_neg_slope_inc_minor();
    test_neg_slope_no_inc_minor();
    
    // All tests passed
    $display("PASS: [REQ_RASTER_STEP_NEG_SLOPE]");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: [REQ_RASTER_STEP_NEG_SLOPE] Testbench timeout");
end

endmodule
