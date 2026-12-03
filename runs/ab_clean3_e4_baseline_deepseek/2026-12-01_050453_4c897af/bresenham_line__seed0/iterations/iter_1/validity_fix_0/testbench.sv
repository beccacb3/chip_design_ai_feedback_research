`timescale 1ns/1ps

module tb_bresenham_line;
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
    // DUT signals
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
    
    // Testbench variables
    integer test_num = 0;
    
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
    always #5 clk_i = ~clk_i;
    
    // Task to apply reset
    task apply_reset;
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
    
    // Task to start drawing a line
    task start_line;
        input signed [point_width-1:-subpixel_width] x0;
        input signed [point_width-1:-subpixel_width] y0;
        input signed [point_width-1:-subpixel_width] x1;
        input signed [point_width-1:-subpixel_width] y1;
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
    
    // Task to wait for line_prep_state to complete
    task wait_for_line_prep;
        begin
            // Wait for transition to line_prep_state
            @(posedge clk_i);
            #1;
            // Wait for line_prep_state processing
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to read a pixel
    task read_pixel;
        begin
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
        end
    endtask
    
    // Task to check reset behavior
    task check_reset;
        begin
            test_num++;
            $display("Test %0d: [REQ_RESET] Checking reset behavior", test_num);
            apply_reset;
            if (busy_o !== 0) $fatal(1, "[REQ_RESET] FAIL: busy_o not cleared after reset");
            if (valid_o !== 0) $fatal(1, "[REQ_RESET] FAIL: valid_o not cleared after reset");
            if (x_major_o !== 0) $fatal(1, "[REQ_RESET] FAIL: x_major_o not cleared after reset");
            if (major_o !== 0) $fatal(1, "[REQ_RESET] FAIL: major_o not cleared after reset");
            if (minor_o !== 0) $fatal(1, "[REQ_RESET] FAIL: minor_o not cleared after reset");
        end
    endtask
    
    // Task to check wait state behavior
    task check_wait_state;
        begin
            test_num++;
            $display("Test %0d: [REQ_WAIT_STATE] Checking wait state", test_num);
            apply_reset;
            
            // Check idle behavior
            @(posedge clk_i);
            #1;
            if (busy_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o should be 0 in wait state");
            if (valid_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o should be 0 in wait state");
            
            // Test draw start with x-major line
            start_line(16'sd0, 16'sd0, 16'sd10, 16'sd5);
            if (busy_o !== 1) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o should be 1 after draw_line_i");
            if (valid_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o should be 0 after draw_line_i");
            
            // Wait for line to complete
            while (busy_o) begin
                read_pixel;
            end
        end
    endtask
    
    // Task to check line prep state
    task check_line_prep;
        begin
            test_num++;
            $display("Test %0d: [REQ_LINE_PREP] Checking line prep", test_num);
            apply_reset;
            
            // Test x-major selection
            start_line(16'sd0, 16'sd0, 16'sd10, 16'sd5);
            wait_for_line_prep;
            if (x_major_o !== 1) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o should be 1 for x-major line");
            while (busy_o) read_pixel;
            
            // Test y-major selection
            start_line(16'sd0, 16'sd0, 16'sd5, 16'sd10);
            wait_for_line_prep;
            if (x_major_o !== 0) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o should be 0 for y-major line");
            while (busy_o) read_pixel;
            
            // Test equal axis deltas (should be y-major)
            start_line(16'sd0, 16'sd0, 16'sd5, 16'sd5);
            wait_for_line_prep;
            if (x_major_o !== 0) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o should be 0 for equal deltas");
            while (busy_o) read_pixel;
        end
    endtask
    
    // Task to check line state initialization
    task check_line_state_init;
        begin
            test_num++;
            $display("Test %0d: [REQ_LINE_STATE_INIT] Checking line state init", test_num);
            apply_reset;
            
            // Test x-major init
            start_line(16'sd2, 16'sd3, 16'sd10, 16'sd7);
            wait_for_line_prep;
            @(posedge clk_i);
            #1;
            if (major_o !== 16'sd2) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o should be 2 for x-major init");
            if (minor_o !== 16'sd3) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o should be 3 for x-major init");
            while (busy_o) read_pixel;
            
            // Test y-major init
            start_line(16'sd3, 16'sd2, 16'sd7, 16'sd10);
            wait_for_line_prep;
            @(posedge clk_i);
            #1;
            if (major_o !== 16'sd2) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o should be 2 for y-major init");
            if (minor_o !== 16'sd3) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o should be 3 for y-major init");
            while (busy_o) read_pixel;
        end
    endtask
    
    // Task to check raster validity
    task check_raster_validity;
        begin
            test_num++;
            $display("Test %0d: [REQ_RASTER_VALIDITY] Checking raster validity", test_num);
            apply_reset;
            
            // Test read inside screen
            start_line(16'sd0, 16'sd0, 16'sd5, 16'sd5);
            wait_for_line_prep;
            @(posedge clk_i);
            #1;
            read_pixel;
            if (valid_o !== 1) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o should be 1 for inside screen");
            while (busy_o) read_pixel;
            
            // Test read not requested
            start_line(16'sd0, 16'sd0, 16'sd5, 16'sd5);
            wait_for_line_prep;
            @(posedge clk_i);
            #1;
            if (valid_o !== 0) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o should be 0 when read not requested");
            while (busy_o) read_pixel;
        end
    endtask
    
    // Task to check positive slope rasterization
    task check_pos_slope;
        begin
            test_num++;
            $display("Test %0d: [REQ_RASTER_STEP_POS_SLOPE] Checking positive slope", test_num);
            apply_reset;
            
            // Test x-major positive slope
            start_line(16'sd0, 16'sd0, 16'sd4, 16'sd2);
            wait_for_line_prep;
            @(posedge clk_i);
            #1;
            read_pixel;
            if (major_o !== 16'sd1) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: major_o should increment for x-major");
            if (minor_o !== 16'sd0) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: minor_o should not increment yet");
            while (busy_o) read_pixel;
            
            // Test y-major positive slope
            start_line(16'sd0, 16'sd0, 16'sd2, 16'sd4);
            wait_for_line_prep;
            @(posedge clk_i);
            #1;
            read_pixel;
            if (major_o !== 16'sd1) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: major_o should increment for y-major");
            if (minor_o !== 16'sd0) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: minor_o should not increment yet");
            while (busy_o) read_pixel;
        end
    endtask
    
    // Task to check negative slope rasterization
    task check_neg_slope;
        begin
            test_num++;
            $display("Test %0d: [REQ_RASTER_STEP_NEG_SLOPE] Checking negative slope", test_num);
            apply_reset;
            
            // Test y-major negative slope
            start_line(16'sd0, 16'sd4, 16'sd2, 16'sd0);
            wait_for_line_prep;
            @(posedge clk_i);
            #1;
            read_pixel;
            if (major_o !== 16'sd3) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: major_o should decrement for y-major neg slope");
            while (busy_o) read_pixel;
            
            // Test x-major negative slope
            start_line(16'sd0, 16'sd4, 16'sd4, 16'sd0);
            wait_for_line_prep;
            @(posedge clk_i);
            #1;
            read_pixel;
            if (major_o !== 16'sd1) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: major_o should increment for x-major neg slope");
            while (busy_o) read_pixel;
        end
    endtask
    
    // Task to check line completion
    task check_line_complete;
        begin
            test_num++;
            $display("Test %0d: [REQ_RASTER_DONE] Checking line completion", test_num);
            apply_reset;
            
            // Test single point line
            start_line(16'sd5, 16'sd5, 16'sd5, 16'sd5);
            wait_for_line_prep;
            @(posedge clk_i);
            #1;
            read_pixel;
            if (busy_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o should be 0 after single point");
            if (valid_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: valid_o should be 0 after line complete");
            
            // Test horizontal line
            start_line(16'sd0, 16'sd0, 16'sd3, 16'sd0);
            wait_for_line_prep;
            @(posedge clk_i);
            #1;
            read_pixel;
            read_pixel;
            read_pixel;
            read_pixel;
            if (busy_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o should be 0 after horizontal line");
            
            // Test vertical line
            start_line(16'sd0, 16'sd0, 16'sd0, 16'sd3);
            wait_for_line_prep;
            @(posedge clk_i);
            #1;
            read_pixel;
            read_pixel;
            read_pixel;
            read_pixel;
            if (busy_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o should be 0 after vertical line");
        end
    endtask
    
    // Task to check reversed coordinates
    task check_reversed;
        begin
            test_num++;
            $display("Test %0d: [REQ_WAIT_STATE] Checking reversed coordinates", test_num);
            apply_reset;
            
            // Test x reversed
            start_line(16'sd10, 16'sd0, 16'sd0, 16'sd5);
            wait_for_line_prep;
            @(posedge clk_i);
            #1;
            read_pixel;
            if (major_o !== 16'sd0) $fatal(1, "[REQ_WAIT_STATE] FAIL: x reversed should start from leftmost");
            while (busy_o) read_pixel;
            
            // Test y reversed
            start_line(16'sd0, 16'sd10, 16'sd5, 16'sd0);
            wait_for_line_prep;
            @(posedge clk_i);
            #1;
            read_pixel;
            if (major_o !== 16'sd0) $fatal(1, "[REQ_WAIT_STATE] FAIL: y reversed should start from bottommost");
            while (busy_o) read_pixel;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting Bresenham Line Testbench");
        
        check_reset;
        check_wait_state;
        check_line_prep;
        check_line_state_init;
        check_raster_validity;
        check_pos_slope;
        check_neg_slope;
        check_line_complete;
        check_reversed;
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: Testbench timeout");
    end
    
endmodule
