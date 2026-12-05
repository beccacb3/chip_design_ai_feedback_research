`timescale 1ns/1ps

module tb_vga_controller;

// DUT signals
logic reset_n;
logic clk_50;
logic [8:0] SW;
logic [2:0] pixel;
logic [2:0] read_data;
logic [3:0] VGA_R;
logic [3:0] VGA_G;
logic [3:0] VGA_B;
logic [9:0] LEDR;
logic VGA_VS;
logic VGA_HS;
logic [10:0] read_addr;

// Testbench control
int errors;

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

// Clock generation (50 MHz)
initial begin
    clk_50 = 0;
    forever #10 clk_50 = ~clk_50; // 20ns period = 50MHz
end

// Task to check reset behavior
task check_reset;
    begin
        // Apply reset and check outputs while reset is asserted
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Wait for reset to take effect
        repeat (10) @(negedge clk_50);
        
        // Check read_addr is zeroed by reset
        if (read_addr !== 11'b0) begin
            $fatal(1, "FAIL: read_addr not zero during reset");
        end
        if (LEDR !== 10'b0) begin
            $fatal(1, "FAIL: LEDR not zero during reset");
        end
        
        // Release reset and verify outputs start
        @(negedge clk_50);
        reset_n = 1;
        repeat (5) @(negedge clk_50);
        
        // Verify read_addr eventually changes (counters running)
        repeat (10) @(negedge clk_50);
        if (read_addr === 11'b0) begin
            // Check that read_addr eventually becomes non-zero
            repeat (100) @(negedge clk_50);
            if (read_addr === 11'b0) begin
                $fatal(1, "FAIL: read_addr not incrementing after reset");
            end
        end
        
        $display("Reset check passed");
    end
endtask

// Task to check LEDR functionality
task check_ledr;
    begin
        // Test LEDR reflects SW and reset_n
        reset_n = 1;
        SW = 9'b101010101;
        repeat (5) @(negedge clk_50);
        
        if (LEDR[8:0] !== SW) begin
            $fatal(1, "FAIL: LEDR[8:0] does not match SW");
        end
        if (LEDR[9] !== reset_n) begin
            $fatal(1, "FAIL: LEDR[9] does not match reset_n");
        end
        
        // Test with different SW value
        SW = 9'b010101010;
        repeat (5) @(negedge clk_50);
        
        if (LEDR[8:0] !== SW) begin
            $fatal(1, "FAIL: LEDR[8:0] does not match SW (second test)");
        end
        if (LEDR[9] !== reset_n) begin
            $fatal(1, "FAIL: LEDR[9] does not match reset_n (second test)");
        end
        
        // Test with reset asserted
        reset_n = 0;
        repeat (5) @(negedge clk_50);
        
        if (LEDR[9] !== 1'b0) begin
            $fatal(1, "FAIL: LEDR[9] not zero when reset asserted");
        end
        
        reset_n = 1;
        $display("LEDR check passed");
    end
endtask

// Task to check clock division indirectly via HS period
task check_clock_division;
    begin
        int hsync_count;
        int clk_50_count;
        logic prev_hs;
        
        reset_n = 1;
        SW = 9'b0;
        hsync_count = 0;
        clk_50_count = 0;
        prev_hs = 1'b1;
        
        // Wait for reset release
        repeat (5) @(negedge clk_50);
        
        // Count HS pulses and clk_50 edges for a period
        fork
            begin
                // Count HS falling edges (sync pulses)
                forever begin
                    @(negedge VGA_HS);
                    hsync_count++;
                    if (hsync_count >= 2) disable check_clock_division;
                end
            end
            begin
                // Count clk_50 edges
                forever begin
                    @(posedge clk_50);
                    clk_50_count++;
                end
            end
        join
        
        // Check that HS period is approximately 800 clk_25 cycles = 1600 clk_50 cycles
        // We counted 2 HS periods, so clk_50_count should be ~3200
        if (clk_50_count < 3000 || clk_50_count > 3400) begin
            $fatal(1, "FAIL: Clock division incorrect. clk_50_count=%0d for 2 HS periods", clk_50_count);
        end
        
        $display("Clock division check passed. clk_50_count=%0d for 2 HS periods", clk_50_count);
    end
endtask

// Task to check horizontal timing
task check_horizontal_timing;
    begin
        int hsync_period;
        int hsync_low_count;
        int hsync_high_count;
        int total_count;
        logic prev_hs;
        
        reset_n = 1;
        SW = 9'b0;
        
        // Wait for reset release
        repeat (5) @(negedge clk_50);
        
        // Measure HS period and pulse width
        hsync_period = 0;
        hsync_low_count = 0;
        hsync_high_count = 0;
        total_count = 0;
        prev_hs = VGA_HS;
        
        // Measure one full HS period
        while (hsync_period == 0) begin
            @(posedge clk_50);
            total_count++;
            if (VGA_HS !== prev_hs) begin
                if (VGA_HS == 1'b0) begin
                    // Falling edge - start of sync pulse
                    hsync_low_count = 0;
                end else begin
                    // Rising edge - end of sync pulse
                    if (hsync_low_count > 0) begin
                        hsync_period = total_count;
                    end
                end
            end
            if (VGA_HS == 1'b0) begin
                hsync_low_count++;
            end
            prev_hs = VGA_HS;
            if (total_count > 5000) begin
                $fatal(1, "FAIL: HS period not detected");
            end
        end
        
        // Check HS period (should be 800 clk_25 cycles = 1600 clk_50 cycles)
        if (hsync_period < 1500 || hsync_period > 1700) begin
            $fatal(1, "FAIL: HS period %0d clk_50 cycles out of expected range (1500-1700)", hsync_period);
        end
        
        // Check HS pulse width (should be 96 clk_25 cycles = 192 clk_50 cycles)
        if (hsync_low_count < 180 || hsync_low_count > 200) begin
            $fatal(1, "FAIL: HS pulse width %0d clk_50 cycles out of expected range (180-200)", hsync_low_count);
        end
        
        $display("Horizontal timing check passed. HS period=%0d, pulse=%0d", hsync_period, hsync_low_count);
    end
endtask

// Task to check vertical timing
task check_vertical_timing;
    begin
        int vsync_period;
        int vsync_low_count;
        int total_count;
        logic prev_vs;
        
        reset_n = 1;
        SW = 9'b0;
        
        // Wait for reset release
        repeat (5) @(negedge clk_50);
        
        // Measure VS period and pulse width
        vsync_period = 0;
        vsync_low_count = 0;
        total_count = 0;
        prev_vs = VGA_VS;
        
        // Measure one full VS period
        while (vsync_period == 0) begin
            @(posedge clk_50);
            total_count++;
            if (VGA_VS !== prev_vs) begin
                if (VGA_VS == 1'b0) begin
                    // Falling edge - start of sync pulse
                    vsync_low_count = 0;
                end else begin
                    // Rising edge - end of sync pulse
                    if (vsync_low_count > 0) begin
                        vsync_period = total_count;
                    end
                end
            end
            if (VGA_VS == 1'b0) begin
                vsync_low_count++;
            end
            prev_vs = VGA_VS;
            if (total_count > 1000000) begin
                $fatal(1, "FAIL: VS period not detected");
            end
        end
        
        // Check VS period (should be 525 lines * 1600 clk_50 cycles = 840000)
        if (vsync_period < 800000 || vsync_period > 880000) begin
            $fatal(1, "FAIL: VS period %0d clk_50 cycles out of expected range (800000-880000)", vsync_period);
        end
        
        // Check VS pulse width (should be 2 lines * 1600 = 3200 clk_50 cycles)
        if (vsync_low_count < 3000 || vsync_low_count > 3400) begin
            $fatal(1, "FAIL: VS pulse width %0d clk_50 cycles out of expected range (3000-3400)", vsync_low_count);
        end
        
        $display("Vertical timing check passed. VS period=%0d, pulse=%0d", vsync_period, vsync_low_count);
    end
endtask

// Task to check pixel data output
task check_pixel_data;
    begin
        int visible_pixels;
        int non_visible_pixels;
        int non_visible_rgb_errors;
        int hsync_count;
        logic prev_hs;
        
        reset_n = 1;
        SW = 9'b0;
        pixel = 3'b101;
        read_data = 3'b110;
        
        // Wait for reset release
        repeat (5) @(negedge clk_50);
        
        visible_pixels = 0;
        non_visible_pixels = 0;
        non_visible_rgb_errors = 0;
        hsync_count = 0;
        prev_hs = VGA_HS;
        
        // Sample for one frame (until VS pulse detected)
        while (hsync_count < 525) begin
            @(posedge clk_50);
            if (VGA_HS !== prev_hs && VGA_HS == 1'b0) begin
                hsync_count++;
            end
            prev_hs = VGA_HS;
            
            // Determine if in visible region based on HS/VS state
            // Visible region: HS high (not in sync/back porch) and VS high
            if (VGA_HS == 1'b1 && VGA_VS == 1'b1) begin
                visible_pixels++;
                // Check that RGB outputs are driven when visible
                if (VGA_R === 4'bz || VGA_G === 4'bz || VGA_B === 4'bz) begin
                    $fatal(1, "FAIL: RGB outputs high-impedance in visible region");
                end
            end else begin
                non_visible_pixels++;
                // Check that RGB outputs are zero in non-visible region
                if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0) begin
                    non_visible_rgb_errors++;
                    if (non_visible_rgb_errors > 10) begin
                        $fatal(1, "FAIL: RGB outputs not zero in non-visible region (multiple errors)");
                    end
                end
            end
        end
        
        if (visible_pixels == 0) begin
            $fatal(1, "FAIL: No visible pixels detected");
        end
        if (non_visible_pixels == 0) begin
            $fatal(1, "FAIL: No non-visible pixels detected");
        end
        if (non_visible_rgb_errors > 0) begin
            $fatal(1, "FAIL: RGB outputs not zero in non-visible region (%0d errors)", non_visible_rgb_errors);
        end
        
        $display("Pixel data check passed. Visible=%0d, Non-visible=%0d", visible_pixels, non_visible_pixels);
    end
endtask

// Task to check read_addr calculation
task check_read_addr;
    begin
        int addr_count;
        int max_addr;
        int prev_addr;
        int addr_increments;
        int hsync_count;
        logic prev_hs;
        
        reset_n = 1;
        SW = 9'b0;
        
        // Wait for reset release
        repeat (5) @(negedge clk_50);
        
        addr_count = 0;
        max_addr = 0;
        prev_addr = -1;
        addr_increments = 0;
        hsync_count = 0;
        prev_hs = VGA_HS;
        
        // Sample read_addr for one frame
        while (hsync_count < 525) begin
            @(posedge clk_50);
            if (VGA_HS !== prev_hs && VGA_HS == 1'b0) begin
                hsync_count++;
            end
            prev_hs = VGA_HS;
            
            // Only check in visible region (HS high and VS high)
            if (VGA_HS == 1'b1 && VGA_VS == 1'b1) begin
                addr_count++;
                if (read_addr > max_addr) max_addr = read_addr;
                
                // Check address increments or stays same
                if (prev_addr != -1) begin
                    if (read_addr < prev_addr) begin
                        $fatal(1, "FAIL: read_addr decreased from %0d to %0d", prev_addr, read_addr);
                    end
                    if (read_addr > prev_addr) addr_increments++;
                end
                prev_addr = read_addr;
            end
        end
        
        if (addr_count == 0) begin
            $fatal(1, "FAIL: No read_addr updates in visible region");
        end
        if (addr_increments == 0) begin
            $fatal(1, "FAIL: read_addr never increments");
        end
        
        // Check that read_addr is within expected range for VGA (640x480)
        if (max_addr > 640*480) begin
            $fatal(1, "FAIL: read_addr max value %0d exceeds expected range", max_addr);
        end
        
        $display("Read address check passed. Max addr=%0d", max_addr);
    end
endtask

// Task to check vid_data generation indirectly via RGB outputs
task check_vid_data;
    begin
        int color_changes;
        int last_color;
        int color_values;
        int hsync_count;
        logic prev_hs;
        
        reset_n = 1;
        SW = 9'b0;
        
        // Wait for reset release
        repeat (5) @(negedge clk_50);
        
        color_changes = 0;
        last_color = -1;
        color_values = 0;
        hsync_count = 0;
        prev_hs = VGA_HS;
        
        // Sample RGB outputs for one frame
        while (hsync_count < 525) begin
            @(posedge clk_50);
            if (VGA_HS !== prev_hs && VGA_HS == 1'b0) begin
                hsync_count++;
            end
            prev_hs = VGA_HS;
            
            // Only check in visible region
            if (VGA_HS == 1'b1 && VGA_VS == 1'b1) begin
                // Combine RGB into a single color value
                if (last_color != -1 && {VGA_R, VGA_G, VGA_B} != last_color) begin
                    color_changes++;
                end
                last_color = {VGA_R, VGA_G, VGA_B};
                color_values++;
            end
        end
        
        // Check that color changes at least once (test pattern)
        if (color_changes == 0) begin
            $fatal(1, "FAIL: RGB color does not change (no test pattern)");
        end
        if (color_values == 0) begin
            $fatal(1, "FAIL: No color values sampled");
        end
        
        $display("Vid_data check passed. Color changes=%0d", color_changes);
    end
endtask

// Task to check vsenable functionality indirectly
task check_vsenable;
    begin
        int vc_increments;
        int last_vs_state;
        int hsync_count;
        logic prev_hs;
        
        reset_n = 1;
        SW = 9'b0;
        
        // Wait for reset release
        repeat (5) @(negedge clk_50);
        
        vc_increments = 0;
        last_vs_state = -1;
        hsync_count = 0;
        prev_hs = VGA_HS;
        
        // Monitor VS changes (indicates vc increments)
        while (hsync_count < 1000) begin
            @(posedge clk_50);
            if (VGA_HS !== prev_hs && VGA_HS == 1'b0) begin
                hsync_count++;
            end
            prev_hs = VGA_HS;
            
            if (last_vs_state != -1 && VGA_VS != last_vs_state) begin
                vc_increments++;
            end
            last_vs_state = VGA_VS;
        end
        
        if (vc_increments == 0) begin
            $fatal(1, "FAIL: VS never changes (vc not incrementing)");
        end
        
        $display("Vsenable check passed. VS changes=%0d", vc_increments);
    end
endtask

// Main test sequence
initial begin
    errors = 0;
    
    $display("Starting VGA controller testbench...");
    
    // Run all checks
    check_reset();
    check_ledr();
    check_clock_division();
    check_horizontal_timing();
    check_vertical_timing();
    check_pixel_data();
    check_read_addr();
    check_vid_data();
    check_vsenable();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #10000000; // 10ms timeout
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
