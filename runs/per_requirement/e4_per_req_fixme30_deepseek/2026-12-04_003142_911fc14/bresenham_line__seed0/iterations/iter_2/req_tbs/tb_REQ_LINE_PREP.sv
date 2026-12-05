`timescale 1ns/1ps

module tb_REQ_LINE_PREP;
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
    
    // Test control
    integer test_num;
    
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
            @(negedge clk_i);
            rst_i = 0;
            @(negedge clk_i);
        end
    endtask
    
    // Task to start line drawing and wait for line_prep_state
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
            @(negedge clk_i);
            draw_line_i = 1;
            @(negedge clk_i);
            draw_line_i = 0;
            // Wait for busy_o to assert, indicating line drawing started
            wait(busy_o === 1);
            // Wait for line_prep_state to be entered
            wait(dut.state === dut.line_prep_state);
            // Wait one clock cycle for line_prep_state to complete
            @(negedge clk_i);
        end
    endtask
    
    // Task to check x_major_o and internal state after line_prep
    task check_line_prep;
        input expected_x_major;
        input [point_width-1:0] expected_delta_major;
        input [point_width-1:0] expected_delta_minor;
        input [31:0] test_desc;
        begin
            // Check x_major_o
            if (x_major_o !== expected_x_major) begin
                $fatal(1, "FAIL: [REQ_LINE_PREP] Test %0d: x_major_o = %0b, expected %0b", 
                       test_desc, x_major_o, expected_x_major);
            end
            
            // Check internal signals via hierarchical reference
            if (dut.delta_major !== expected_delta_major) begin
                $fatal(1, "FAIL: [REQ_LINE_PREP] Test %0d: delta_major = %0d, expected %0d", 
                       test_desc, dut.delta_major, expected_delta_major);
            end
            
            if (dut.delta_minor !== expected_delta_minor) begin
                $fatal(1, "FAIL: [REQ_LINE_PREP] Test %0d: delta_minor = %0d, expected %0d", 
                       test_desc, dut.delta_minor, expected_delta_minor);
            end
            
            // Check state transition to line_state
            if (dut.state !== dut.line_state) begin
                $fatal(1, "FAIL: [REQ_LINE_PREP] Test %0d: state = %0d, expected line_state (%0d)", 
                       test_desc, dut.state, dut.line_state);
            end
        end
    endtask
    
    // Helper function to create fixed-point value from integer
    function signed [point_width-1:-subpixel_width] make_fixed;
        input integer int_val;
        begin
            make_fixed = int_val << subpixel_width;
        end
    endfunction
    
    // Test 1: x_major_selected - |xdiff| > |ydiff|
    task test_x_major;
        begin
            test_num = 1;
            reset_dut();
            // x0=0, y0=0, x1=10, y1=5 -> xdiff=10, ydiff=5, x_major
            start_line(make_fixed(0), make_fixed(0), make_fixed(10), make_fixed(5));
            check_line_prep(1, 10, 5, test_num);
            $display("Test %0d (x_major_selected) passed", test_num);
        end
    endtask
    
    // Test 2: y_major_selected - |ydiff| > |xdiff|
    task test_y_major;
        begin
            test_num = 2;
            reset_dut();
            // x0=0, y0=0, x1=5, y1=10 -> xdiff=5, ydiff=10, y_major
            start_line(make_fixed(0), make_fixed(0), make_fixed(5), make_fixed(10));
            check_line_prep(0, 10, 5, test_num);
            $display("Test %0d (y_major_selected) passed", test_num);
        end
    endtask
    
    // Test 3: equal_axis_deltas - |xdiff| == |ydiff|
    task test_equal_axis;
        begin
            test_num = 3;
            reset_dut();
            // x0=0, y0=0, x1=5, y1=5 -> xdiff=5, ydiff=5, y_major (per spec: otherwise)
            start_line(make_fixed(0), make_fixed(0), make_fixed(5), make_fixed(5));
            check_line_prep(0, 5, 5, test_num);
            $display("Test %0d (equal_axis_deltas) passed", test_num);
        end
    endtask
    
    // Test 4: x_major with negative deltas
    task test_x_major_negative;
        begin
            test_num = 4;
            reset_dut();
            // x0=10, y0=5, x1=0, y1=0 -> xdiff=10, ydiff=5, x_major
            start_line(make_fixed(10), make_fixed(5), make_fixed(0), make_fixed(0));
            check_line_prep(1, 10, 5, test_num);
            $display("Test %0d (x_major_negative) passed", test_num);
        end
    endtask
    
    // Test 5: y_major with negative deltas
    task test_y_major_negative;
        begin
            test_num = 5;
            reset_dut();
            // x0=5, y0=10, x1=0, y1=0 -> xdiff=5, ydiff=10, y_major
            start_line(make_fixed(5), make_fixed(10), make_fixed(0), make_fixed(0));
            check_line_prep(0, 10, 5, test_num);
            $display("Test %0d (y_major_negative) passed", test_num);
        end
    endtask
    
    // Test 6: x_major with mixed signs
    task test_x_major_mixed;
        begin
            test_num = 6;
            reset_dut();
            // x0=-5, y0=3, x1=5, y1=-2 -> xdiff=10, ydiff=5, x_major
            start_line(make_fixed(-5), make_fixed(3), make_fixed(5), make_fixed(-2));
            check_line_prep(1, 10, 5, test_num);
            $display("Test %0d (x_major_mixed) passed", test_num);
        end
    endtask
    
    // Test 7: y_major with mixed signs
    task test_y_major_mixed;
        begin
            test_num = 7;
            reset_dut();
            // x0=3, y0=-5, x1=-2, y1=5 -> xdiff=5, ydiff=10, y_major
            start_line(make_fixed(3), make_fixed(-5), make_fixed(-2), make_fixed(5));
            check_line_prep(0, 10, 5, test_num);
            $display("Test %0d (y_major_mixed) passed", test_num);
        end
    endtask
    
    // Test 8: x_major with large values
    task test_x_major_large;
        begin
            test_num = 8;
            reset_dut();
            // x0=0, y0=0, x1=100, y1=50 -> xdiff=100, ydiff=50, x_major
            start_line(make_fixed(0), make_fixed(0), make_fixed(100), make_fixed(50));
            check_line_prep(1, 100, 50, test_num);
            $display("Test %0d (x_major_large) passed", test_num);
        end
    endtask
    
    // Test 9: y_major with large values
    task test_y_major_large;
        begin
            test_num = 9;
            reset_dut();
            // x0=0, y0=0, x1=50, y1=100 -> xdiff=50, ydiff=100, y_major
            start_line(make_fixed(0), make_fixed(0), make_fixed(50), make_fixed(100));
            check_line_prep(0, 100, 50, test_num);
            $display("Test %0d (y_major_large) passed", test_num);
        end
    endtask
    
    // Test 10: x_major with subpixel values
    task test_x_major_subpixel;
        begin
            test_num = 10;
            reset_dut();
            // x0=0.5, y0=0.25, x1=10.5, y1=5.25 -> xdiff=10, ydiff=5, x_major
            // Fixed-point: 0.5 = 0x8000, 0.25 = 0x4000, 10.5 = 0xA8000, 5.25 = 0x54000
            start_line(32'h00008000, 32'h00004000, 32'h000A8000, 32'h00054000);
            check_line_prep(1, 10, 5, test_num);
            $display("Test %0d (x_major_subpixel) passed", test_num);
        end
    endtask
    
    // Test 11: y_major with subpixel values
    task test_y_major_subpixel;
        begin
            test_num = 11;
            reset_dut();
            // x0=0.25, y0=0.5, x1=5.25, y1=10.5 -> xdiff=5, ydiff=10, y_major
            // Fixed-point: 0.25 = 0x4000, 0.5 = 0x8000, 5.25 = 0x54000, 10.5 = 0xA8000
            start_line(32'h00004000, 32'h00008000, 32'h00054000, 32'h000A8000);
            check_line_prep(0, 10, 5, test_num);
            $display("Test %0d (y_major_subpixel) passed", test_num);
        end
    endtask
    
    // Test 12: equal_axis with negative values
    task test_equal_axis_negative;
        begin
            test_num = 12;
            reset_dut();
            // x0=-5, y0=-5, x1=0, y1=0 -> xdiff=5, ydiff=5, y_major (per spec: otherwise)
            start_line(make_fixed(-5), make_fixed(-5), make_fixed(0), make_fixed(0));
            check_line_prep(0, 5, 5, test_num);
            $display("Test %0d (equal_axis_negative) passed", test_num);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        $display("Starting REQ_LINE_PREP tests...");
        
        test_x_major();
        test_y_major();
        test_equal_axis();
        test_x_major_negative();
        test_y_major_negative();
        test_x_major_mixed();
        test_y_major_mixed();
        test_x_major_large();
        test_y_major_large();
        test_x_major_subpixel();
        test_y_major_subpixel();
        test_equal_axis_negative();
        
        $display("PASS: [REQ_LINE_PREP]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_LINE_PREP] Simulation timeout");
    end
    
endmodule
