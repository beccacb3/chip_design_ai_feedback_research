`timescale 1ns/1ps

module tb_REQ_PIXEL_OUTPUT_BLANKING;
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
    integer error_count = 0;
    integer hc, vc;
    integer frame_count;
    
    // DUT instantiation
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .SW(SW),
        .pixel(pixel),
        .read_data(read_data),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );
    
    // Clock generation: 50MHz => 20ns period
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50;
    
    // Task to check RGB outputs during blanking
    task check_blanking_rgb;
        input [31:0] line_num;
        input [31:0] pixel_pos;
        begin
            if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB not zero during blanking at line %0d, pixel %0d (R=%h G=%h B=%h)", 
                       line_num, pixel_pos, VGA_R, VGA_G, VGA_B);
            end
        end
    endtask
    
    // Task to check RGB outputs during visible region
    task check_visible_rgb;
        input [31:0] line_num;
        input [31:0] pixel_pos;
        begin
            // During visible region, RGB should not be all zero (test pattern)
            if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB all zero during visible region at line %0d, pixel %0d", 
                       line_num, pixel_pos);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'h000;
        pixel = 3'b000;
        read_data = 3'b000;
        
        // Apply reset
        #30;
        reset_n = 1;
        #20;
        
        // Wait for a few clock cycles to let DUT stabilize
        #100;
        
        // Test 1: Blanking period - horizontal blanking (after visible region)
        // Run for multiple frames to cover different blanking periods
        for (frame_count = 0; frame_count < 3; frame_count = frame_count + 1) begin
            // Wait for start of frame (VGA_VS low indicates start of sync)
            wait (VGA_VS == 0);
            wait (VGA_VS == 1);
            
            // Check horizontal blanking periods
            // The visible region is typically 640 pixels, total line is 800 pixels
            // Horizontal blanking includes front porch, sync, and back porch
            for (hc = 0; hc < 800; hc = hc + 1) begin
                @(posedge clk_50);
                #1; // Sample after clock edge
                
                // Check if we're in blanking period (not visible)
                // Visible region is typically hc < 640
                if (hc >= 640) begin
                    check_blanking_rgb(0, hc);
                end
            end
            
            // Check vertical blanking periods
            // Vertical visible region is typically 480 lines, total is 525
            for (vc = 0; vc < 525; vc = vc + 1) begin
                // Wait for one full horizontal line
                repeat(800) @(posedge clk_50);
                #1;
                
                // Check vertical blanking (vc >= 480)
                if (vc >= 480) begin
                    check_blanking_rgb(vc, 0);
                end
            end
        end
        
        // Test 2: Visible region - outside pattern
        // Check that during visible region, RGB is not all zero
        // This verifies that blanking only occurs outside visible region
        
        // Reset and restart
        reset_n = 0;
        #30;
        reset_n = 1;
        #20;
        
        // Wait for start of frame
        wait (VGA_VS == 0);
        wait (VGA_VS == 1);
        
        // Check visible region pixels
        for (vc = 0; vc < 480; vc = vc + 1) begin
            for (hc = 0; hc < 640; hc = hc + 1) begin
                @(posedge clk_50);
                #1;
                
                // During visible region, RGB should not be all zero
                if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB all zero during visible region at line %0d, pixel %0d", 
                           vc, hc);
                end
            end
            // Skip remaining horizontal blanking for this line
            repeat(160) @(posedge clk_50);
        end
        
        // Test 3: Edge cases - check blanking at boundaries
        // Check pixel 639 (last visible pixel) vs pixel 640 (first blanking pixel)
        reset_n = 0;
        #30;
        reset_n = 1;
        #20;
        
        wait (VGA_VS == 0);
        wait (VGA_VS == 1);
        
        // Check boundary between visible and blanking
        for (hc = 0; hc < 2; hc = hc + 1) begin
            @(posedge clk_50);
            #1;
        end
        
        // Check pixel 638 (should be visible)
        repeat(638) @(posedge clk_50);
        #1;
        if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB all zero at pixel 638 (should be visible)");
        end
        
        // Check pixel 639 (should be visible)
        @(posedge clk_50);
        #1;
        if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB all zero at pixel 639 (should be visible)");
        end
        
        // Check pixel 640 (should be blanked)
        @(posedge clk_50);
        #1;
        check_blanking_rgb(0, 640);
        
        // Check pixel 641 (should be blanked)
        @(posedge clk_50);
        #1;
        check_blanking_rgb(0, 641);
        
        // Test 4: Vertical blanking boundary
        // Check line 479 (last visible line) vs line 480 (first blanking line)
        reset_n = 0;
        #30;
        reset_n = 1;
        #20;
        
        wait (VGA_VS == 0);
        wait (VGA_VS == 1);
        
        // Skip to line 479
        repeat(479 * 800) @(posedge clk_50);
        
        // Check line 479, pixel 0 (should be visible)
        #1;
        if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB all zero at line 479, pixel 0 (should be visible)");
        end
        
        // Skip to line 480
        repeat(800) @(posedge clk_50);
        #1;
        
        // Check line 480, pixel 0 (should be blanked)
        check_blanking_rgb(480, 0);
        
        // Test 5: Check during horizontal sync pulse
        // The sync pulse typically occurs around pixel 656-751
        reset_n = 0;
        #30;
        reset_n = 1;
        #20;
        
        wait (VGA_VS == 0);
        wait (VGA_VS == 1);
        
        // Skip to sync pulse area
        repeat(656) @(posedge clk_50);
        #1;
        
        // Check during sync pulse (should be blanked)
        check_blanking_rgb(0, 656);
        
        // Check during back porch
        repeat(100) @(posedge clk_50);
        #1;
        check_blanking_rgb(0, 756);
        
        // All tests passed
        $display("PASS: [REQ_PIXEL_OUTPUT_BLANKING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Testbench timeout");
    end

endmodule
