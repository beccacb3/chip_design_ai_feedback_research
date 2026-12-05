module tb_REQ_RASTER_STEP_POS_SLOPE;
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
    
    // Test state
    integer test_num;
    integer pixel_count;
    reg [point_width-1:0] expected_major;
    reg [point_width-1:0] expected_minor;
    reg [point_width-1:0] expected_eps;
    reg [point_width-1:0] expected_delta_major;
    reg [point_width-1:0] expected_delta_minor;
    reg expected_x_major;
    reg expected_minor_slope_positive;
    reg [point_width-1:0] expected_major_goal;
    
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
    
    // Task to start line drawing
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
    
    // Task to wait for valid output
    task wait_for_valid;
        begin
            while (!valid_o) begin
                @(posedge clk_i);
                #1;
            end
        end
    endtask
    
    // Task to read next pixel
    task read_next_pixel;
        begin
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            read_pixel_i = 0;
        end
    endtask
    
    // Task to check x-major positive slope with minor increment
    task check_pos_slope_x_major_inc_minor;
        begin
            // Line from (0,0) to (5,3) - positive slope, x-major
            // delta_major = 5, delta_minor = 3
            // eps starts at 0
            // Step 1: eps*2 + delta_minor = 3 < 5, no minor inc, eps = 3
            // Step 2: eps*2 + delta_minor = 9 >= 5, minor inc, eps = 9-5 = 4
            // Step 3: eps*2 + delta_minor = 11 >= 5, minor inc, eps = 11-5 = 6
            // Step 4: eps*2 + delta_minor = 15 >= 5, minor inc, eps = 15-5 = 10
            // Step 5: eps*2 + delta_minor = 23 >= 5, minor inc, eps = 23-5 = 18
            
            reset_dut();
            start_line(0, 0, 5, 3);
            
            // Wait for line_prep and line_state
            repeat (2) @(posedge clk_i);
            #1;
            
            // Check x_major_o
            if (x_major_o !== 1) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o not set for x-major line");
            end
            
            // Check first pixel
            wait_for_valid();
            if (major_o !== 0 || minor_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] First pixel mismatch: got (%0d,%0d), expected (0,0)", major_o, minor_o);
            end
            
            // Read and check subsequent pixels
            expected_major = 0;
            expected_minor = 0;
            expected_eps = 0;
            expected_delta_major = 5;
            expected_delta_minor = 3;
            expected_major_goal = 5;
            
            for (pixel_count = 0; pixel_count < 5; pixel_count++) begin
                read_next_pixel();
                wait_for_valid();
                
                // Calculate expected next pixel
                expected_major = expected_major + 1;
                if ((expected_eps * 2 + expected_delta_minor) >= expected_delta_major) begin
                    expected_minor = expected_minor + 1;
                    expected_eps = expected_eps * 2 + expected_delta_minor - expected_delta_major;
                end else begin
                    expected_eps = expected_eps * 2 + expected_delta_minor;
                end
                
                if (major_o !== expected_major || minor_o !== expected_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Pixel %0d mismatch: got (%0d,%0d), expected (%0d,%0d)", 
                           pixel_count+1, major_o, minor_o, expected_major, expected_minor);
                end
            end
            
            // Check final pixel
            read_next_pixel();
            wait_for_valid();
            if (major_o !== 5 || minor_o !== 3) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Final pixel mismatch: got (%0d,%0d), expected (5,3)", major_o, minor_o);
            end
        end
    endtask
    
    // Task to check x-major positive slope without minor increment
    task check_pos_slope_x_major_no_inc_minor;
        begin
            // Line from (0,0) to (5,1) - positive slope, x-major
            // delta_major = 5, delta_minor = 1
            // eps starts at 0
            // Step 1: eps*2 + delta_minor = 1 < 5, no minor inc, eps = 1
            // Step 2: eps*2 + delta_minor = 3 < 5, no minor inc, eps = 3
            // Step 3: eps*2 + delta_minor = 7 >= 5, minor inc, eps = 7-5 = 2
            // Step 4: eps*2 + delta_minor = 5 >= 5, minor inc, eps = 5-5 = 0
            // Step 5: eps*2 + delta_minor = 1 < 5, no minor inc, eps = 1
            
            reset_dut();
            start_line(0, 0, 5, 1);
            
            // Wait for line_prep and line_state
            repeat (2) @(posedge clk_i);
            #1;
            
            // Check x_major_o
            if (x_major_o !== 1) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o not set for x-major line");
            end
            
            // Check first pixel
            wait_for_valid();
            if (major_o !== 0 || minor_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] First pixel mismatch: got (%0d,%0d), expected (0,0)", major_o, minor_o);
            end
            
            // Read and check subsequent pixels
            expected_major = 0;
            expected_minor = 0;
            expected_eps = 0;
            expected_delta_major = 5;
            expected_delta_minor = 1;
            expected_major_goal = 5;
            
            for (pixel_count = 0; pixel_count < 5; pixel_count++) begin
                read_next_pixel();
                wait_for_valid();
                
                // Calculate expected next pixel
                expected_major = expected_major + 1;
                if ((expected_eps * 2 + expected_delta_minor) >= expected_delta_major) begin
                    expected_minor = expected_minor + 1;
                    expected_eps = expected_eps * 2 + expected_delta_minor - expected_delta_major;
                end else begin
                    expected_eps = expected_eps * 2 + expected_delta_minor;
                end
                
                if (major_o !== expected_major || minor_o !== expected_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Pixel %0d mismatch: got (%0d,%0d), expected (%0d,%0d)", 
                           pixel_count+1, major_o, minor_o, expected_major, expected_minor);
                end
            end
            
            // Check final pixel
            read_next_pixel();
            wait_for_valid();
            if (major_o !== 5 || minor_o !== 1) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Final pixel mismatch: got (%0d,%0d), expected (5,1)", major_o, minor_o);
            end
        end
    endtask
    
    // Task to check y-major positive slope with minor increment
    task check_pos_slope_y_major_inc_minor;
        begin
            // Line from (0,0) to (3,5) - positive slope, y-major
            // delta_major = 5, delta_minor = 3
            // eps starts at 0
            // Step 1: eps*2 + delta_minor = 3 < 5, no minor inc, eps = 3
            // Step 2: eps*2 + delta_minor = 9 >= 5, minor inc, eps = 9-5 = 4
            // Step 3: eps*2 + delta_minor = 11 >= 5, minor inc, eps = 11-5 = 6
            // Step 4: eps*2 + delta_minor = 15 >= 5, minor inc, eps = 15-5 = 10
            // Step 5: eps*2 + delta_minor = 23 >= 5, minor inc, eps = 23-5 = 18
            
            reset_dut();
            start_line(0, 0, 3, 5);
            
            // Wait for line_prep and line_state
            repeat (2) @(posedge clk_i);
            #1;
            
            // Check x_major_o
            if (x_major_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o not cleared for y-major line");
            end
            
            // Check first pixel
            wait_for_valid();
            if (major_o !== 0 || minor_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] First pixel mismatch: got (%0d,%0d), expected (0,0)", major_o, minor_o);
            end
            
            // Read and check subsequent pixels
            expected_major = 0;
            expected_minor = 0;
            expected_eps = 0;
            expected_delta_major = 5;
            expected_delta_minor = 3;
            expected_major_goal = 5;
            
            for (pixel_count = 0; pixel_count < 5; pixel_count++) begin
                read_next_pixel();
                wait_for_valid();
                
                // Calculate expected next pixel
                expected_major = expected_major + 1;
                if ((expected_eps * 2 + expected_delta_minor) >= expected_delta_major) begin
                    expected_minor = expected_minor + 1;
                    expected_eps = expected_eps * 2 + expected_delta_minor - expected_delta_major;
                end else begin
                    expected_eps = expected_eps * 2 + expected_delta_minor;
                end
                
                if (major_o !== expected_major || minor_o !== expected_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Pixel %0d mismatch: got (%0d,%0d), expected (%0d,%0d)", 
                           pixel_count+1, major_o, minor_o, expected_major, expected_minor);
                end
            end
            
            // Check final pixel
            read_next_pixel();
            wait_for_valid();
            if (major_o !== 5 || minor_o !== 3) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Final pixel mismatch: got (%0d,%0d), expected (5,3)", major_o, minor_o);
            end
        end
    endtask
    
    // Task to check y-major positive slope without minor increment
    task check_pos_slope_y_major_no_inc_minor;
        begin
            // Line from (0,0) to (1,5) - positive slope, y-major
            // delta_major = 5, delta_minor = 1
            // eps starts at 0
            // Step 1: eps*2 + delta_minor = 1 < 5, no minor inc, eps = 1
            // Step 2: eps*2 + delta_minor = 3 < 5, no minor inc, eps = 3
            // Step 3: eps*2 + delta_minor = 7 >= 5, minor inc, eps = 7-5 = 2
            // Step 4: eps*2 + delta_minor = 5 >= 5, minor inc, eps = 5-5 = 0
            // Step 5: eps*2 + delta_minor = 1 < 5, no minor inc, eps = 1
            
            reset_dut();
            start_line(0, 0, 1, 5);
            
            // Wait for line_prep and line_state
            repeat (2) @(posedge clk_i);
            #1;
            
            // Check x_major_o
            if (x_major_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] x_major_o not cleared for y-major line");
            end
            
            // Check first pixel
            wait_for_valid();
            if (major_o !== 0 || minor_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] First pixel mismatch: got (%0d,%0d), expected (0,0)", major_o, minor_o);
            end
            
            // Read and check subsequent pixels
            expected_major = 0;
            expected_minor = 0;
            expected_eps = 0;
            expected_delta_major = 5;
            expected_delta_minor = 1;
            expected_major_goal = 5;
            
            for (pixel_count = 0; pixel_count < 5; pixel_count++) begin
                read_next_pixel();
                wait_for_valid();
                
                // Calculate expected next pixel
                expected_major = expected_major + 1;
                if ((expected_eps * 2 + expected_delta_minor) >= expected_delta_major) begin
                    expected_minor = expected_minor + 1;
                    expected_eps = expected_eps * 2 + expected_delta_minor - expected_delta_major;
                end else begin
                    expected_eps = expected_eps * 2 + expected_delta_minor;
                end
                
                if (major_o !== expected_major || minor_o !== expected_minor) begin
                    $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Pixel %0d mismatch: got (%0d,%0d), expected (%0d,%0d)", 
                           pixel_count+1, major_o, minor_o, expected_major, expected_minor);
                end
            end
            
            // Check final pixel
            read_next_pixel();
            wait_for_valid();
            if (major_o !== 5 || minor_o !== 1) begin
                $fatal(1, "FAIL: [REQ_RASTER_STEP_POS_SLOPE] Final pixel mismatch: got (%0d,%0d), expected (5,1)", major_o, minor_o);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        
        // Test 1: x-major positive slope with minor increment
        test_num = 1;
        check_pos_slope_x_major_inc_minor();
        
        // Test 2: x-major positive slope without minor increment
        test_num = 2;
        check_pos_slope_x_major_no_inc_minor();
        
        // Test 3: y-major positive slope with minor increment
        test_num = 3;
        check_pos_slope_y_major_inc_minor();
        
        // Test 4: y-major positive slope without minor increment
        test_num = 4;
        check_pos_slope_y_major_no_inc_minor();
        
        // All tests passed
        $display("PASS: [REQ_RASTER_STEP_POS_SLOPE]");
        $finish;
    end
    
endmodule
