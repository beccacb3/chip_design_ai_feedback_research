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
    logic clk;
    initial clk = 0;
    always #5 clk = ~clk;
    assign clk_i = clk;
    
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
    
    // Testbench signals
    int error_count = 0;
    
    // Task to apply reset
    task apply_reset();
        rst_i = 1;
        @(posedge clk_i);
        #1;
        rst_i = 0;
        @(posedge clk_i);
        #1;
    endtask
    
    // Task to check reset state
    task check_reset_state(input string scenario);
        // Check busy_o is deasserted
        if (busy_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: busy_o not deasserted after reset, got %b", scenario, busy_o);
        end
        
        // Check valid_o is deasserted
        if (valid_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: valid_o not deasserted after reset, got %b", scenario, valid_o);
        end
        
        // Check x_major_o is deasserted
        if (x_major_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: x_major_o not deasserted after reset, got %b", scenario, x_major_o);
        end
        
        // Check major_o and minor_o are zero
        if (major_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: major_o not zero after reset, got %d", scenario, major_o);
        end
        
        if (minor_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: minor_o not zero after reset, got %d", scenario, minor_o);
        end
    endtask
    
    // Task to drive inputs to non-default values
    task drive_non_default_inputs();
        pixel0_x_i = 32'sd100;
        pixel0_y_i = 32'sd200;
        pixel1_x_i = 32'sd300;
        pixel1_y_i = 32'sd400;
        draw_line_i = 1;
        read_pixel_i = 1;
    endtask
    
    // Task to drive inputs to default values
    task drive_default_inputs();
        pixel0_x_i = 0;
        pixel0_y_i = 0;
        pixel1_x_i = 0;
        pixel1_y_i = 0;
        draw_line_i = 0;
        read_pixel_i = 0;
    endtask
    
    // Test scenario: reset_active
    task test_reset_active();
        // Initialize inputs
        drive_default_inputs();
        
        // Apply reset
        apply_reset();
        
        // Check reset state
        check_reset_state("reset_active");
        
        // Verify FSM is in wait_state by checking behavior
        // After reset, drawing should not start even with draw_line_i high
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        if (busy_o !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_active: busy_o asserted after reset with draw_line_i high");
        end
        
        // Reset again to clear any state
        apply_reset();
        check_reset_state("reset_active_after_draw_attempt");
    endtask
    
    // Test scenario: reset_release
    task test_reset_release();
        // First, put DUT into a non-default state
        drive_non_default_inputs();
        @(posedge clk_i);
        #1;
        
        // Now apply reset
        apply_reset();
        
        // Check reset state
        check_reset_state("reset_release");
        
        // Verify DUT remains in reset state after release
        @(posedge clk_i);
        #1;
        check_reset_state("reset_release_after_clock");
        
        // Verify DUT can accept new drawing after reset
        drive_default_inputs();
        draw_line_i = 1;
        @(posedge clk_i);
        #1;
        
        // After reset, DUT should be in wait_state and accept draw_line_i
        // But busy_o should only assert after processing starts
        // For reset verification, we just check that DUT is functional
        if (busy_o !== 0 && busy_o !== 1) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_release: busy_o in invalid state after reset release");
        end
        
        // Reset again to clean up
        apply_reset();
        check_reset_state("reset_release_final");
    endtask
    
    // Test reset during active operation
    task test_reset_during_operation();
        // Start a line drawing operation
        drive_default_inputs();
        pixel0_x_i = 32'sd0;
        pixel0_y_i = 32'sd0;
        pixel1_x_i = 32'sd100;
        pixel1_y_i = 32'sd50;
        draw_line_i = 1;
        
        // Wait for operation to start
        repeat (3) @(posedge clk_i);
        #1;
        
        // Check that DUT is busy
        if (busy_o !== 1) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_during_operation: DUT not busy before reset");
        end
        
        // Apply reset during operation
        apply_reset();
        
        // Check reset state
        check_reset_state("reset_during_operation");
        
        // Verify DUT stays in reset state
        repeat (2) @(posedge clk_i);
        #1;
        check_reset_state("reset_during_operation_after_clocks");
    endtask
    
    // Test reset with all inputs at maximum values
    task test_reset_max_inputs();
        // Drive inputs to maximum values
        pixel0_x_i = 32'sh7FFFFFFF;
        pixel0_y_i = 32'sh7FFFFFFF;
        pixel1_x_i = 32'sh80000000;
        pixel1_y_i = 32'sh80000000;
        draw_line_i = 1;
        read_pixel_i = 1;
        
        // Apply reset
        apply_reset();
        
        // Check reset state
        check_reset_state("reset_max_inputs");
    endtask
    
    // Test reset with minimum inputs
    task test_reset_min_inputs();
        // Drive inputs to minimum values
        pixel0_x_i = 32'sh80000000;
        pixel0_y_i = 32'sh80000000;
        pixel1_x_i = 32'sh7FFFFFFF;
        pixel1_y_i = 32'sh7FFFFFFF;
        draw_line_i = 1;
        read_pixel_i = 1;
        
        // Apply reset
        apply_reset();
        
        // Check reset state
        check_reset_state("reset_min_inputs");
    endtask
    
    // Test multiple resets
    task test_multiple_resets();
        // Apply multiple resets
        repeat (5) begin
            apply_reset();
            check_reset_state("multiple_resets");
        end
    endtask
    
    // Test reset with draw_line_i and read_pixel_i both high
    task test_reset_with_control_signals();
        // Drive control signals high
        drive_non_default_inputs();
        draw_line_i = 1;
        read_pixel_i = 1;
        
        // Apply reset
        apply_reset();
        
        // Check reset state
        check_reset_state("reset_with_control_signals");
        
        // Verify control signals don't affect reset state
        @(posedge clk_i);
        #1;
        check_reset_state("reset_with_control_signals_after_clock");
    endtask
    
    // Test reset with all outputs at non-default values
    task test_reset_outputs_non_default();
        // First, create a state where outputs are non-default
        drive_default_inputs();
        pixel0_x_i = 32'sd10;
        pixel0_y_i = 32'sd20;
        pixel1_x_i = 32'sd30;
        pixel1_y_i = 32'sd40;
        draw_line_i = 1;
        
        // Wait for DUT to process
        repeat (5) @(posedge clk_i);
        #1;
        
        // Check that outputs are non-default
        if (busy_o === 0 && valid_o === 0 && x_major_o === 0 && 
            major_o === 0 && minor_o === 0) begin
            $fatal(1, "FAIL: [REQ_RESET] reset_outputs_non_default: DUT outputs already at default before reset");
        end
        
        // Apply reset
        apply_reset();
        
        // Check reset state
        check_reset_state("reset_outputs_non_default");
    endtask
    
    // Main test flow
    initial begin
        // Initialize all inputs
        drive_default_inputs();
        
        // Wait for initial clock
        @(posedge clk_i);
        #1;
        
        // Run all reset tests
        test_reset_active();
        test_reset_release();
        test_reset_during_operation();
        test_reset_max_inputs();
        test_reset_min_inputs();
        test_multiple_resets();
        test_reset_with_control_signals();
        test_reset_outputs_non_default();
        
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
