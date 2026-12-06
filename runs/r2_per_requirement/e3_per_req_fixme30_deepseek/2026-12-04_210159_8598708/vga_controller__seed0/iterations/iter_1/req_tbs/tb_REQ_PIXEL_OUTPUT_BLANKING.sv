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
    integer cycle_count;
    integer check_count;
    reg [10:0] last_read_addr;
    reg [10:0] current_read_addr;
    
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
        input [31:0] cycle_num;
        begin
            if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB not zero during blanking at cycle %0d (R=%h G=%h B=%h)", 
                       cycle_num, VGA_R, VGA_G, VGA_B);
            end
        end
    endtask
    
    // Task to check RGB outputs during visible region
    task check_visible_rgb;
        input [31:0] cycle_num;
        begin
            // During visible region, RGB should not be all zero (test pattern)
            if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB all zero during visible region at cycle %0d", 
                       cycle_num);
            end
        end
    endtask
    
    // Task to determine if current position is in visible region
    // Based on read_addr and sync signals
    task check_current_position;
        input [31:0] cycle_num;
        begin
            // Determine if we're in visible region based on sync signals
            // VGA_HS low indicates horizontal sync pulse (blanking)
            // VGA_VS low indicates vertical sync pulse (blanking)
            // Also check if read_addr is within visible range (0 to 307199 for 640x480)
            if (VGA_HS == 0 || VGA_VS == 0) begin
                // In sync pulse - definitely blanking
                check_blanking_rgb(cycle_num);
            end
            else if (read_addr < 307200) begin
                // In visible region (assuming 640x480 visible area)
                check_visible_rgb(cycle_num);
            end
            else begin
                // In blanking period (front porch, back porch)
                check_blanking_rgb(cycle_num);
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
        check_count = 0;
        
        // Apply reset
        #30;
        reset_n = 1;
        #20;
        
        // Test 1: Run for multiple frames and check RGB outputs
        // Sample at various points throughout the frame
        for (cycle_count = 0; cycle_count < 200000; cycle_count = cycle_count + 1) begin
            @(posedge clk_50);
            #1; // Sample after clock edge
            
            // Store current read_addr for analysis
            current_read_addr = read_addr;
            
            // Check RGB outputs based on position
            check_current_position(cycle_count);
            check_count = check_count + 1;
            
            // Sample at different points in the cycle
            // Check every 100th cycle for efficiency
            if (cycle_count % 100 == 0) begin
                // Additional checks at specific positions
                if (VGA_HS == 0 || VGA_VS == 0) begin
                    check_blanking_rgb(cycle_count);
                end
            end
        end
        
        // Test 2: Specific blanking period checks
        // Reset and restart
        reset_n = 0;
        #30;
        reset_n = 1;
        #20;
        
        // Check during horizontal sync pulse
        // Wait for VGA_HS to go low (sync pulse)
        wait (VGA_HS == 0);
        #1;
        check_blanking_rgb(cycle_count);
        
        // Check during horizontal sync pulse
        @(posedge clk_50);
        #1;
        check_blanking_rgb(cycle_count);
        
        // Wait for VGA_HS to go high
        wait (VGA_HS == 1);
        #1;
        
        // Check during back porch (should still be blanking)
        // Sample a few cycles after sync pulse
        repeat(10) @(posedge clk_50);
        #1;
        if (read_addr >= 307200) begin
            check_blanking_rgb(cycle_count);
        end
        
        // Test 3: Vertical blanking checks
        // Wait for VGA_VS to go low (vertical sync)
        wait (VGA_VS == 0);
        #1;
        check_blanking_rgb(cycle_count);
        
        // Check during vertical sync
        @(posedge clk_50);
        #1;
        check_blanking_rgb(cycle_count);
        
        // Wait for VGA_VS to go high
        wait (VGA_VS == 1);
        #1;
        
        // Check during vertical back porch
        repeat(10) @(posedge clk_50);
        #1;
        if (read_addr >= 307200) begin
            check_blanking_rgb(cycle_count);
        end
        
        // Test 4: Boundary checks
        // Check transition from visible to blanking
        // Monitor read_addr to detect boundary
        reset_n = 0;
        #30;
        reset_n = 1;
        #20;
        
        // Wait for start of frame
        wait (VGA_VS == 1);
        wait (VGA_HS == 1);
        
        // Track read_addr to find visible/blanking boundary
        last_read_addr = 0;
        for (cycle_count = 0; cycle_count < 10000; cycle_count = cycle_count + 1) begin
            @(posedge clk_50);
            #1;
            
            current_read_addr = read_addr;
            
            // Check if we crossed from visible to blanking
            if (last_read_addr < 307200 && current_read_addr >= 307200) begin
                // Just entered blanking - check RGB is zero
                check_blanking_rgb(cycle_count);
            end
            // Check if we crossed from blanking to visible
            else if (last_read_addr >= 307200 && current_read_addr < 307200) begin
                // Just entered visible - check RGB is not all zero
                check_visible_rgb(cycle_count);
            end
            
            last_read_addr = current_read_addr;
        end
        
        // Test 5: Extended blanking period verification
        // Run for multiple frames and verify blanking during all non-visible periods
        reset_n = 0;
        #30;
        reset_n = 1;
        #20;
        
        // Run for 3 full frames
        for (cycle_count = 0; cycle_count < 3 * 800 * 525; cycle_count = cycle_count + 1) begin
            @(posedge clk_50);
            #1;
            
            // Check based on read_addr and sync signals
            if (VGA_HS == 0 || VGA_VS == 0) begin
                check_blanking_rgb(cycle_count);
            end
            else if (read_addr < 307200) begin
                check_visible_rgb(cycle_count);
            end
            else begin
                check_blanking_rgb(cycle_count);
            end
        end
        
        // All tests passed
        $display("PASS: [REQ_PIXEL_OUTPUT_BLANKING]");
        $finish;
    end
    
    // Timeout watchdog - extended to allow for full frame verification
    initial begin
        #5000000;
        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Testbench timeout");
    end

endmodule
