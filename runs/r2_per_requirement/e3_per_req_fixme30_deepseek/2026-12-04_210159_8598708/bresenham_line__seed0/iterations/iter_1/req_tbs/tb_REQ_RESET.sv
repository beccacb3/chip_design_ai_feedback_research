`timescale 1ns/1ps

module tb_REQ_RESET;
    // DUT interface signals
    logic clk_i;
    logic rst_i;
    logic signed [15:-16] pixel0_x_i;
    logic signed [15:-16] pixel0_y_i;
    logic signed [15:-16] pixel1_x_i;
    logic signed [15:-16] pixel1_y_i;
    logic draw_line_i;
    logic read_pixel_i;
    logic busy_o;
    logic valid_o;
    logic signed [15:0] major_o;
    logic signed [15:0] minor_o;
    logic x_major_o;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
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
    
    // Test task to check reset state
    task check_reset_state(input string scenario);
        begin
            if (busy_o !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s: busy_o not deasserted after reset, got %0d", scenario, busy_o);
            if (valid_o !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s: valid_o not deasserted after reset, got %0d", scenario, valid_o);
            if (x_major_o !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s: x_major_o not deasserted after reset, got %0d", scenario, x_major_o);
            if (major_o !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s: major_o not cleared after reset, got %0d", scenario, major_o);
            if (minor_o !== 0)
                $fatal(1, "FAIL: [REQ_RESET] %s: minor_o not cleared after reset, got %0d", scenario, minor_o);
        end
    endtask
    
    // Test 1: reset_active - Check reset while idle
    task test_reset_active_idle;
        begin
            // Initialize inputs
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 0;
            pixel1_y_i = 0;
            draw_line_i = 0;
            read_pixel_i = 0;
            
            // Apply reset
            @(negedge clk_i);
            rst_i = 1;
            @(posedge clk_i);
            #1;
            check_reset_state("reset_active_idle");
            @(negedge clk_i);
            rst_i = 0;
        end
    endtask
    
    // Test 2: reset_active - Check reset during line drawing
    task test_reset_active_during_draw;
        begin
            // Start a line drawing operation
            @(negedge clk_i);
            rst_i = 0;
            pixel0_x_i = 16'sd0;
            pixel0_y_i = 16'sd0;
            pixel1_x_i = 16'sd100;
            pixel1_y_i = 16'sd50;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            // Wait for busy to assert
            @(posedge clk_i);
            #1;
            if (busy_o !== 1)
                $fatal(1, "FAIL: [REQ_RESET] reset_during_draw: DUT not busy before reset");
            
            // Apply reset while busy
            @(negedge clk_i);
            rst_i = 1;
            draw_line_i = 0;
            @(posedge clk_i);
            #1;
            check_reset_state("reset_during_draw");
            @(negedge clk_i);
            rst_i = 0;
        end
    endtask
    
    // Test 3: reset_active - Check reset after drawing completes
    task test_reset_active_after_draw;
        integer i;
        logic line_done;
        begin
            // Complete a line drawing
            @(negedge clk_i);
            rst_i = 0;
            pixel0_x_i = 16'sd0;
            pixel0_y_i = 16'sd0;
            pixel1_x_i = 16'sd10;
            pixel1_y_i = 16'sd5;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            // Wait for line to complete
            line_done = 0;
            for (i = 0; i < 20; i = i + 1) begin
                @(posedge clk_i);
                #1;
                if (busy_o === 0 && valid_o === 0) begin
                    line_done = 1;
                    i = 20; // exit loop
                end
            end
            
            // Apply reset
            @(negedge clk_i);
            rst_i = 1;
            @(posedge clk_i);
            #1;
            check_reset_state("reset_after_draw");
            @(negedge clk_i);
            rst_i = 0;
        end
    endtask
    
    // Test 4: reset_release - Check DUT can operate after reset release
    task test_reset_release;
        integer timeout_count;
        begin
            // Apply and release reset
            @(negedge clk_i);
            rst_i = 1;
            @(posedge clk_i);
            #1;
            check_reset_state("reset_release_pre");
            @(negedge clk_i);
            rst_i = 0;
            
            // Verify DUT can start new operation after reset
            @(negedge clk_i);
            pixel0_x_i = 16'sd0;
            pixel0_y_i = 16'sd0;
            pixel1_x_i = 16'sd5;
            pixel1_y_i = 16'sd5;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            @(posedge clk_i);
            #1;
            if (busy_o !== 1)
                $fatal(1, "FAIL: [REQ_RESET] reset_release: DUT not busy after starting new line");
            
            // Wait for first valid output with timeout
            timeout_count = 0;
            while (valid_o !== 1 && timeout_count < 100) begin
                @(posedge clk_i);
                #1;
                timeout_count = timeout_count + 1;
            end
            if (valid_o !== 1)
                $fatal(1, "FAIL: [REQ_RESET] reset_release: Timeout waiting for valid output");
            
            if (major_o !== 0 || minor_o !== 0)
                $fatal(1, "FAIL: [REQ_RESET] reset_release: First pixel not (0,0), got (%0d,%0d)", major_o, minor_o);
            
            // Clean up
            @(negedge clk_i);
            draw_line_i = 0;
            read_pixel_i = 0;
        end
    endtask
    
    // Test 5: reset_active - Check reset clears internal state (FSM)
    task test_reset_clears_fsm;
        integer timeout_count;
        begin
            // Start a line and get into raster state
            @(negedge clk_i);
            rst_i = 0;
            pixel0_x_i = 16'sd0;
            pixel0_y_i = 16'sd0;
            pixel1_x_i = 16'sd100;
            pixel1_y_i = 16'sd50;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            // Wait for valid output (indicates raster state) with timeout
            timeout_count = 0;
            while (valid_o !== 1 && timeout_count < 100) begin
                @(posedge clk_i);
                #1;
                timeout_count = timeout_count + 1;
            end
            if (valid_o !== 1)
                $fatal(1, "FAIL: [REQ_RESET] reset_clears_fsm: Timeout waiting for valid output");
            
            // Apply reset
            @(negedge clk_i);
            rst_i = 1;
            draw_line_i = 0;
            @(posedge clk_i);
            #1;
            check_reset_state("reset_clears_fsm");
            @(negedge clk_i);
            rst_i = 0;
        end
    endtask
    
    // Test 6: reset_active - Check reset with read_pixel asserted
    task test_reset_with_read_pixel;
        integer timeout_count;
        begin
            // Start a line
            @(negedge clk_i);
            rst_i = 0;
            pixel0_x_i = 16'sd0;
            pixel0_y_i = 16'sd0;
            pixel1_x_i = 16'sd10;
            pixel1_y_i = 16'sd5;
            draw_line_i = 1;
            read_pixel_i = 0;
            
            // Wait for valid output with timeout
            timeout_count = 0;
            while (valid_o !== 1 && timeout_count < 100) begin
                @(posedge clk_i);
                #1;
                timeout_count = timeout_count + 1;
            end
            if (valid_o !== 1)
                $fatal(1, "FAIL: [REQ_RESET] reset_with_read_pixel: Timeout waiting for valid output");
            
            // Assert read_pixel and apply reset
            @(negedge clk_i);
            read_pixel_i = 1;
            rst_i = 1;
            draw_line_i = 0;
            @(posedge clk_i);
            #1;
            check_reset_state("reset_with_read_pixel");
            @(negedge clk_i);
            rst_i = 0;
            read_pixel_i = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        rst_i = 0;
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
        
        // Wait for initial stabilization
        #20;
        
        // Run all reset tests
        test_reset_active_idle;
        test_reset_active_during_draw;
        test_reset_active_after_draw;
        test_reset_release;
        test_reset_clears_fsm;
        test_reset_with_read_pixel;
        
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
