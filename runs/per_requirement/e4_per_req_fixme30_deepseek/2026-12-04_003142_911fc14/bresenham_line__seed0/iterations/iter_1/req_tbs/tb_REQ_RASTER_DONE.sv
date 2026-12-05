`timescale 1ns/1ps

module tb_REQ_RASTER_DONE;
    // Parameters matching DUT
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
    integer test_count;
    
    // Task to reset DUT
    task reset_dut;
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
            @(posedge clk_i);
            #1;
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
        end
    endtask
    
    // Task to wait for busy to assert
    task wait_for_busy;
        integer i;
        reg found_busy;
        begin
            found_busy = 0;
            // Wait up to 10 clocks for busy
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk_i);
                #1;
                if (busy_o) begin
                    found_busy = 1;
                    i = 10; // exit loop
                end
            end
            if (!found_busy) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT did not assert busy_o after draw_line_i");
            end
        end
    endtask
    
    // Task to read all pixels until line complete
    task read_all_pixels;
        integer max_iterations;
        integer iter;
        begin
            max_iterations = 1000; // safety bound
            iter = 0;
            // Read pixels until busy deasserts
            while (busy_o && iter < max_iterations) begin
                @(posedge clk_i);
                #1;
                if (valid_o) begin
                    read_pixel_i = 1;
                    @(posedge clk_i);
                    #1;
                    read_pixel_i = 0;
                end
                iter = iter + 1;
            end
            if (iter >= max_iterations) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] Timeout waiting for line completion");
            end
        end
    endtask
    
    // Task to wait for line completion without reading
    task wait_for_completion_no_read;
        input integer max_wait;
        integer i;
        reg found_done;
        begin
            found_done = 0;
            for (i = 0; i < max_wait; i = i + 1) begin
                @(posedge clk_i);
                #1;
                if (!busy_o) begin
                    found_done = 1;
                    i = max_wait; // exit loop
                end
            end
            if (!found_done) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after line completion without reads");
            end
        end
    endtask
    
    // Test 1: line_complete - normal line completion with reads
    task test_line_complete;
        begin
            $display("Starting test_line_complete");
            reset_dut();
            
            // Draw a simple horizontal line from (0,0) to (10,0)
            start_line(0, 0, 10, 0);
            wait_for_busy();
            
            // Read all pixels until line completes
            read_all_pixels();
            
            // Check that busy is deasserted and valid is cleared
            if (busy_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after line completion");
            end
            if (valid_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after line completion");
            end
            
            // Check that DUT returns to wait state by starting new line
            start_line(0, 0, 5, 0);
            wait_for_busy();
            read_all_pixels();
            
            if (busy_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT did not return to wait_state after line completion");
            end
            
            $display("test_line_complete passed");
        end
    endtask
    
    // Test 2: line_complete_no_read - line completes without reading all pixels
    task test_line_complete_no_read;
        begin
            $display("Starting test_line_complete_no_read");
            reset_dut();
            
            // Draw a vertical line from (0,0) to (0,5)
            start_line(0, 0, 0, 5);
            wait_for_busy();
            
            // Wait for line to complete without reading all pixels
            wait_for_completion_no_read(20);
            
            // Check that busy is deasserted
            if (busy_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after line completion without reads");
            end
            
            // Check that valid is cleared
            if (valid_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after line completion without reads");
            end
            
            // Check that DUT returns to wait state
            start_line(0, 0, 3, 0);
            wait_for_busy();
            read_all_pixels();
            
            if (busy_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT did not return to wait_state after line completion without reads");
            end
            
            $display("test_line_complete_no_read passed");
        end
    endtask
    
    // Test 3: line_complete - diagonal line with negative slope
    task test_diagonal_line;
        begin
            $display("Starting test_diagonal_line");
            reset_dut();
            
            // Draw a diagonal line from (0,0) to (5,5)
            start_line(0, 0, 5, 5);
            wait_for_busy();
            
            // Read all pixels
            read_all_pixels();
            
            // Check completion
            if (busy_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after diagonal line completion");
            end
            if (valid_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after diagonal line completion");
            end
            
            $display("test_diagonal_line passed");
        end
    endtask
    
    // Test 4: line_complete - line with negative slope
    task test_negative_slope;
        begin
            $display("Starting test_negative_slope");
            reset_dut();
            
            // Draw a line with negative slope from (0,5) to (5,0)
            start_line(0, 5, 5, 0);
            wait_for_busy();
            
            // Read all pixels
            read_all_pixels();
            
            // Check completion
            if (busy_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after negative slope line completion");
            end
            if (valid_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after negative slope line completion");
            end
            
            $display("test_negative_slope passed");
        end
    endtask
    
    // Test 5: line_complete - single pixel line
    task test_single_pixel;
        begin
            $display("Starting test_single_pixel");
            reset_dut();
            
            // Draw a single pixel line from (3,3) to (3,3)
            start_line(3, 3, 3, 3);
            wait_for_busy();
            
            // Read all pixels
            read_all_pixels();
            
            // Check completion
            if (busy_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after single pixel line completion");
            end
            if (valid_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after single pixel line completion");
            end
            
            $display("test_single_pixel passed");
        end
    endtask
    
    // Test 6: line_complete_no_read - single pixel line without reads
    task test_single_pixel_no_read;
        begin
            $display("Starting test_single_pixel_no_read");
            reset_dut();
            
            // Draw a single pixel line from (2,2) to (2,2)
            start_line(2, 2, 2, 2);
            wait_for_busy();
            
            // Wait for completion without reading
            wait_for_completion_no_read(10);
            
            // Check completion
            if (busy_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after single pixel line completion without reads");
            end
            if (valid_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after single pixel line completion without reads");
            end
            
            $display("test_single_pixel_no_read passed");
        end
    endtask
    
    // Test 7: line_complete - long line to ensure proper termination
    task test_long_line;
        begin
            $display("Starting test_long_line");
            reset_dut();
            
            // Draw a long line from (0,0) to (100,50)
            start_line(0, 0, 100, 50);
            wait_for_busy();
            
            // Read all pixels
            read_all_pixels();
            
            // Check completion
            if (busy_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after long line completion");
            end
            if (valid_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after long line completion");
            end
            
            $display("test_long_line passed");
        end
    endtask
    
    // Test 8: line_complete_no_read - long line without reads
    task test_long_line_no_read;
        begin
            $display("Starting test_long_line_no_read");
            reset_dut();
            
            // Draw a long line from (0,0) to (50,100)
            start_line(0, 0, 50, 100);
            wait_for_busy();
            
            // Wait for completion without reading
            wait_for_completion_no_read(200);
            
            // Check completion
            if (busy_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o still high after long line completion without reads");
            end
            if (valid_o) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o still high after long line completion without reads");
            end
            
            $display("test_long_line_no_read passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Run all tests
        test_line_complete();
        test_count = test_count + 1;
        
        test_line_complete_no_read();
        test_count = test_count + 1;
        
        test_diagonal_line();
        test_count = test_count + 1;
        
        test_negative_slope();
        test_count = test_count + 1;
        
        test_single_pixel();
        test_count = test_count + 1;
        
        test_single_pixel_no_read();
        test_count = test_count + 1;
        
        test_long_line();
        test_count = test_count + 1;
        
        test_long_line_no_read();
        test_count = test_count + 1;
        
        // All tests passed
        $display("PASS: [REQ_RASTER_DONE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RASTER_DONE] Testbench timeout");
    end

endmodule
