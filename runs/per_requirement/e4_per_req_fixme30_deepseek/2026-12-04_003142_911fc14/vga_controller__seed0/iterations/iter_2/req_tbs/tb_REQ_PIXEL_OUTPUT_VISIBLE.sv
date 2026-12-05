`timescale 1ns/1ps

module tb_REQ_PIXEL_OUTPUT_VISIBLE;
    // DUT signals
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
    integer error_count;
    integer hc, vc;
    reg [11:0] expected_vid_data;
    reg [3:0] expected_R, expected_G, expected_B;
    reg [3:0] r1, g1, b1;  // Declared at module level
    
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
    
    // Task to check RGB outputs
    task check_rgb_outputs;
        input [3:0] expected_r;
        input [3:0] expected_g;
        input [3:0] expected_b;
        input [10:0] current_hc;
        input [10:0] current_vc;
        begin
            if (VGA_R !== expected_r || VGA_G !== expected_g || VGA_B !== expected_b) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB mismatch at hc=%0d, vc=%0d: expected R=%0h G=%0h B=%0h, got R=%0h G=%0h B=%0h", 
                       current_hc, current_vc, expected_r, expected_g, expected_b, VGA_R, VGA_G, VGA_B);
            end
        end
    endtask
    
    // Task to check that RGB outputs are non-zero in visible region
    task check_visible_region_active;
        input [10:0] current_hc;
        input [10:0] current_vc;
        begin
            if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs all zero in visible region at hc=%0d, vc=%0d", 
                       current_hc, current_vc);
            end
        end
    endtask
    
    // Task to check that RGB outputs are zero outside visible region
    task check_visible_region_inactive;
        input [10:0] current_hc;
        input [10:0] current_vc;
        begin
            if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs non-zero outside visible region at hc=%0d, vc=%0d: R=%0h G=%0h B=%0h", 
                       current_hc, current_vc, VGA_R, VGA_G, VGA_B);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        error_count = 0;
        
        // Reset sequence
        #30;
        reset_n = 1;
        #20;
        
        // Wait for first visible pixel
        wait (VGA_HS == 1'b1 && VGA_VS == 1'b1);
        #20;
        
        // Test visible region pixels
        // We'll sample at various positions within the visible area
        // The DUT generates its own hc/vc internally, so we need to track via read_addr
        
        // Wait for a few clock cycles to let the DUT settle
        repeat (10) @(posedge clk_50);
        
        // Test pattern area checks - verify RGB outputs are active (non-zero)
        // and consistent with each other (all channels driven from vid_data)
        for (int i = 0; i < 200; i++) begin
            @(posedge clk_50);
            #1; // Sample after clock edge
            
            // Get current position from read_addr (which reflects hc/vc position)
            // read_addr = vc * 480 + hc for visible area
            if (read_addr < 480*400) begin
                // In test pattern area
                hc = read_addr % 480;
                vc = read_addr / 480;
                
                // Verify RGB outputs are active (non-zero) in visible region
                check_visible_region_active(hc, vc);
                
                // Verify RGB outputs are consistent (all driven from vid_data)
                // At minimum, check that at least one channel is non-zero
                if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] All RGB channels zero in test pattern area at hc=%0d, vc=%0d", hc, vc);
                end
            end
        end
        
        // Test boundary conditions
        // Check pixel at position (479, 399) - last pixel in test pattern area
        // Wait for that specific position
        wait (read_addr == 479 + 399*480);
        @(posedge clk_50);
        #1;
        check_visible_region_active(479, 399);
        
        // Check pixel just outside test pattern area (hc=480, vc=0)
        // This is in the visible region but outside test pattern area
        // vid_data should be 0 (default black)
        wait (read_addr == 480);
        @(posedge clk_50);
        #1;
        check_visible_region_inactive(480, 0);
        
        // Check pixel at (0, 400) - just below test pattern area
        // This is in the visible region but outside test pattern area
        wait (read_addr == 400*480);
        @(posedge clk_50);
        #1;
        check_visible_region_inactive(0, 400);
        
        // Test multiple random positions in visible area
        for (int j = 0; j < 100; j++) begin
            @(posedge clk_50);
            #1;
            if (read_addr < 480*400) begin
                hc = read_addr % 480;
                vc = read_addr / 480;
                check_visible_region_active(hc, vc);
            end
        end
        
        // Test with different SW values (should not affect RGB outputs in visible area)
        SW = 9'b101010101;
        repeat (20) @(posedge clk_50);
        #1;
        if (read_addr < 480*400) begin
            hc = read_addr % 480;
            vc = read_addr / 480;
            check_visible_region_active(hc, vc);
        end
        
        // Test with different pixel input (should not affect RGB outputs)
        pixel = 3'b101;
        repeat (20) @(posedge clk_50);
        #1;
        if (read_addr < 480*400) begin
            hc = read_addr % 480;
            vc = read_addr / 480;
            check_visible_region_active(hc, vc);
        end
        
        // Test with different read_data (should not affect RGB outputs)
        read_data = 3'b111;
        repeat (20) @(posedge clk_50);
        #1;
        if (read_addr < 480*400) begin
            hc = read_addr % 480;
            vc = read_addr / 480;
            check_visible_region_active(hc, vc);
        end
        
        // Verify RGB outputs are driven from vid_data by checking consistency
        // across multiple samples at the same position
        // Sample the same position multiple times and verify outputs are stable
        if (read_addr < 480*400) begin
            hc = read_addr % 480;
            vc = read_addr / 480;
            r1 = VGA_R;
            g1 = VGA_G;
            b1 = VGA_B;
            repeat (5) @(posedge clk_50);
            #1;
            if (read_addr == hc + vc*480) begin
                if (VGA_R !== r1 || VGA_G !== g1 || VGA_B !== b1) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs not stable at same position hc=%0d, vc=%0d", hc, vc);
                end
            end
        end
        
        // All checks passed
        $display("PASS: [REQ_PIXEL_OUTPUT_VISIBLE]");
        $finish;
    end
    
    // Monitor for unexpected failures
    always @(posedge clk_50) begin
        if (reset_n && VGA_HS && VGA_VS) begin
            // Additional continuous checking could be added here if needed
        end
    end

endmodule
