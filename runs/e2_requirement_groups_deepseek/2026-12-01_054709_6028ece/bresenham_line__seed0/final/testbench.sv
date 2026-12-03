`timescale 1ns/1ps

module tb_bresenham_line;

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

// Testbench signals
int test_num = 0;

// Clock generation
initial clk_i = 0;
always #(CLK_PERIOD/2) clk_i = ~clk_i;

// Task to apply reset
task apply_reset();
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

// Task to start a line draw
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

// Task to wait for busy_o to be deasserted, issuing reads as needed
task wait_for_idle();
    begin
        int wait_count = 0;
        while (busy_o === 1 && wait_count < 200) begin
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            wait_count++;
        end
        if (wait_count >= 200) begin
            $fatal(1, "FAIL: DUT stuck in busy state");
        end
    end
endtask

// Task to check reset state
task check_reset_state();
    begin
        test_num++;
        if (busy_o !== 0) $fatal(1, "[REQ_RESET] FAIL: busy_o not cleared after reset");
        if (valid_o !== 0) $fatal(1, "[REQ_RESET] FAIL: valid_o not cleared after reset");
        if (x_major_o !== 0) $fatal(1, "[REQ_RESET] FAIL: x_major_o not cleared after reset");
        if (major_o !== 0) $fatal(1, "[REQ_RESET] FAIL: major_o not cleared after reset");
        if (minor_o !== 0) $fatal(1, "[REQ_RESET] FAIL: minor_o not cleared after reset");
    end
endtask

// Task to check wait_state behavior
task check_wait_state();
    begin
        test_num++;
        // Check idle state
        if (busy_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o should be 0 in wait_state");
        if (valid_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o should be 0 in wait_state");
        
        // Start a line and check transition
        start_line(0, 0, 10, 5);
        if (busy_o !== 1) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not set after draw_line_i");
        if (valid_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o not cleared after draw_line_i");
        wait_for_idle();
    end
endtask

// Task to check line_prep_state
task check_line_prep();
    begin
        test_num++;
        
        // Check x_major for horizontal-ish line
        start_line(0, 0, 10, 5);
        @(posedge clk_i);
        #1;
        if (x_major_o !== 1) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major not set for x-dominant line");
        wait_for_idle();
        
        // Check y_major for vertical-ish line
        start_line(0, 0, 5, 10);
        @(posedge clk_i);
        #1;
        if (x_major_o !== 0) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major not cleared for y-dominant line");
        wait_for_idle();
        
        // Check equal axis deltas (should be y_major per spec)
        start_line(0, 0, 5, 5);
        @(posedge clk_i);
        #1;
        if (x_major_o !== 0) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major not cleared for equal deltas");
        wait_for_idle();
    end
endtask

// Task to check line_state initialization
task check_line_state_init();
    begin
        test_num++;
        
        // X-major line initialization
        start_line(0, 0, 10, 5);
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        if (major_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized for x-major");
        if (minor_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized for x-major");
        if (valid_o !== 1) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: valid_o not set for inside point");
        wait_for_idle();
        
        // Y-major line initialization
        start_line(0, 0, 5, 10);
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        if (major_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized for y-major");
        if (minor_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized for y-major");
        wait_for_idle();
        
        // Test with fractional coordinates
        start_line(1.5, 2.5, 10.5, 5.5);
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        if (major_o !== 1) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not truncated for x-major");
        if (minor_o !== 2) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not truncated for x-major");
        wait_for_idle();
    end
endtask

// Task to check raster validity
task check_raster_validity();
    begin
        test_num++;
        
        // Test read_inside scenario
        start_line(0, 0, 5, 5);
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        read_next_pixel();
        if (valid_o !== 1) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o not set for inside point with read");
        wait_for_idle();
        
        // Test read_not_requested scenario
        start_line(0, 0, 5, 5);
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        if (valid_o !== 0) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o should be 0 without read request");
        wait_for_idle();
    end
endtask

// Task to check positive slope rasterization
task check_pos_slope_raster();
    begin
        int i;
        test_num++;
        
        // X-major positive slope
        start_line(0, 0, 10, 5);
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        i = 0;
        while (busy_o === 1 && i < 20) begin
            read_next_pixel();
            i++;
        end
        if (busy_o !== 0) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: x-major line not completed");
        
        // Y-major positive slope
        start_line(0, 0, 5, 10);
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        i = 0;
        while (busy_o === 1 && i < 20) begin
            read_next_pixel();
            i++;
        end
        if (busy_o !== 0) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: y-major line not completed");
    end
endtask

// Task to check negative slope rasterization
task check_neg_slope_raster();
    begin
        int i;
        test_num++;
        
        // X-major negative slope
        start_line(0, 5, 10, 0);
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        i = 0;
        while (busy_o === 1 && i < 20) begin
            read_next_pixel();
            i++;
        end
        if (busy_o !== 0) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: x-major negative slope line not completed");
        
        // Y-major negative slope
        start_line(5, 0, 0, 10);
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        i = 0;
        while (busy_o === 1 && i < 20) begin
            read_next_pixel();
            i++;
        end
        if (busy_o !== 0) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: y-major negative slope line not completed");
    end
endtask

// Task to check line completion
task check_line_complete();
    begin
        int i;
        test_num++;
        
        // Single point line
        start_line(3, 3, 3, 3);
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        read_next_pixel();
        if (busy_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o not cleared for single point");
        if (valid_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: valid_o not cleared after completion");
        
        // Horizontal line
        start_line(0, 0, 5, 0);
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        i = 0;
        while (busy_o === 1 && i < 10) begin
            read_next_pixel();
            i++;
        end
        if (busy_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o not cleared for horizontal line");
        
        // Vertical line
        start_line(0, 0, 0, 5);
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        i = 0;
        while (busy_o === 1 && i < 10) begin
            read_next_pixel();
            i++;
        end
        if (busy_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o not cleared for vertical line");
    end
endtask

// Task to check reversed coordinates
task check_reversed_coords();
    begin
        test_num++;
        
        // X reversed
        start_line(10, 0, 0, 5);
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        if (major_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: x_reversed not handled correctly");
        wait_for_idle();
        
        // Y reversed
        start_line(0, 10, 5, 0);
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        @(posedge clk_i);
        #1;
        if (major_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: y_reversed not handled correctly");
        wait_for_idle();
    end
endtask

// Main test sequence
initial begin
    // Initialize signals
    rst_i = 0;
    draw_line_i = 0;
    read_pixel_i = 0;
    pixel0_x_i = 0;
    pixel0_y_i = 0;
    pixel1_x_i = 0;
    pixel1_y_i = 0;
    
    // Apply reset
    apply_reset();
    check_reset_state();
    
    // Test wait_state behavior
    check_wait_state();
    
    // Test line_prep_state
    check_line_prep();
    
    // Test line_state initialization
    check_line_state_init();
    
    // Test raster validity
    check_raster_validity();
    
    // Test positive slope rasterization
    check_pos_slope_raster();
    
    // Test negative slope rasterization
    check_neg_slope_raster();
    
    // Test line completion
    check_line_complete();
    
    // Test reversed coordinates
    check_reversed_coords();
    
    // Test reset during operation
    start_line(0, 0, 10, 5);
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    @(posedge clk_i);
    #1;
    apply_reset();
    check_reset_state();
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
