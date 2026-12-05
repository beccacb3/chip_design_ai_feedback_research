`timescale 1ns/1ps

module tb_REQ_RASTER_VALIDITY;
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
    
    // Test state tracking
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
    
    // Task to wait for DUT to enter raster_state and produce first valid output
    task wait_for_raster;
        begin
            // Wait for busy_o to be asserted
            wait(busy_o === 1);
            // Wait for first valid output (may take multiple cycles)
            // Sample valid_o after clock edge to avoid race
            @(posedge clk_i);
            #1;
            // Wait until valid_o is asserted or timeout
            fork
                begin
                    // Wait for valid_o to be asserted
                    while (valid_o !== 1) begin
                        @(posedge clk_i);
                        #1;
                    end
                end
                begin
                    // Timeout after 20 cycles
                    repeat(20) @(posedge clk_i);
                    $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Timeout waiting for first valid output");
                end
            join_any
            disable fork;
        end
    endtask
    
    // Task to start a line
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
            // Wait for DUT to reach raster_state and produce first valid output
            wait_for_raster();
        end
    endtask
    
    // Task to check valid_o behavior
    task check_valid;
        input expected_valid;
        input [127:0] scenario_name;
        begin
            if (valid_o !== expected_valid) begin
                $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] %0s: expected valid_o=%0b, got %0b", 
                       scenario_name, expected_valid, valid_o);
            end
        end
    endtask
    
    // Task to apply read_pixel and check on next cycle
    task apply_read_and_check;
        input read_value;
        input expected_valid;
        input [127:0] scenario_name;
        begin
            // Apply read signal before clock edge
            read_pixel_i = read_value;
            // Wait for clock edge and sample after
            @(posedge clk_i);
            #1;
            check_valid(expected_valid, scenario_name);
        end
    endtask
    
    // Test 1: read_inside - read requested, point inside screen
    task test_read_inside;
        begin
            reset_dut();
            // Start a simple horizontal line from (0,0) to (10,0)
            start_line(0, 0, 10, 0);
            
            // Should be in raster_state with first point valid
            check_valid(1, "read_inside_initial");
            
            // Apply read with point inside screen
            apply_read_and_check(1, 1, "read_inside_with_read");
            
            // Continue reading
            apply_read_and_check(1, 1, "read_inside_continue");
        end
    endtask
    
    // Test 2: read_outside - read requested, point outside screen
    task test_read_outside;
        begin
            reset_dut();
            // Start a line that goes outside screen bounds
            start_line(0, 0, 20, 0);
            
            // First point should be valid
            check_valid(1, "read_outside_initial");
            
            // Read through points until we go outside
            // Use a loop with bounded iterations
            integer i;
            for (i = 0; i < 20; i = i + 1) begin
                apply_read_and_check(1, 1, "read_outside_inside");
                // Check if we've gone outside by checking major_o
                if (major_o > 15) begin
                    // Now should be outside screen
                    apply_read_and_check(1, 0, "read_outside_outside");
                    break;
                end
            end
        end
    endtask
    
    // Test 3: prev_outside - previous point was outside, current inside
    task test_prev_outside;
        begin
            reset_dut();
            // Start a line that goes outside
            start_line(0, 0, 20, 0);
            
            // Read until outside
            integer i;
            for (i = 0; i < 20; i = i + 1) begin
                apply_read_and_check(1, 1, "prev_outside_inside");
                if (major_o > 15) begin
                    apply_read_and_check(1, 0, "prev_outside_outside");
                    break;
                end
            end
            
            // Now read without read_pixel to test prev_outside behavior
            read_pixel_i = 0;
            @(posedge clk_i);
            #1;
            // Should still be outside
            check_valid(0, "prev_outside_no_read");
            
            // Now read again - should still be outside
            apply_read_and_check(1, 0, "prev_outside_read_again");
        end
    endtask
    
    // Test 4: prev_inside - previous point was inside, current inside
    task test_prev_inside;
        begin
            reset_dut();
            // Simple line entirely inside screen
            start_line(0, 0, 5, 0);
            
            // First point valid
            check_valid(1, "prev_inside_initial");
            
            // Read without read_pixel - should still be valid
            read_pixel_i = 0;
            @(posedge clk_i);
            #1;
            check_valid(1, "prev_inside_no_read");
            
            // Read with read_pixel - should be valid
            apply_read_and_check(1, 1, "prev_inside_with_read");
        end
    endtask
    
    // Test 5: read_not_requested - no read requested
    task test_read_not_requested;
        begin
            reset_dut();
            // Simple line
            start_line(0, 0, 5, 0);
            
            // First point valid
            check_valid(1, "read_not_requested_initial");
            
            // No read requested, point inside
            read_pixel_i = 0;
            @(posedge clk_i);
            #1;
            check_valid(1, "read_not_requested_inside");
            
            // No read requested, point outside
            // Start a line that goes outside
            reset_dut();
            start_line(0, 0, 20, 0);
            
            // Read until outside
            integer i;
            for (i = 0; i < 20; i = i + 1) begin
                apply_read_and_check(1, 1, "read_not_requested_inside2");
                if (major_o > 15) begin
                    apply_read_and_check(1, 0, "read_not_requested_outside");
                    break;
                end
            end
            
            // No read, still outside
            read_pixel_i = 0;
            @(posedge clk_i);
            #1;
            check_valid(0, "read_not_requested_outside_no_read");
        end
    endtask
    
    // Test 6: previously_outside_screen flag update
    task test_prev_outside_flag;
        begin
            reset_dut();
            // Test that previously_outside_screen updates correctly
            // Line that goes outside
            start_line(0, 0, 20, 0);
            
            // Read until outside
            integer i;
            for (i = 0; i < 20; i = i + 1) begin
                apply_read_and_check(1, 1, "prev_flag_inside");
                if (major_o > 15) begin
                    apply_read_and_check(1, 0, "prev_flag_outside");
                    break;
                end
            end
            
            // Now read again - should still be outside
            apply_read_and_check(1, 0, "prev_flag_outside2");
            
            // Now start a new line that's inside
            reset_dut();
            start_line(0, 0, 5, 0);
            
            // Should be valid immediately
            check_valid(1, "prev_flag_new_line");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Run all tests
        test_read_inside();
        test_count = test_count + 1;
        
        test_read_outside();
        test_count = test_count + 1;
        
        test_prev_outside();
        test_count = test_count + 1;
        
        test_prev_inside();
        test_count = test_count + 1;
        
        test_read_not_requested();
        test_count = test_count + 1;
        
        test_prev_outside_flag();
        test_count = test_count + 1;
        
        // All tests passed
        $display("PASS: [REQ_RASTER_VALIDITY]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RASTER_VALIDITY] Testbench timeout");
    end

endmodule
