module tb_REQ_LINE_PREP;
    // DUT interface signals
    logic clk_i;
    logic rst_i;
    logic signed [15:0] pixel0_x_i;
    logic signed [15:0] pixel0_y_i;
    logic signed [15:0] pixel1_x_i;
    logic signed [15:0] pixel1_y_i;
    logic draw_line_i;
    logic read_pixel_i;
    logic busy_o;
    logic x_major_o;
    logic signed [15:0] major_o;
    logic signed [15:0] minor_o;
    logic valid_o;
    
    // DUT instantiation
    bresenham_line dut (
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
    
    // Testbench local variables
    int test_num = 0;
    
    // Task to apply reset
    task apply_reset();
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
    endtask
    
    // Task to start line drawing and wait for line_prep_state
    task start_line(input logic signed [15:0] x0, y0, x1, y1);
        // Set inputs
        pixel0_x_i = x0;
        pixel0_y_i = y0;
        pixel1_x_i = x1;
        pixel1_y_i = y1;
        
        // Assert draw_line
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        draw_line_i = 0;
        
        // Wait for line_prep_state (state 1) - we can observe busy_o
        // After draw_line, module should enter line_prep_state
        // We need to wait for the state transition
        @(posedge clk_i);
        #1;
        
        // Now in line_prep_state, wait for transition to line_state
        // The line_prep_state takes one clock cycle
        @(posedge clk_i);
        #1;
        
        // Now should be in line_state
    endtask
    
    // Task to check x_major selection
    task check_x_major(input logic signed [15:0] x0, y0, x1, y1, 
                       input string test_name);
        logic signed [31:0] xdiff, ydiff;
        logic expected_x_major;
        
        test_num++;
        $display("Running test %0d: %s", test_num, test_name);
        
        // Calculate expected values
        xdiff = x1 - x0;
        ydiff = y1 - y0;
        if (xdiff < 0) xdiff = -xdiff;
        if (ydiff < 0) ydiff = -ydiff;
        
        expected_x_major = (xdiff > ydiff) ? 1'b1 : 1'b0;
        
        // Start line drawing
        start_line(x0, y0, x1, y1);
        
        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] %s: x_major_o = %0d, expected %0d", 
                   test_name, x_major_o, expected_x_major);
        end
        
        // Check busy_o is high (still processing)
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] %s: busy_o = %0d, expected 1", 
                   test_name, busy_o);
        end
        
        // Check valid_o is low during line_state
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] %s: valid_o = %0d, expected 0", 
                   test_name, valid_o);
        end
        
        $display("  x_major_o = %0d (expected %0d) - PASS", x_major_o, expected_x_major);
    endtask
    
    // Task to check y_major selection
    task check_y_major(input logic signed [15:0] x0, y0, x1, y1,
                       input string test_name);
        logic signed [31:0] xdiff, ydiff;
        logic expected_x_major;
        
        test_num++;
        $display("Running test %0d: %s", test_num, test_name);
        
        // Calculate expected values
        xdiff = x1 - x0;
        ydiff = y1 - y0;
        if (xdiff < 0) xdiff = -xdiff;
        if (ydiff < 0) ydiff = -ydiff;
        
        expected_x_major = (xdiff > ydiff) ? 1'b1 : 1'b0;
        
        // Start line drawing
        start_line(x0, y0, x1, y1);
        
        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] %s: x_major_o = %0d, expected %0d", 
                   test_name, x_major_o, expected_x_major);
        end
        
        // Check busy_o is high (still processing)
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] %s: busy_o = %0d, expected 1", 
                   test_name, busy_o);
        end
        
        // Check valid_o is low during line_state
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] %s: valid_o = %0d, expected 0", 
                   test_name, valid_o);
        end
        
        $display("  x_major_o = %0d (expected %0d) - PASS", x_major_o, expected_x_major);
    endtask
    
    // Task to check equal axis deltas
    task check_equal_axis(input logic signed [15:0] x0, y0, x1, y1,
                          input string test_name);
        logic signed [31:0] xdiff, ydiff;
        logic expected_x_major;
        
        test_num++;
        $display("Running test %0d: %s", test_num, test_name);
        
        // Calculate expected values
        xdiff = x1 - x0;
        ydiff = y1 - y0;
        if (xdiff < 0) xdiff = -xdiff;
        if (ydiff < 0) ydiff = -ydiff;
        
        // For equal deltas, spec says Y is major (x_major_o = 0)
        expected_x_major = 1'b0;
        
        // Start line drawing
        start_line(x0, y0, x1, y1);
        
        // Check x_major_o
        if (x_major_o !== expected_x_major) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] %s: x_major_o = %0d, expected %0d", 
                   test_name, x_major_o, expected_x_major);
        end
        
        // Check busy_o is high (still processing)
        if (busy_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] %s: busy_o = %0d, expected 1", 
                   test_name, busy_o);
        end
        
        // Check valid_o is low during line_state
        if (valid_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_LINE_PREP] %s: valid_o = %0d, expected 0", 
                   test_name, valid_o);
        end
        
        $display("  x_major_o = %0d (expected %0d) - PASS", x_major_o, expected_x_major);
    endtask
    
    // Initial block to run tests
    initial begin
        // Initialize signals
        clk_i = 0;
        rst_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        
        // Generate clock
        forever begin
            #5 clk_i = ~clk_i;
        end
    end
    
    // Test sequence
    initial begin
        // Wait for clock to start
        #10;
        
        // Apply reset
        apply_reset();
        
        // Test 1: x_major_selected - horizontal line (x diff > y diff)
        check_x_major(0, 0, 100, 10, "x_major_selected_horizontal");
        
        // Test 2: x_major_selected - steep x line
        check_x_major(-50, 20, 50, 30, "x_major_selected_steep_x");
        
        // Test 3: x_major_selected - negative slope
        check_x_major(10, 50, 110, 40, "x_major_selected_negative_slope");
        
        // Test 4: y_major_selected - vertical line (y diff > x diff)
        check_y_major(0, 0, 10, 100, "y_major_selected_vertical");
        
        // Test 5: y_major_selected - steep y line
        check_y_major(-20, -50, 30, 50, "y_major_selected_steep_y");
        
        // Test 6: y_major_selected - negative slope
        check_y_major(50, 10, 40, 110, "y_major_selected_negative_slope");
        
        // Test 7: equal_axis_deltas - 45 degree line
        check_equal_axis(0, 0, 100, 100, "equal_axis_deltas_45deg");
        
        // Test 8: equal_axis_deltas - negative 45 degree line
        check_equal_axis(0, 100, 100, 0, "equal_axis_deltas_neg_45deg");
        
        // Test 9: equal_axis_deltas - zero length line
        check_equal_axis(50, 50, 50, 50, "equal_axis_deltas_zero_length");
        
        // Test 10: x_major_selected - large coordinates
        check_x_major(-32768, -32768, 32767, 0, "x_major_selected_large_coords");
        
        // Test 11: y_major_selected - large coordinates
        check_y_major(-32768, -32768, 0, 32767, "y_major_selected_large_coords");
        
        // Test 12: x_major_selected - single pixel difference
        check_x_major(5, 5, 6, 5, "x_major_selected_single_pixel");
        
        // Test 13: y_major_selected - single pixel difference
        check_y_major(5, 5, 5, 6, "y_major_selected_single_pixel");
        
        // Test 14: equal_axis_deltas - single pixel diagonal
        check_equal_axis(5, 5, 6, 6, "equal_axis_deltas_single_diag");
        
        // All tests passed
        $display("PASS: [REQ_LINE_PREP]");
        $finish;
    end
    
endmodule
