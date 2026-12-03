`timescale 1ns/1ps

module tb_REQ_RESET;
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
    
    // Task to check reset state
    task check_reset_state;
        input [127:0] test_name;
        begin
            // Check all outputs are deasserted/zero
            if (busy_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %0s - busy_o not deasserted after reset, got %b", test_name, busy_o);
            end
            if (valid_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %0s - valid_o not deasserted after reset, got %b", test_name, valid_o);
            end
            if (x_major_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %0s - x_major_o not deasserted after reset, got %b", test_name, x_major_o);
            end
            if (major_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RESET] %0s - major_o not zero after reset, got %0d", test_name, major_o);
            end
            if (minor_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RESET] %0s - minor_o not zero after reset, got %0d", test_name, minor_o);
            end
        end
    endtask
    
    // Task to apply reset with sufficient duration
    task apply_reset;
        begin
            rst_i = 1;
            // Hold reset for 5 clock cycles (50ns) to ensure full reset propagation
            repeat (5) @(posedge clk_i);
            #1;
            rst_i = 0;
            // Wait for reset deassertion to settle
            #10;
        end
    endtask
    
    // Task to initialize inputs
    task init_inputs;
        begin
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 0;
            pixel1_y_i = 0;
            draw_line_i = 0;
            read_pixel_i = 0;
        end
    endtask
    
    // Test 1: reset_active - Check reset while idle
    task test_reset_active_idle;
        begin
            init_inputs();
            
            // Apply reset
            apply_reset();
            
            // Check reset state
            check_reset_state("reset_active_idle");
            
            // Wait a few cycles to ensure state remains stable
            repeat (3) @(posedge clk_i);
            #1;
            check_reset_state("reset_active_idle_stable");
        end
    endtask
    
    // Test 2: reset_active - Check reset while busy (during line drawing)
    task test_reset_active_busy;
        begin
            // Start a line drawing operation
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 100;
            pixel1_y_i = 50;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            // Wait for busy to assert
            @(posedge clk_i);
            #1;
            if (!busy_o) begin
                $fatal(1, "FAIL: [REQ_RESET] reset_active_busy - DUT not busy before reset");
            end
            
            // Apply reset while busy
            apply_reset();
            
            // Check reset state
            check_reset_state("reset_active_busy");
            
            // Wait a few cycles to ensure state remains stable
            repeat (3) @(posedge clk_i);
            #1;
            check_reset_state("reset_active_busy_stable");
        end
    endtask
    
    // Test 3: reset_active - Check reset with valid output
    task test_reset_active_valid;
        begin
            // Start a line drawing operation
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 10;
            pixel1_y_i = 5;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            // Wait for valid output
            wait (valid_o === 1'b1);
            #1;
            
            // Apply reset while valid is high
            apply_reset();
            
            // Check reset state
            check_reset_state("reset_active_valid");
        end
    endtask
    
    // Test 4: reset_release - Check DUT can operate after reset
    task test_reset_release;
        begin
            // Apply reset
            apply_reset();
            
            // Verify DUT can start a new line after reset
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 5;
            pixel1_y_i = 5;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            @(posedge clk_i);
            #1;
            
            // Check that DUT starts processing
            if (!busy_o) begin
                $fatal(1, "FAIL: [REQ_RESET] reset_release - DUT not busy after starting line");
            end
            
            // Check first valid output
            wait (valid_o === 1'b1);
            #1;
            
            // Verify first pixel is correct (should be start point)
            if (x_major_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] reset_release - x_major_o incorrect, got %b", x_major_o);
            end
            if (major_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RESET] reset_release - major_o incorrect, got %0d", major_o);
            end
            if (minor_o !== 0) begin
                $fatal(1, "FAIL: [REQ_RESET] reset_release - minor_o incorrect, got %0d", minor_o);
            end
        end
    endtask
    
    // Test 5: reset_release - Check multiple resets
    task test_multiple_resets;
        begin
            integer i;
            // Apply multiple resets
            for (i = 0; i < 3; i = i + 1) begin
                apply_reset();
                check_reset_state("multiple_resets");
            end
            
            // Verify DUT still works after multiple resets
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 3;
            pixel1_y_i = 3;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            @(posedge clk_i);
            #1;
            
            if (!busy_o) begin
                $fatal(1, "FAIL: [REQ_RESET] multiple_resets - DUT not busy after starting line");
            end
        end
    endtask
    
    // Test 6: reset_release - Check reset during read operation
    task test_reset_during_read;
        begin
            // Start a line drawing operation
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 10;
            pixel1_y_i = 10;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            // Wait for first valid output
            wait (valid_o === 1'b1);
            #1;
            
            // Request next pixel
            read_pixel_i = 1;
            @(posedge clk_i);
            #1;
            
            // Apply reset during read operation
            apply_reset();
            
            // Check reset state
            check_reset_state("reset_during_read");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        init_inputs();
        rst_i = 0;
        
        // Wait for global reset
        #10;
        
        // Run all tests
        test_reset_active_idle();
        test_reset_active_busy();
        test_reset_active_valid();
        test_reset_release();
        test_multiple_resets();
        test_reset_during_read();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RESET] Testbench timeout");
    end
    
endmodule
