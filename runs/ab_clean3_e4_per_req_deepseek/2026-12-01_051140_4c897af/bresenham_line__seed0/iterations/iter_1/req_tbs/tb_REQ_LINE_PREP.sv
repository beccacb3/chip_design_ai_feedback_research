module tb_REQ_LINE_PREP;
    // DUT interface parameters
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
    // Testbench signals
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
    
    // Task to wait for signal with timeout
    task wait_for_signal;
        input signal_value;
        input [31:0] timeout_cycles;
        output found;
        reg [31:0] count;
        begin
            found = 0;
            count = 0;
            while (count < timeout_cycles) begin
                @(negedge clk_i);
                if (signal_value) begin
                    found = 1;
                    count = timeout_cycles;
                end else begin
                    count = count + 1;
                end
            end
        end
    endtask
    
    // Test task to check line preparation
    task check_line_prep;
        input signed [point_width-1:-subpixel_width] x0;
        input signed [point_width-1:-subpixel_width] y0;
        input signed [point_width-1:-subpixel_width] x1;
        input signed [point_width-1:-subpixel_width] y1;
        input expected_x_major;
        input [point_width-1:0] expected_delta_major;
        input [point_width-1:0] expected_delta_minor;
        input [127:0] test_name;
        
        reg signed [point_width-1:-subpixel_width] xdiff;
        reg signed [point_width-1:-subpixel_width] ydiff;
        reg [point_width-1:0] abs_xdiff;
        reg [point_width-1:0] abs_ydiff;
        reg found;
        integer i;
        
        begin
            // Reset DUT
            rst_i = 1;
            draw_line_i = 0;
            read_pixel_i = 0;
            @(negedge clk_i);
            rst_i = 0;
            @(negedge clk_i);
            
            // Calculate expected values
            xdiff = x1 - x0;
            ydiff = y1 - y0;
            abs_xdiff = (xdiff < 0) ? -xdiff : xdiff;
            abs_ydiff = (ydiff < 0) ? -ydiff : ydiff;
            
            // Apply inputs
            pixel0_x_i = x0;
            pixel0_y_i = y0;
            pixel1_x_i = x1;
            pixel1_y_i = y1;
            
            // Start line drawing
            @(negedge clk_i);
            draw_line_i = 1;
            @(negedge clk_i);
            draw_line_i = 0;
            
            // Wait for busy_o to assert (indicates line_prep completed)
            wait_for_signal(busy_o, 100, found);
            if (!found) begin
                $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: busy_o not asserted", test_name);
            end
            
            // Wait for valid_o to assert (first pixel ready)
            wait_for_signal(valid_o, 100, found);
            if (!found) begin
                $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: valid_o not asserted for first pixel", test_name);
            end
            
            // Check x_major_o
            if (x_major_o !== expected_x_major) begin
                $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: x_major_o = %0b, expected %0b", 
                       test_name, x_major_o, expected_x_major);
            end
            
            // Check initial pixel output
            if (expected_x_major) begin
                if (major_o !== x0[point_width-1:0]) begin
                    $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: major_o = %0d, expected %0d", 
                           test_name, major_o, x0[point_width-1:0]);
                end
                if (minor_o !== y0[point_width-1:0]) begin
                    $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: minor_o = %0d, expected %0d", 
                           test_name, minor_o, y0[point_width-1:0]);
                end
            end else begin
                if (major_o !== y0[point_width-1:0]) begin
                    $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: major_o = %0d, expected %0d", 
                           test_name, major_o, y0[point_width-1:0]);
                end
                if (minor_o !== x0[point_width-1:0]) begin
                    $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: minor_o = %0d, expected %0d", 
                           test_name, minor_o, x0[point_width-1:0]);
                end
            end
            
            // Wait for line to complete
            i = 0;
            while (busy_o && i < 100) begin
                @(negedge clk_i);
                read_pixel_i = 1;
                @(negedge clk_i);
                read_pixel_i = 0;
                i = i + 1;
            end
            
            if (i >= 100) begin
                $fatal(1, "FAIL: [REQ_LINE_PREP] %0s: Line drawing did not complete", test_name);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
        
        // Wait for reset
        @(negedge clk_i);
        rst_i = 1;
        @(negedge clk_i);
        rst_i = 0;
        @(negedge clk_i);
        
        // Test 1: x_major_selected - |dx| > |dy|
        check_line_prep(
            16'sd0, 16'sd0, 16'sd10, 16'sd5,
            1'b1, 16'd10, 16'd5,
            "x_major_selected"
        );
        
        // Test 2: y_major_selected - |dy| > |dx|
        check_line_prep(
            16'sd0, 16'sd0, 16'sd5, 16'sd10,
            1'b0, 16'd10, 16'd5,
            "y_major_selected"
        );
        
        // Test 3: equal_axis_deltas - |dx| == |dy|
        check_line_prep(
            16'sd0, 16'sd0, 16'sd5, 16'sd5,
            1'b0, 16'd5, 16'd5,
            "equal_axis_deltas"
        );
        
        // Test 4: Negative deltas - x major with negative direction
        check_line_prep(
            16'sd10, 16'sd5, 16'sd0, 16'sd0,
            1'b1, 16'd10, 16'd5,
            "x_major_negative"
        );
        
        // Test 5: Negative deltas - y major with negative direction
        check_line_prep(
            16'sd5, 16'sd10, 16'sd0, 16'sd0,
            1'b0, 16'd10, 16'd5,
            "y_major_negative"
        );
        
        // Test 6: Zero delta in minor axis
        check_line_prep(
            16'sd0, 16'sd0, 16'sd10, 16'sd0,
            1'b1, 16'd10, 16'd0,
            "horizontal_line"
        );
        
        // Test 7: Zero delta in major axis
        check_line_prep(
            16'sd0, 16'sd0, 16'sd0, 16'sd10,
            1'b0, 16'd10, 16'd0,
            "vertical_line"
        );
        
        // Test 8: Single point (no movement)
        check_line_prep(
            16'sd3, 16'sd4, 16'sd3, 16'sd4,
            1'b0, 16'd0, 16'd0,
            "single_point"
        );
        
        // Test 9: Large coordinates
        check_line_prep(
            -16'sd100, -16'sd50, 16'sd100, 16'sd50,
            1'b1, 16'd200, 16'd100,
            "large_coordinates"
        );
        
        // Test 10: Subpixel precision
        check_line_prep(
            16'sd0 + 16'sd32768, 16'sd0, 16'sd10 + 16'sd32768, 16'sd5,
            1'b1, 16'd10, 16'd5,
            "subpixel_precision"
        );
        
        // All tests passed
        $display("PASS: [REQ_LINE_PREP]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_LINE_PREP] Testbench timeout");
    end
    
endmodule
