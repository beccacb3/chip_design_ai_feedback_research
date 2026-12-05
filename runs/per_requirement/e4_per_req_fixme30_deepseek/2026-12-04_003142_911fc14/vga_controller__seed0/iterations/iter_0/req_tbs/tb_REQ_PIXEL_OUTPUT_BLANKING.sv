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
    
    // Testbench control signals
    integer error_count;
    integer hc_visible_end;
    integer vc_visible_end;
    integer hc_total;
    integer vc_total;
    integer hc_sync_start;
    integer hc_sync_end;
    integer vc_sync_start;
    integer vc_sync_end;
    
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
        input [31:0] cycle;
        begin
            if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs not zero during blanking at cycle %0d: R=%0h G=%0h B=%0h", 
                       cycle, VGA_R, VGA_G, VGA_B);
            end
        end
    endtask
    
    // Task to check RGB outputs during visible region
    task check_visible_rgb;
        input [31:0] cycle;
        begin
            // During visible region, outputs should not all be zero (test pattern)
            if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] All RGB outputs zero during visible region at cycle %0d", cycle);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 9'h000;
        pixel = 3'b000;
        read_data = 3'b000;
        error_count = 0;
        
        // Define VGA timing parameters (640x480 @ 60Hz)
        hc_total = 800;      // Total horizontal cycles
        vc_total = 525;      // Total vertical lines
        hc_visible_end = 640; // End of visible horizontal region
        vc_visible_end = 480; // End of visible vertical region
        hc_sync_start = 656;  // Horizontal sync start
        hc_sync_end = 752;    // Horizontal sync end
        vc_sync_start = 490;  // Vertical sync start
        vc_sync_end = 492;    // Vertical sync end
        
        // Reset sequence
        #20;
        reset_n = 1;
        #20;
        
        // Wait for first frame to complete and start of second frame
        // This ensures we're in a known state
        wait_for_frame_start();
        
        // Test 1: Blanking period - horizontal blanking (after visible region)
        $display("Testing horizontal blanking period...");
        test_horizontal_blanking();
        
        // Test 2: Blanking period - vertical blanking
        $display("Testing vertical blanking period...");
        test_vertical_blanking();
        
        // Test 3: Visible region - check that pattern is not all zeros
        $display("Testing visible region pattern...");
        test_visible_pattern();
        
        // Test 4: Blanking during sync pulses
        $display("Testing sync pulse blanking...");
        test_sync_blanking();
        
        // All tests passed
        $display("PASS: [REQ_PIXEL_OUTPUT_BLANKING]");
        $finish;
    end
    
    // Task to wait for start of a new frame
    task wait_for_frame_start;
        begin
            // Wait for vertical sync to go high (end of sync pulse)
            @(posedge VGA_VS);
            // Wait for a few lines to ensure we're in a stable state
            repeat(10) @(posedge clk_50);
        end
    endtask
    
    // Task to test horizontal blanking
    task test_horizontal_blanking;
        integer cycle_count;
        integer hc_pos;
        begin
            // Wait for start of visible region
            wait_for_visible_start();
            
            // Sample during horizontal blanking (after visible region, before sync)
            // We need to track position using read_addr or timing
            cycle_count = 0;
            while (cycle_count < 200) begin
                @(posedge clk_50);
                cycle_count++;
                
                // Check if we're in horizontal blanking (after visible, before sync)
                // Use read_addr to determine position - when read_addr wraps, we're in blanking
                if (read_addr > 640) begin
                    check_blanking_rgb(cycle_count);
                end
            end
        end
    endtask
    
    // Task to test vertical blanking
    task test_vertical_blanking;
        integer cycle_count;
        integer line_count;
        begin
            // Wait for vertical blanking period
            // This occurs after 480 visible lines
            line_count = 0;
            cycle_count = 0;
            
            // Wait for vertical sync to go low (start of blanking)
            @(negedge VGA_VS);
            
            // Sample during vertical blanking
            while (cycle_count < 100) begin
                @(posedge clk_50);
                cycle_count++;
                check_blanking_rgb(cycle_count);
            end
        end
    endtask
    
    // Task to test visible region pattern
    task test_visible_pattern;
        integer cycle_count;
        begin
            // Wait for visible region start
            wait_for_visible_start();
            
            // Sample during visible region
            cycle_count = 0;
            while (cycle_count < 100) begin
                @(posedge clk_50);
                cycle_count++;
                
                // Check that we're in visible region (read_addr < 640)
                if (read_addr < 640) begin
                    check_visible_rgb(cycle_count);
                end
            end
        end
    endtask
    
    // Task to test blanking during sync pulses
    task test_sync_blanking;
        integer cycle_count;
        begin
            // Wait for horizontal sync pulse
            @(negedge VGA_HS);
            
            // Sample during sync pulse
            cycle_count = 0;
            while (cycle_count < 20) begin
                @(posedge clk_50);
                cycle_count++;
                check_blanking_rgb(cycle_count);
            end
            
            // Wait for vertical sync pulse
            @(negedge VGA_VS);
            
            // Sample during vertical sync
            cycle_count = 0;
            while (cycle_count < 20) begin
                @(posedge clk_50);
                cycle_count++;
                check_blanking_rgb(cycle_count);
            end
        end
    endtask
    
    // Task to wait for visible region start
    task wait_for_visible_start;
        begin
            // Wait for read_addr to be 0 (start of visible region)
            wait (read_addr == 0);
            @(posedge clk_50);
        end
    endtask
    
    // Monitor for unexpected blanking violations
    always @(posedge clk_50) begin
        if (reset_n) begin
            // Check if we're in blanking period (read_addr > 640 or vertical blanking)
            // This is a continuous monitor
            if (read_addr > 640) begin
                // Horizontal blanking check
                if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs not zero during horizontal blanking at time %0t", $time);
                end
            end
        end
    end
    
    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Test timeout - simulation did not complete");
    end

endmodule
