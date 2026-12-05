`timescale 1ns/1ps

module tb_REQ_RASTER_DONE;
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
    
    // Task to start a line drawing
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
    
    // Task to wait for busy to deassert
    task wait_for_busy_deassert;
        begin
            // Wait for busy to be asserted first
            wait(busy_o == 1);
            // Then wait for it to deassert
            wait(busy_o == 0);
            #1;
        end
    endtask
    
    // Test scenario: line_complete
    // Verify that when major coordinate reaches goal, busy deasserts and valid clears
    task test_line_complete;
        begin
            $display("  Testing line_complete scenario...");
            
            // Reset DUT
            reset_dut();
            
            // Start a simple horizontal line from (0,0) to (5,0)
            start_line(0, 0, 5, 0);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read all pixels until line is complete
            while (busy_o) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
                @(posedge clk_i);
                #1;
            end
            
            // Check that busy is deasserted
            if (busy_o !== 0)
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted after line completion");
            
            // Check that valid is cleared
            if (valid_o !== 0)
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared after line completion");
            
            // Check that major has reached its goal
            if (x_major_o) begin
                if (major_o !== 5)
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 5 (goal) for horizontal line, got %0d", major_o);
            end else begin
                if (major_o !== 0)
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 0 (goal) for vertical line, got %0d", major_o);
            end
            
            $display("  line_complete scenario passed");
        end
    endtask
    
    // Test scenario: line_complete_no_read
    // Verify that line completes even without reading all pixels
    task test_line_complete_no_read;
        begin
            $display("  Testing line_complete_no_read scenario...");
            
            // Reset DUT
            reset_dut();
            
            // Start a simple vertical line from (0,0) to (0,5)
            start_line(0, 0, 0, 5);
            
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
            
            // Wait for busy to deassert (line should complete internally)
            wait_for_busy_deassert();
            
            // Check that busy is deasserted
            if (busy_o !== 0)
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted after line completion without reading");
            
            // Check that valid is cleared
            if (valid_o !== 0)
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared after line completion without reading");
            
            // Check that major has reached its goal
            if (x_major_o) begin
                if (major_o !== 0)
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 0 (goal) for vertical line, got %0d", major_o);
            end else begin
                if (major_o !== 5)
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 5 (goal) for horizontal line, got %0d", major_o);
            end
            
            $display("  line_complete_no_read scenario passed");
        end
    endtask
    
    // Test diagonal line completion
    task test_diagonal_line;
        begin
            $display("  Testing diagonal line completion...");
            
            // Reset DUT
            reset_dut();
            
            // Start a diagonal line from (0,0) to (5,5)
            start_line(0, 0, 5, 5);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read all pixels until line is complete
            while (busy_o) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
                @(posedge clk_i);
                #1;
            end
            
            // Check that busy is deasserted
            if (busy_o !== 0)
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted after diagonal line completion");
            
            // Check that valid is cleared
            if (valid_o !== 0)
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared after diagonal line completion");
            
            // Check that major has reached its goal
            if (x_major_o) begin
                if (major_o !== 5)
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 5 (goal) for diagonal line, got %0d", major_o);
            end else begin
                if (major_o !== 5)
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 5 (goal) for diagonal line, got %0d", major_o);
            end
            
            $display("  diagonal line completion passed");
        end
    endtask
    
    // Test negative slope line completion
    task test_negative_slope;
        begin
            $display("  Testing negative slope line completion...");
            
            // Reset DUT
            reset_dut();
            
            // Start a line with negative slope from (0,5) to (5,0)
            start_line(0, 5, 5, 0);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read all pixels until line is complete
            while (busy_o) begin
                read_pixel_i = 1;
                @(posedge clk_i);
                #1;
                read_pixel_i = 0;
                @(posedge clk_i);
                #1;
            end
            
            // Check that busy is deasserted
            if (busy_o !== 0)
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted after negative slope line completion");
            
            // Check that valid is cleared
            if (valid_o !== 0)
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared after negative slope line completion");
            
            // Check that major has reached its goal
            if (x_major_o) begin
                if (major_o !== 5)
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 5 (goal) for negative slope line, got %0d", major_o);
            end else begin
                if (major_o !== 0)
                    $fatal(1, "FAIL: [REQ_RASTER_DONE] major_o should be 0 (goal) for negative slope line, got %0d", major_o);
            end
            
            $display("  negative slope line completion passed");
        end
    endtask
    
    // Test single pixel line
    task test_single_pixel;
        begin
            $display("  Testing single pixel line completion...");
            
            // Reset DUT
            reset_dut();
            
            // Start a single pixel line from (3,3) to (3,3)
            start_line(3, 3, 3, 3);
            
            // Wait for busy to assert
            wait(busy_o == 1);
            #1;
            
            // Read the single pixel
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
            @(posedge clk_i);
            #1;
            
            // Wait for busy to deassert
            wait_for_busy_deassert();
            
            // Check that busy is deasserted
            if (busy_o !== 0)
                $fatal(1, "FAIL: [REQ_RASTER_DONE] busy_o should be deasserted after single pixel line completion");
            
            // Check that valid is cleared
            if (valid_o !== 0)
                $fatal(1, "FAIL: [REQ_RASTER_DONE] valid_o should be cleared after single pixel line completion");
            
            $display("  single pixel line completion passed");
        end
    endtask
    
    // Main test flow
    initial begin
        test_count = 0;
        
        $display("Starting REQ_RASTER_DONE tests...");
        
        // Test line_complete scenario
        test_line_complete();
        test_count = test_count + 1;
        
        // Test line_complete_no_read scenario
        test_line_complete_no_read();
        test_count = test_count + 1;
        
        // Additional edge case tests
        test_diagonal_line();
        test_count = test_count + 1;
        
        test_negative_slope();
        test_count = test_count + 1;
        
        test_single_pixel();
        test_count = test_count + 1;
        
        $display("PASS: [REQ_RASTER_DONE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RASTER_DONE] Testbench timeout");
    end

endmodule
