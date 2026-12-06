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
logic clk_25;
int hc_count, vc_count;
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
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        @(negedge clk_50);
        @(posedge clk_50);
        @(negedge clk_50);
        
        // Check outputs after reset
        if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0) begin
            $fatal(1, "FAIL: RGB outputs not zero after reset");
        end
        if (VGA_HS !== 1'b0 || VGA_VS !== 1'b0) begin
            $fatal(1, "FAIL: Sync signals not zero after reset");
        end
        if (read_addr !== 11'b0) begin
            $fatal(1, "FAIL: read_addr not zero after reset");
        end
        if (LEDR !== 10'b0) begin
            $fatal(1, "FAIL: LEDR not zero after reset");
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
        @(negedge clk_50);
        @(posedge clk_50);
        @(negedge clk_50);
        
        if (LEDR[8:0] !== SW) begin
            $fatal(1, "FAIL: LEDR[8:0] does not match SW");
        end
        if (LEDR[9] !== reset_n) begin
            $fatal(1, "FAIL: LEDR[9] does not match reset_n");
        end
        
        // Test with different SW value
        SW = 9'b010101010;
        @(negedge clk_50);
        @(posedge clk_50);
        @(negedge clk_50);
        
        if (LEDR[8:0] !== SW) begin
            $fatal(1, "FAIL: LEDR[8:0] does not match SW (second test)");
        end
        if (LEDR[9] !== reset_n) begin
            $fatal(1, "FAIL: LEDR[9] does not match reset_n (second test)");
        end
        $display("LEDR check passed");
    end
endtask

// Task to check clock division
task check_clock_division;
    begin
        int clk_25_count;
        int clk_50_count;
        
        reset_n = 1;
        SW = 9'b0;
        clk_25_count = 0;
        clk_50_count = 0;
        
        // Count clock edges for 1000ns
        fork
            begin
                // Monitor clk_25 edges
                forever @(posedge dut.clk_25) begin
                    clk_25_count++;
                    if (clk_25_count > 50) disable check_clock_division;
                end
            end
            begin
                // Monitor clk_50 edges
                forever @(posedge clk_50) begin
                    clk_50_count++;
                    if (clk_50_count > 100) disable check_clock_division;
                end
            end
        join_any
        
        // Check ratio (should be approximately 2:1)
        if (clk_50_count != 2 * clk_25_count) begin
            $fatal(1, "FAIL: Clock division ratio incorrect. clk_50=%0d, clk_25=%0d", clk_50_count, clk_25_count);
        end
        $display("Clock division check passed");
    end
endtask

// Task to check horizontal timing
task check_horizontal_timing;
    begin
        int hc_max;
        int hsync_start, hsync_end;
        int visible_start, visible_end;
        
        reset_n = 1;
        SW = 9'b0;
        
        // Wait for reset release
        @(negedge clk_50);
        reset_n = 1;
        @(posedge clk_50);
        @(negedge clk_50);
        
        // Monitor horizontal counter
        hc_max = 0;
        hsync_start = -1;
        hsync_end = -1;
        visible_start = -1;
        visible_end = -1;
        
        // Sample for one full horizontal cycle
        for (int i = 0; i < 2000; i++) begin
            @(posedge clk_25);
            if (dut.hc > hc_max) hc_max = dut.hc;
            
            // Track HS pulse
            if (dut.VGA_HS == 1'b0 && hsync_start == -1) begin
                hsync_start = dut.hc;
            end
            if (dut.VGA_HS == 1'b1 && hsync_start != -1 && hsync_end == -1) begin
                hsync_end = dut.hc;
            end
            
            // Track visible region
            if (dut.vidon == 1'b1 && visible_start == -1) begin
                visible_start = dut.hc;
            end
            if (dut.vidon == 1'b0 && visible_start != -1 && visible_end == -1) begin
                visible_end = dut.hc;
            end
        end
        
        // Check horizontal counter range (typical VGA: 0-799)
        if (hc_max < 700 || hc_max > 900) begin
            $fatal(1, "FAIL: Horizontal counter max value %0d out of expected range", hc_max);
        end
        
        // Check HS pulse exists
        if (hsync_start == -1 || hsync_end == -1) begin
            $fatal(1, "FAIL: Horizontal sync pulse not detected");
        end
        
        // Check visible region exists
        if (visible_start == -1 || visible_end == -1) begin
            $fatal(1, "FAIL: Visible region not detected");
        end
        
        $display("Horizontal timing check passed. hc_max=%0d", hc_max);
    end
endtask

// Task to check vertical timing
task check_vertical_timing;
    begin
        int vc_max;
        int vsync_start, vsync_end;
        int visible_start, visible_end;
        
        reset_n = 1;
        SW = 9'b0;
        
        // Wait for reset release
        @(negedge clk_50);
        reset_n = 1;
        @(posedge clk_50);
        @(negedge clk_50);
        
        // Monitor vertical counter
        vc_max = 0;
        vsync_start = -1;
        vsync_end = -1;
        visible_start = -1;
        visible_end = -1;
        
        // Sample for multiple frames
        for (int i = 0; i < 100000; i++) begin
            @(posedge clk_25);
            if (dut.vc > vc_max) vc_max = dut.vc;
            
            // Track VS pulse
            if (dut.VGA_VS == 1'b0 && vsync_start == -1) begin
                vsync_start = dut.vc;
            end
            if (dut.VGA_VS == 1'b1 && vsync_start != -1 && vsync_end == -1) begin
                vsync_end = dut.vc;
            end
            
            // Track visible region
            if (dut.vidon == 1'b1 && visible_start == -1) begin
                visible_start = dut.vc;
            end
            if (dut.vidon == 1'b0 && visible_start != -1 && visible_end == -1) begin
                visible_end = dut.vc;
            end
        end
        
        // Check vertical counter range (typical VGA: 0-524)
        if (vc_max < 400 || vc_max > 600) begin
            $fatal(1, "FAIL: Vertical counter max value %0d out of expected range", vc_max);
        end
        
        // Check VS pulse exists
        if (vsync_start == -1 || vsync_end == -1) begin
            $fatal(1, "FAIL: Vertical sync pulse not detected");
        end
        
        // Check visible region exists
        if (visible_start == -1 || visible_end == -1) begin
            $fatal(1, "FAIL: Vertical visible region not detected");
        end
        
        $display("Vertical timing check passed. vc_max=%0d", vc_max);
    end
endtask

// Task to check pixel data output
task check_pixel_data;
    begin
        int visible_pixels;
        int non_visible_pixels;
        
        reset_n = 1;
        SW = 9'b0;
        pixel = 3'b101;
        read_data = 3'b110;
        
        // Wait for reset release
        @(negedge clk_50);
        reset_n = 1;
        @(posedge clk_50);
        @(negedge clk_50);
        
        visible_pixels = 0;
        non_visible_pixels = 0;
        
        // Sample for one frame
        for (int i = 0; i < 20000; i++) begin
            @(posedge clk_25);
            if (dut.vidon) begin
                visible_pixels++;
                // Check that RGB outputs are driven when visible
                if (VGA_R === 4'bz || VGA_G === 4'bz || VGA_B === 4'bz) begin
                    $fatal(1, "FAIL: RGB outputs high-impedance in visible region");
                end
            end else begin
                non_visible_pixels++;
                // Check that RGB outputs are zero in non-visible region
                if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0) begin
                    $fatal(1, "FAIL: RGB outputs not zero in non-visible region");
                end
            end
        end
        
        if (visible_pixels == 0) begin
            $fatal(1, "FAIL: No visible pixels detected");
        end
        if (non_visible_pixels == 0) begin
            $fatal(1, "FAIL: No non-visible pixels detected");
        end
        
        $display("Pixel data check passed. Visible=%0d, Non-visible=%0d", visible_pixels, non_visible_pixels);
    end
endtask

// Task to check read_addr calculation
task check_read_addr;
    begin
        int addr_count;
        int max_addr;
        
        reset_n = 1;
        SW = 9'b0;
        
        // Wait for reset release
        @(negedge clk_50);
        reset_n = 1;
        @(posedge clk_50);
        @(negedge clk_50);
        
        addr_count = 0;
        max_addr = 0;
        
        // Sample read_addr for one frame
        for (int i = 0; i < 20000; i++) begin
            @(posedge clk_25);
            if (dut.vidon) begin
                addr_count++;
                if (read_addr > max_addr) max_addr = read_addr;
            end
        end
        
        if (addr_count == 0) begin
            $fatal(1, "FAIL: No read_addr updates in visible region");
        end
        
        // Check that read_addr is within expected range for VGA (640x480)
        if (max_addr > 640*480) begin
            $fatal(1, "FAIL: read_addr max value %0d exceeds expected range", max_addr);
        end
        
        $display("Read address check passed. Max addr=%0d", max_addr);
    end
endtask

// Task to check vid_data generation
task check_vid_data;
    begin
        int color_changes;
        int last_color;
        
        reset_n = 1;
        SW = 9'b0;
        
        // Wait for reset release
        @(negedge clk_50);
        reset_n = 1;
        @(posedge clk_50);
        @(negedge clk_50);
        
        color_changes = 0;
        last_color = -1;
        
        // Sample vid_data for one frame
        for (int i = 0; i < 20000; i++) begin
            @(posedge clk_25);
            if (dut.vidon) begin
                if (last_color != -1 && dut.vid_data != last_color) begin
                    color_changes++;
                end
                last_color = dut.vid_data;
            end
        end
        
        // Check that vid_data changes at least once (test pattern)
        if (color_changes == 0) begin
            $fatal(1, "FAIL: vid_data does not change (no test pattern)");
        end
        
        $display("Vid_data check passed. Color changes=%0d", color_changes);
    end
endtask

// Task to check vsenable functionality
task check_vsenable;
    begin
        int vc_increments;
        int last_vc;
        
        reset_n = 1;
        SW = 9'b0;
        
        // Wait for reset release
        @(negedge clk_50);
        reset_n = 1;
        @(posedge clk_50);
        @(negedge clk_50);
        
        vc_increments = 0;
        last_vc = -1;
        
        // Monitor vc changes
        for (int i = 0; i < 50000; i++) begin
            @(posedge clk_25);
            if (last_vc != -1 && dut.vc != last_vc) begin
                vc_increments++;
                // Check that vc only increments by 1
                if (dut.vc != (last_vc + 1) && dut.vc != 0) begin
                    $fatal(1, "FAIL: vc jumped from %0d to %0d", last_vc, dut.vc);
                end
            end
            last_vc = dut.vc;
        end
        
        if (vc_increments == 0) begin
            $fatal(1, "FAIL: vc never increments");
        end
        
        $display("Vsenable check passed. vc increments=%0d", vc_increments);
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
