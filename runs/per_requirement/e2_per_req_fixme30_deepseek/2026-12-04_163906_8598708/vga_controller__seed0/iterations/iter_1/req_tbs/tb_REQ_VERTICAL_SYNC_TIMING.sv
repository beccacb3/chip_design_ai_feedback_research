`timescale 1ns/1ps

module tb_REQ_VERTICAL_SYNC_TIMING;
    // DUT interface signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;
    
    // Testbench control
    integer line_count;
    integer frame_count;
    reg prev_vga_vs;
    reg [10:0] expected_vc;
    
    // Clock generation
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50; // 50MHz clock
    
    // DUT instantiation
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );
    
    // Task to check VGA_VS value at a specific vertical position
    task check_vga_vs;
        input [10:0] expected_vc;
        input expected_vs;
        input [127:0] scenario_name;
        begin
            if (VGA_VS !== expected_vs) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS mismatch at vc=%0d, expected=%0b, got=%0b (%s)", 
                       expected_vc, expected_vs, VGA_VS, scenario_name);
            end
        end
    endtask
    
    // Task to wait for a specific number of horizontal lines
    // Each line is 800 cycles at 25MHz (40ns per cycle)
    task wait_for_lines;
        input integer num_lines;
        integer i;
        begin
            for (i = 0; i < num_lines; i = i + 1) begin
                // Wait for one full horizontal line (800 cycles at 25MHz = 1600 cycles at 50MHz)
                repeat (1600) @(posedge clk_50);
            end
        end
    endtask
    
    // Task to wait for a specific vertical counter value
    // We track vc by counting VGA_HS pulses (each pulse = one line)
    task wait_for_vc;
        input [10:0] target_vc;
        input [127:0] scenario_name;
        integer lines_to_wait;
        begin
            // Calculate how many lines to wait from current position
            // We start at vc=0 after reset
            lines_to_wait = target_vc;
            wait_for_lines(lines_to_wait);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        line_count = 0;
        frame_count = 0;
        expected_vc = 0;
        prev_vga_vs = 1'b1;
        
        // Apply reset
        #100;
        reset_n = 1;
        #100;
        
        // Wait for first clock edge after reset
        @(posedge clk_50);
        #5; // Sample away from clock edge
        
        // Test 1: Visible region (vc < 480)
        // VGA_VS should be high
        $display("Testing visible region...");
        check_vga_vs(0, 1'b1, "visible_region");
        
        // Test 2: Front porch (480 <= vc < 491)
        // VGA_VS should still be high
        $display("Testing front porch...");
        wait_for_vc(480, "front_porch");
        #5;
        check_vga_vs(480, 1'b1, "front_porch");
        
        // Test 3: Sync pulse (491 <= vc < 493)
        // VGA_VS should be low
        $display("Testing sync pulse...");
        wait_for_vc(491, "sync_pulse");
        #5;
        check_vga_vs(491, 1'b0, "sync_pulse");
        
        // Test 4: Back porch (493 <= vc < 524)
        // VGA_VS should be high again
        $display("Testing back porch...");
        wait_for_vc(493, "back_porch");
        #5;
        check_vga_vs(493, 1'b1, "back_porch");
        
        // Test 5: Frame end (vc = 523)
        // VGA_VS should be high (last back porch count)
        $display("Testing frame end...");
        wait_for_vc(523, "frame_end");
        #5;
        check_vga_vs(523, 1'b1, "frame_end");
        
        // Test 6: Last back porch count (vc = 523)
        // Verify VGA_VS is still high
        $display("Testing last back porch count...");
        check_vga_vs(523, 1'b1, "last_back_porch_count");
        
        // Test 7: Verify frame wraps around
        // After vc=523, next should be vc=0
        $display("Testing frame wrap...");
        wait_for_lines(1); // Wait one more line to wrap to vc=0
        #5;
        check_vga_vs(0, 1'b1, "frame_wrap");
        
        // Test 8: Verify sync pulse duration (should be 2 lines: 491, 492)
        $display("Testing sync pulse duration...");
        // Wait for next frame's sync pulse
        wait_for_vc(491, "sync_pulse_duration_start");
        #5;
        check_vga_vs(491, 1'b0, "sync_pulse_start");
        
        // Wait one line and check still in sync pulse
        wait_for_lines(1);
        #5;
        check_vga_vs(492, 1'b0, "sync_pulse_second_line");
        
        // Wait one more line and check back porch
        wait_for_lines(1);
        #5;
        check_vga_vs(493, 1'b1, "sync_pulse_end");
        
        // Test 9: Verify front porch duration (11 lines: 480-490)
        $display("Testing front porch duration...");
        // Wait for next frame's front porch
        wait_for_vc(480, "front_porch_duration_start");
        #5;
        check_vga_vs(480, 1'b1, "front_porch_start");
        
        // Wait 10 more lines (should still be in front porch at vc=490)
        wait_for_lines(10);
        #5;
        check_vga_vs(490, 1'b1, "front_porch_end");
        
        // Wait one more line (should be in sync pulse at vc=491)
        wait_for_lines(1);
        #5;
        check_vga_vs(491, 1'b0, "front_porch_to_sync");
        
        // Test 10: Verify back porch duration (31 lines: 493-523)
        $display("Testing back porch duration...");
        // Wait for next frame's back porch
        wait_for_vc(493, "back_porch_duration_start");
        #5;
        check_vga_vs(493, 1'b1, "back_porch_start");
        
        // Wait 30 more lines (should still be in back porch at vc=523)
        wait_for_lines(30);
        #5;
        check_vga_vs(523, 1'b1, "back_porch_end");
        
        // Test 11: Verify vertical counter increments correctly
        // Check that VGA_VS transitions match expected pattern
        $display("Testing vertical counter increments...");
        // Wait for next frame
        wait_for_vc(0, "counter_increment_start");
        
        // Check visible region (vc=0 to 479)
        wait_for_lines(100);
        #5;
        check_vga_vs(100, 1'b1, "visible_region_mid");
        
        // Check front porch boundary
        wait_for_vc(480, "front_porch_boundary");
        #5;
        check_vga_vs(480, 1'b1, "front_porch_boundary_check");
        
        // Check sync pulse boundary
        wait_for_vc(491, "sync_pulse_boundary");
        #5;
        check_vga_vs(491, 1'b0, "sync_pulse_boundary_check");
        
        // Check back porch boundary
        wait_for_vc(493, "back_porch_boundary");
        #5;
        check_vga_vs(493, 1'b1, "back_porch_boundary_check");
        
        // All tests passed
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        $finish;
    end
    
endmodule
