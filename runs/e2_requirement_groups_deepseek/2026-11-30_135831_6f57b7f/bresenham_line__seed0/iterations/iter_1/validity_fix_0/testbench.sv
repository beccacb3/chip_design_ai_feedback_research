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
    
    // Test control
    integer test_num;
    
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
    
    // Task to start a line draw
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
    
    // Task to read a pixel
    task read_pixel;
        begin
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
        end
    endtask
    
    // Task to wait for busy to deassert, pulsing read_pixel_i
    task wait_not_busy;
        begin
            while (busy_o) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
            end
        end
    endtask
    
    // Test 1: Reset behavior [REQ_RESET]
    task test_reset;
        begin
            $display("Test: Reset [REQ_RESET]");
            apply_reset;
            
            // Check reset values
            if (busy_o !== 0) $fatal(1, "[REQ_RESET] FAIL: busy_o not deasserted after reset");
            if (valid_o !== 0) $fatal(1, "[REQ_RESET] FAIL: valid_o not deasserted after reset");
            if (x_major_o !== 0) $fatal(1, "[REQ_RESET] FAIL: x_major_o not deasserted after reset");
            if (major_o !== 0) $fatal(1, "[REQ_RESET] FAIL: major_o not zero after reset");
            if (minor_o !== 0) $fatal(1, "[REQ_RESET] FAIL: minor_o not zero after reset");
            
            // Test reset while busy
            start_line(0, 0, 10, 5);
            #1;
            if (!busy_o) $fatal(1, "[REQ_RESET] FAIL: busy_o not asserted after draw");
            rst_i = 1;
            @(posedge clk_i);
            #1;
            if (busy_o !== 0) $fatal(1, "[REQ_RESET] FAIL: busy_o not deasserted after reset during operation");
            if (valid_o !== 0) $fatal(1, "[REQ_RESET] FAIL: valid_o not deasserted after reset during operation");
            rst_i = 0;
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Test 2: Wait state and line preparation [REQ_WAIT_STATE]
    task test_wait_state;
        begin
            $display("Test: Wait state [REQ_WAIT_STATE]");
            apply_reset;
            
            // Test idle in wait state
            #10;
            if (busy_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o asserted in wait state");
            if (valid_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o asserted in wait state");
            
            // Test draw start with x reversed
            start_line(10, 5, 0, 0);
            #1;
            if (!busy_o) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not asserted after draw_line_i");
            if (valid_o !== 0) $fatal(1, "[REQ_WAIT_STATE] FAIL: valid_o not cleared after draw_line_i");
            wait_not_busy;
            
            // Test draw start with x normal
            start_line(0, 0, 10, 5);
            #1;
            if (!busy_o) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not asserted after draw_line_i");
            wait_not_busy;
            
            // Test horizontal line
            start_line(0, 3, 10, 3);
            #1;
            if (!busy_o) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not asserted for horizontal line");
            wait_not_busy;
            
            // Test vertical line
            start_line(3, 0, 3, 10);
            #1;
            if (!busy_o) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not asserted for vertical line");
            wait_not_busy;
            
            // Test single point
            start_line(5, 5, 5, 5);
            #1;
            if (!busy_o) $fatal(1, "[REQ_WAIT_STATE] FAIL: busy_o not asserted for single point");
            wait_not_busy;
        end
    endtask
    
    // Test 3: Line prep state [REQ_LINE_PREP]
    task test_line_prep;
        begin
            $display("Test: Line prep [REQ_LINE_PREP]");
            apply_reset;
            
            // Test x major selection
            start_line(0, 0, 10, 5);
            #1;
            // Wait for line_prep_state
            @(posedge clk_i);
            #1;
            if (x_major_o !== 1) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o not set for x-major line");
            wait_not_busy;
            
            // Test y major selection
            start_line(0, 0, 5, 10);
            #1;
            @(posedge clk_i);
            #1;
            if (x_major_o !== 0) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o not cleared for y-major line");
            wait_not_busy;
            
            // Test equal axis deltas (should be y-major per spec)
            start_line(0, 0, 5, 5);
            #1;
            @(posedge clk_i);
            #1;
            if (x_major_o !== 0) $fatal(1, "[REQ_LINE_PREP] FAIL: x_major_o not cleared for equal deltas");
            wait_not_busy;
        end
    endtask
    
    // Test 4: Line state initialization [REQ_LINE_STATE_INIT]
    task test_line_state_init;
        begin
            $display("Test: Line state init [REQ_LINE_STATE_INIT]");
            apply_reset;
            
            // Test x-major init
            start_line(0, 0, 10, 5);
            #1;
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            if (major_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized for x-major");
            if (minor_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized for x-major");
            wait_not_busy;
            
            // Test y-major init
            start_line(0, 0, 5, 10);
            #1;
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            if (major_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: major_o not initialized for y-major");
            if (minor_o !== 0) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: minor_o not initialized for y-major");
            wait_not_busy;
            
            // Test left inside screen (valid_o should be set)
            start_line(0, 0, 10, 5);
            #1;
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            if (valid_o !== 1) $fatal(1, "[REQ_LINE_STATE_INIT] FAIL: valid_o not set for inside point");
            wait_not_busy;
        end
    endtask
    
    // Test 5: Raster validity [REQ_RASTER_VALIDITY]
    task test_raster_validity;
        begin
            $display("Test: Raster validity [REQ_RASTER_VALIDITY]");
            apply_reset;
            
            // Test read inside
            start_line(0, 0, 10, 5);
            #1;
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            read_pixel;
            #1;
            if (valid_o !== 1) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o not set after read inside");
            wait_not_busy;
            
            // Test read not requested
            start_line(0, 0, 10, 5);
            #1;
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            if (valid_o !== 0) $fatal(1, "[REQ_RASTER_VALIDITY] FAIL: valid_o set without read request");
            wait_not_busy;
        end
    endtask
    
    // Test 6: Raster step positive slope [REQ_RASTER_STEP_POS_SLOPE]
    task test_raster_pos_slope;
        begin
            $display("Test: Raster positive slope [REQ_RASTER_STEP_POS_SLOPE]");
            apply_reset;
            
            // Test x-major positive slope
            start_line(0, 0, 10, 5);
            #1;
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            read_pixel;
            #1;
            if (major_o !== 1) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: major_o not incremented for x-major");
            wait_not_busy;
            
            // Test y-major positive slope
            start_line(0, 0, 5, 10);
            #1;
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            read_pixel;
            #1;
            if (major_o !== 1) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: major_o not incremented for y-major");
            wait_not_busy;
            
            // Test minor increment (steep slope)
            start_line(0, 0, 5, 10);
            #1;
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            read_pixel;
            #1;
            if (minor_o !== 1) $fatal(1, "[REQ_RASTER_STEP_POS_SLOPE] FAIL: minor_o not incremented for steep slope");
            wait_not_busy;
        end
    endtask
    
    // Test 7: Raster step negative slope [REQ_RASTER_STEP_NEG_SLOPE]
    task test_raster_neg_slope;
        begin
            $display("Test: Raster negative slope [REQ_RASTER_STEP_NEG_SLOPE]");
            apply_reset;
            
            // Test y-major negative slope
            start_line(0, 10, 5, 0);
            #1;
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            read_pixel;
            #1;
            if (major_o !== 1) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: major_o not incremented for y-major neg slope");
            wait_not_busy;
            
            // Test x-major negative slope
            start_line(0, 5, 10, 0);
            #1;
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            read_pixel;
            #1;
            if (major_o !== 1) $fatal(1, "[REQ_RASTER_STEP_NEG_SLOPE] FAIL: major_o not incremented for x-major neg slope");
            wait_not_busy;
        end
    endtask
    
    // Test 8: Raster done [REQ_RASTER_DONE]
    task test_raster_done;
        begin
            $display("Test: Raster done [REQ_RASTER_DONE]");
            apply_reset;
            
            // Test line completion
            start_line(0, 0, 2, 1);
            #1;
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            read_pixel;
            #1;
            read_pixel;
            #1;
            read_pixel;
            #1;
            if (busy_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o not deasserted after line complete");
            if (valid_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: valid_o not cleared after line complete");
            wait_not_busy;
            
            // Test line completion without read
            start_line(0, 0, 1, 0);
            #1;
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            read_pixel;
            #1;
            @(posedge clk_i);
            #1;
            if (busy_o !== 0) $fatal(1, "[REQ_RASTER_DONE] FAIL: busy_o not deasserted without read");
            wait_not_busy;
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        
        test_reset;
        test_wait_state;
        test_line_prep;
        test_line_state_init;
        test_raster_validity;
        test_raster_pos_slope;
        test_raster_neg_slope;
        test_raster_done;
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: Simulation timeout");
    end
    
endmodule
