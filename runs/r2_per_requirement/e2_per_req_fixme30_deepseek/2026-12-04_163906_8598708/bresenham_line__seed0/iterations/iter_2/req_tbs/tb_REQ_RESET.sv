`timescale 1ns/1ps

module tb_REQ_RESET;
    // DUT interface signals
    parameter point_width = 16;
    parameter subpixel_width = 16;
    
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
    
    // Task to initialize all inputs
    task initialize_inputs;
        begin
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 0;
            pixel1_y_i = 0;
            draw_line_i = 0;
            read_pixel_i = 0;
        end
    endtask
    
    // Test 1: Reset active - check outputs are cleared
    task test_reset_active;
        begin
            initialize_inputs();
            
            // Apply reset
            rst_i = 1;
            @(posedge clk_i);
            #1; // Wait for outputs to settle
            
            check_reset_state("reset_active");
            
            // Keep reset active for multiple cycles
            repeat (3) @(posedge clk_i);
            #1;
            check_reset_state("reset_active_multiple_cycles");
        end
    endtask
    
    // Test 2: Reset release - check module stays in reset state
    task test_reset_release;
        begin
            // Release reset
            rst_i = 0;
            @(posedge clk_i);
            #1;
            
            // Check outputs remain in reset state
            check_reset_state("reset_release");
            
            // Wait a few more cycles to ensure no spurious activity
            repeat (3) @(posedge clk_i);
            #1;
            check_reset_state("reset_release_stable");
        end
    endtask
    
    // Test 3: Reset during operation - start a line then reset
    task test_reset_during_operation;
        begin
            integer wait_count;
            
            // Start a line drawing operation with proper fixed-point values
            rst_i = 0;
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 32'sd100 <<< 16;  // 100 in fixed-point
            pixel1_y_i = 32'sd50 <<< 16;   // 50 in fixed-point
            draw_line_i = 1;
            
            // Hold draw_line_i for multiple cycles
            @(posedge clk_i);
            @(posedge clk_i);
            @(posedge clk_i);
            draw_line_i = 0;
            
            // Wait for module to become busy with timeout
            wait_count = 0;
            while (busy_o !== 1'b1 && wait_count < 100) begin
                @(posedge clk_i);
                wait_count = wait_count + 1;
            end
            
            if (busy_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] reset_during_operation - DUT never became busy");
            end
            
            #1;
            
            // Assert reset while busy
            rst_i = 1;
            @(posedge clk_i);
            #1;
            
            check_reset_state("reset_during_operation");
            
            // Keep reset active
            repeat (2) @(posedge clk_i);
            #1;
            check_reset_state("reset_during_operation_stable");
        end
    endtask
    
    // Test 4: Reset after operation completes
    task test_reset_after_operation;
        begin
            integer wait_count;
            
            // Complete a line drawing operation with proper fixed-point values
            rst_i = 0;
            pixel0_x_i = 0;
            pixel0_y_i = 0;
            pixel1_x_i = 32'sd10 <<< 16;   // 10 in fixed-point
            pixel1_y_i = 32'sd5 <<< 16;    // 5 in fixed-point
            draw_line_i = 1;
            
            // Hold draw_line_i for multiple cycles
            @(posedge clk_i);
            @(posedge clk_i);
            @(posedge clk_i);
            draw_line_i = 0;
            
            // Wait for operation to complete with timeout
            wait_count = 0;
            while (busy_o !== 1'b0 && wait_count < 200) begin
                @(posedge clk_i);
                wait_count = wait_count + 1;
            end
            
            if (busy_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] reset_after_operation - DUT never completed operation");
            end
            
            #1;
            
            // Assert reset
            rst_i = 1;
            @(posedge clk_i);
            #1;
            
            check_reset_state("reset_after_operation");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        initialize_inputs();
        rst_i = 0;
        
        // Wait for global reset
        #20;
        
        // Run tests
        test_reset_active();
        test_reset_release();
        test_reset_during_operation();
        test_reset_after_operation();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_RESET] Testbench timeout");
    end
    
endmodule
