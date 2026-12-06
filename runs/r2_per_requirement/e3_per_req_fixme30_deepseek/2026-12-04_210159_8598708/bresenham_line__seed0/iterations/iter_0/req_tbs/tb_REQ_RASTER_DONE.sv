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
        .valid_o(valid_o),
        .major_o(major_o),
        .minor_o(minor_o),
        .x_major_o(x_major_o)
    );
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Test variables
    integer test_count;
    integer errors;
    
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
            draw_line_i = 1;
            @(posedge clk_i);
            #1;
            draw_line_i = 0;
        end
    endtask
    
    // Task to wait for busy to deassert
    task wait_for_busy_deassert;
        begin
            // Wait until busy goes high (line drawing starts)
            wait(busy_o == 1);
            // Wait until busy goes low (line drawing complete)
            wait(busy_o == 0);
            #1;
        end
    endtask
    
    // Test 1: line_complete - Verify busy deasserts and valid clears when major reaches goal
    task test_line_complete;
        begin
            $display("  Running line_complete test...");
            reset_dut();
            
            // Start a simple horizontal line (x-major)
            start_line(0, 0, 10, 0);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read all pixels until line is complete
            while (busy_o == 1) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
                // Check valid_o is asserted when busy is high and we're reading
                if (busy_o == 1 && valid_o != 1) begin
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be high while busy and reading pixels");
                end
            end
            
            // After busy deasserts, check valid_o is cleared
            if (valid_o != 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared when line drawing completes");
            end
            
            // Check FSM returned to wait_state (busy should be low)
            if (busy_o != 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted after line completion");
            end
            
            // Verify we can start a new line immediately
            start_line(0, 0, 5, 0);
            wait(busy_o == 1);
            #1;
            if (busy_o != 1) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT should be able to accept new line after completion");
            end
            // Complete this line
            while (busy_o == 1) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
            end
            
            $display("  line_complete test passed");
        end
    endtask
    
    // Test 2: line_complete_no_read - Verify completion without reading all pixels
    task test_line_complete_no_read;
        begin
            $display("  Running line_complete_no_read test...");
            reset_dut();
            
            // Start a vertical line (y-major)
            start_line(0, 0, 0, 8);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read only a few pixels, then stop reading
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            @(posedge clk_i);
            #1;
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            
            // Wait for busy to deassert (should happen even without reading all pixels)
            wait_for_busy_deassert();
            
            // Check valid_o is cleared
            if (valid_o != 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared when line completes without reading");
            end
            
            // Check busy is deasserted
            if (busy_o != 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted after line completion without reading");
            end
            
            // Verify we can start another line
            start_line(0, 0, 3, 3);
            wait(busy_o == 1);
            #1;
            if (busy_o != 1) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] DUT should accept new line after completion without reading");
            end
            // Complete this line
            while (busy_o == 1) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
            end
            
            $display("  line_complete_no_read test passed");
        end
    endtask
    
    // Test 3: Edge case - Single pixel line
    task test_single_pixel;
        begin
            $display("  Running single_pixel test...");
            reset_dut();
            
            // Start a line with same start and end points
            start_line(5, 5, 5, 5);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read the single pixel
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            
            // Wait for busy to deassert
            wait_for_busy_deassert();
            
            // Check valid_o is cleared
            if (valid_o != 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared for single pixel line completion");
            end
            
            // Check busy is deasserted
            if (busy_o != 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted for single pixel line completion");
            end
            
            $display("  single_pixel test passed");
        end
    endtask
    
    // Test 4: Negative slope line
    task test_negative_slope;
        begin
            $display("  Running negative_slope test...");
            reset_dut();
            
            // Start a line with negative slope
            start_line(0, 10, 10, 0);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read all pixels
            while (busy_o == 1) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
            end
            
            // Check valid_o is cleared
            if (valid_o != 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared for negative slope line completion");
            end
            
            // Check busy is deasserted
            if (busy_o != 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted for negative slope line completion");
            end
            
            $display("  negative_slope test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        errors = 0;
        
        $display("Starting REQ_RASTER_DONE tests...");
        
        // Run all tests
        test_line_complete();
        test_count = test_count + 1;
        
        test_line_complete_no_read();
        test_count = test_count + 1;
        
        test_single_pixel();
        test_count = test_count + 1;
        
        test_negative_slope();
        test_count = test_count + 1;
        
        // All tests passed
        $display("PASS: [REQ_RASTER_DONE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RASTER_DONE] Testbench timeout - DUT did not complete as expected");
    end

endmodule
