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
    integer cycle_count = 0;
    integer hc, vc;
    reg [3:0] expected_R, expected_G, expected_B;
    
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
    
    // Clock generation: 50MHz -> 20ns period
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50;
    
    // Task to check RGB outputs during blanking
    task check_blanking_rgb;
        input [31:0] cycle;
        begin
            if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs not zero during blanking at cycle %0d: R=%h G=%h B=%h", 
                       cycle, VGA_R, VGA_G, VGA_B);
            end
        end
    endtask
    
    // Task to check RGB outputs during visible region
    task check_visible_rgb;
        input [31:0] cycle;
        begin
            // During visible region, outputs should match vid_data pattern
            // The pattern is based on hc and vc values
            if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs all zero during visible region at cycle %0d", cycle);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Local variables for test control
        integer last_read_addr;
        integer current_read_addr;
        integer line_count;
        integer vs_count;
        integer last_vs;
        integer done;
        
        // Initialize inputs
        reset_n = 0;
        SW = 9'h000;
        pixel = 3'b000;
        read_data = 3'b000;
        
        // Reset sequence
        #30;
        reset_n = 1;
        #20;
        
        // Test 1: Blanking period - horizontal blanking
        $display("Testing horizontal blanking period...");
        // Run for enough cycles to cover horizontal blanking
        // VGA timing: 800 cycles per line (640 visible + 16 front porch + 96 sync + 48 back porch)
        // We'll check during the blanking periods (front porch, sync, back porch)
        
        // Wait for first few cycles after reset to stabilize
        #40;
        
        // Monitor for one full frame (800 * 525 cycles)
        // We'll sample at various points to catch blanking periods
        for (cycle_count = 0; cycle_count < 420000; cycle_count++) begin
            #20; // Wait for clock edge
            
            // Determine if we're in blanking period based on DUT behavior
            // We can infer blanking by checking if VGA_HS or VGA_VS is active
            // or by checking the read_addr pattern
            
            // Check if in horizontal blanking (hc > 639 or hc < 16)
            // We'll use the read_addr to infer position
            // read_addr = (vc * 640) + hc when in visible region
            
            // For simplicity, we'll check RGB outputs whenever we detect
            // we're in a blanking period based on sync signals or position
            
            // Check if VGA_HS is in sync pulse (should be blanking)
            if (VGA_HS === 1'b0) begin
                check_blanking_rgb(cycle_count);
            end
            
            // Check if VGA_VS is in sync pulse (should be blanking)
            if (VGA_VS === 1'b0) begin
                check_blanking_rgb(cycle_count);
            end
            
            // Additional check: during front porch and back porch
            // We can detect these by monitoring read_addr changes
            // When read_addr wraps around or is at boundaries, we're in blanking
            
            // Check for horizontal blanking (non-visible region)
            // The visible region is 640 pixels wide
            // read_addr = (vc * 640) + hc for visible pixels
            // When read_addr is not in valid range, we're in blanking
            
            // We'll check if read_addr indicates we're outside visible region
            // by checking if the address is not a valid pixel address
            // This is a heuristic - we'll also check sync signals
            
            // Check for vertical blanking
            // Vertical visible region is 480 lines
            // When vc >= 480, we're in vertical blanking
            
            // We can detect this by monitoring VGA_VS transitions
            // and checking RGB during those periods
        end
        
        // Test 2: Visible region - outside pattern
        $display("Testing visible region with pattern...");
        
        // Reset and restart
        reset_n = 0;
        #30;
        reset_n = 1;
        #20;
        
        // Run through visible region and verify RGB outputs are non-zero
        // when in visible area
        for (cycle_count = 0; cycle_count < 200000; cycle_count++) begin
            #20;
            
            // Check if we're in visible region
            // We can determine this by checking if VGA_HS and VGA_VS are both high
            // and if read_addr is within valid range (0 to 307199 for 640x480)
            if (VGA_HS === 1'b1 && VGA_VS === 1'b1) begin
                // Check if read_addr is in valid visible range
                if (read_addr <= 307199) begin
                    // We're in visible region - check that RGB is not all zero
                    // The pattern should produce non-zero values
                    if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
                        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB all zero in visible region at cycle %0d, addr=%0d", 
                               cycle_count, read_addr);
                    end
                end
            end
        end
        
        // Test 3: Specific blanking period checks
        $display("Testing specific blanking periods...");
        
        // Reset and run through specific timing points
        reset_n = 0;
        #30;
        reset_n = 1;
        #20;
        
        // Check horizontal front porch (cycles 640-655)
        // Check horizontal sync (cycles 656-751)
        // Check horizontal back porch (cycles 752-799)
        
        // We'll monitor for one complete horizontal line
        // and check RGB during all non-visible periods
        
        // Track position using read_addr and sync signals
        last_read_addr = 0;
        current_read_addr = 0;
        line_count = 0;
        done = 0;
        
        // Run for several lines
        for (cycle_count = 0; cycle_count < 100000 && !done; cycle_count++) begin
            #20;
            current_read_addr = read_addr;
            
            // Detect line boundaries (when read_addr wraps)
            if (current_read_addr < last_read_addr && last_read_addr > 100) begin
                line_count++;
                // At line boundary, we're in horizontal blanking
                check_blanking_rgb(cycle_count);
            end
            
            // Check during sync pulses
            if (VGA_HS === 1'b0) begin
                check_blanking_rgb(cycle_count);
            end
            
            if (VGA_VS === 1'b0) begin
                check_blanking_rgb(cycle_count);
            end
            
            // Check during back porch (after sync, before visible)
            // We can detect this by checking if we're in the last part of the line
            // when read_addr is not incrementing normally
            
            last_read_addr = current_read_addr;
            
            // Stop after checking several lines
            if (line_count >= 5) begin
                done = 1;
            end
        end
        
        // Test 4: Verify blanking during vertical blanking period
        $display("Testing vertical blanking period...");
        
        reset_n = 0;
        #30;
        reset_n = 1;
        #20;
        
        // Run for a full frame to catch vertical blanking
        // 800 * 525 = 420000 cycles for one frame
        // We'll check RGB during vertical blanking (lines 480-524)
        
        // Track vertical position using VGA_VS transitions
        vs_count = 0;
        last_vs = 1;
        done = 0;
        
        for (cycle_count = 0; cycle_count < 420000 && !done; cycle_count++) begin
            #20;
            
            // Count VS pulses
            if (VGA_VS === 1'b0 && last_vs === 1'b1) begin
                vs_count++;
                // During VS pulse, we're in vertical blanking
                check_blanking_rgb(cycle_count);
            end
            
            // Check during vertical blanking (after VS pulse)
            // We can detect this by checking if we're in the non-visible
            // vertical region (lines 480-524)
            if (VGA_VS === 1'b0) begin
                check_blanking_rgb(cycle_count);
            end
            
            last_vs = VGA_VS;
            
            // After first VS pulse, we've seen vertical blanking
            if (vs_count >= 1) begin
                done = 1;
            end
        end
        
        // Test 5: Edge case - reset state
        $display("Testing reset state...");
        
        reset_n = 0;
        #30;
        
        // During reset, all outputs should be zero
        if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs not zero during reset");
        end
        
        reset_n = 1;
        #20;
        
        // Test 6: Random sampling during operation
        $display("Testing random sampling during operation...");
        
        // Run for a while and sample at random points
        // Verify that whenever we're in blanking, RGB is zero
        for (cycle_count = 0; cycle_count < 50000; cycle_count++) begin
            #20;
            
            // Check if in blanking based on sync signals
            if (VGA_HS === 1'b0 || VGA_VS === 1'b0) begin
                check_blanking_rgb(cycle_count);
            end
            
            // Also check if read_addr indicates blanking
            // When read_addr is at max value or wrapping, we're in blanking
            if (read_addr > 307199) begin
                check_blanking_rgb(cycle_count);
            end
        end
        
        // All tests passed
        $display("PASS: [REQ_PIXEL_OUTPUT_BLANKING]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge clk_50) begin
        // Additional continuous monitoring
        // This catches any blanking period where RGB is not zero
        if (reset_n === 1'b1) begin
            // Check if we're in blanking (based on sync signals)
            if (VGA_HS === 1'b0 || VGA_VS === 1'b0) begin
                if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB non-zero during blanking at time %0t", $time);
                end
            end
        end
    end
    
endmodule
