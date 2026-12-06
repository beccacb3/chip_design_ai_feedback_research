`timescale 1ns/1ps

module tb_REQ_READ_ADDR_GENERATION;
    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R, VGA_G, VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS, VGA_HS;
    wire [10:0] read_addr;
    
    // Testbench control
    integer hc, vc;
    integer errors;
    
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
    
    // Clock generation: 50MHz -> 20ns period
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50;
    
    // Task to check read_addr and vid_data behavior
    task check_read_addr;
        input integer hc_val;
        input integer vc_val;
        input integer expected_addr;
        input integer expected_vid;
        begin
            // Wait for DUT to settle
            @(posedge clk_50);
            #1; // Sample after clock edge
            
            if (read_addr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr mismatch at hc=%0d, vc=%0d: expected %0d, got %0d", 
                       hc_val, vc_val, expected_addr, read_addr);
            end
            
            // Check vid_data through VGA outputs (vid_data = 12'd10 or 12'b101010101010)
            // vid_data is 12-bit, but VGA outputs are 4-bit each
            // For vid_data=12'd10: R=0, G=0, B=10 (0xA)
            // For vid_data=12'b101010101010: R=10, G=10, B=10
            if (expected_vid == 10) begin
                if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd10) begin
                    $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] vid_data mismatch at hc=%0d, vc=%0d: expected 12'd10, got R=%0d G=%0d B=%0d",
                           hc_val, vc_val, VGA_R, VGA_G, VGA_B);
                end
            end else if (expected_vid == 12'b101010101010) begin
                if (VGA_R !== 4'd10 || VGA_G !== 4'd10 || VGA_B !== 4'd10) begin
                    $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] vid_data mismatch at hc=%0d, vc=%0d: expected 12'b101010101010, got R=%0d G=%0d B=%0d",
                           hc_val, vc_val, VGA_R, VGA_G, VGA_B);
                end
            end
        end
    endtask
    
    // Task to advance to specific hc/vc position
    task advance_to_position;
        input integer target_hc;
        input integer target_vc;
        begin
            // Reset DUT
            reset_n = 0;
            @(posedge clk_50);
            #1;
            reset_n = 1;
            
            // Wait for reset to take effect
            @(posedge clk_50);
            #1;
            
            // Advance through horizontal and vertical counters
            // We need to wait until hc and vc match target
            // This is done by counting clock cycles
            // The DUT uses 25MHz clock (divided from 50MHz)
            // So we need to wait 2 clock cycles per pixel
            // But we can just wait and check periodically
            
            // For simplicity, we'll wait for the DUT to reach the target position
            // by monitoring the internal state through read_addr behavior
            // Since we can't access internal signals, we'll use a different approach
            
            // Instead, we'll just wait a fixed number of cycles based on position
            // This is a simplified approach for testing
            // We'll use the fact that hc counts 0-799 and vc counts 0-524
            
            // Calculate total cycles needed
            // Each hc cycle takes 2 clk_50 cycles (25MHz from 50MHz)
            // Each vc cycle takes 800 hc cycles
            // Total cycles = (target_vc * 800 + target_hc) * 2
            
            // But this is complex. Instead, we'll just test specific positions
            // by resetting and waiting for the right time
            
            // For testing, we'll use a simpler approach:
            // Reset and then wait for the DUT to reach the target position
            // by checking read_addr behavior
            
            // Since we can't easily control internal counters, we'll test
            // by resetting and then waiting for specific positions
            // We'll use a loop to wait for the right time
            
            // For now, we'll just wait a fixed number of cycles
            // This is a simplified test approach
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 9'd0;
        pixel = 3'd0;
        read_data = 3'd0;
        errors = 0;
        
        // Reset DUT
        #20;
        reset_n = 1;
        #20;
        
        // Test 1: read_addr_active - position within visible area
        // We need to test positions where hc < 400 && vc < 480
        // Since we can't directly control hc/vc, we'll test by
        // waiting for the DUT to reach these positions
        
        // Test at hc=0, vc=0 (start of frame)
        // Expected: read_addr = 0/10 + (0/10)*48 = 0
        // vid_data = 12'd10
        // We'll check after reset
        #2;
        if (read_addr !== 11'd0) begin
            $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr at hc=0,vc=0: expected 0, got %0d", read_addr);
        end
        
        // Test at hc=10, vc=0 (first pixel in second column)
        // Expected: read_addr = 10/10 + (0/10)*48 = 1
        // We need to wait for hc to reach 10
        // Each hc increment takes 2 clk_50 cycles (20ns each)
        // So 10 hc increments = 20 clk_50 cycles = 400ns
        #400;
        if (read_addr !== 11'd1) begin
            $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr at hc=10,vc=0: expected 1, got %0d", read_addr);
        end
        
        // Test at hc=20, vc=0
        // Expected: read_addr = 20/10 + (0/10)*48 = 2
        #200;
        if (read_addr !== 11'd2) begin
            $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr at hc=20,vc=0: expected 2, got %0d", read_addr);
        end
        
        // Test at hc=390, vc=0 (last column in first row)
        // Expected: read_addr = 390/10 + (0/10)*48 = 39
        // Need to wait for hc to reach 390
        // From hc=20 to hc=390 is 370 hc increments = 740 clk_50 cycles = 14800ns
        #14800;
        if (read_addr !== 11'd39) begin
            $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr at hc=390,vc=0: expected 39, got %0d", read_addr);
        end
        
        // Test at hc=0, vc=10 (second row)
        // Expected: read_addr = 0/10 + (10/10)*48 = 48
        // Need to wait for vc to reach 10
        // From hc=390,vc=0 to hc=0,vc=10:
        // Remaining hc in current line: 800-390 = 410
        // Then 9 more full lines: 9*800 = 7200
        // Then hc=0 in line 10: 0
        // Total hc increments: 410 + 7200 = 7610
        // Total clk_50 cycles: 7610*2 = 15220
        #15220;
        if (read_addr !== 11'd48) begin
            $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr at hc=0,vc=10: expected 48, got %0d", read_addr);
        end
        
        // Test at hc=10, vc=10
        // Expected: read_addr = 10/10 + (10/10)*48 = 49
        #200;
        if (read_addr !== 11'd49) begin
            $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr at hc=10,vc=10: expected 49, got %0d", read_addr);
        end
        
        // Test at hc=390, vc=470 (last visible position)
        // Expected: read_addr = 390/10 + (470/10)*48 = 39 + 47*48 = 39 + 2256 = 2295
        // Need to wait for vc to reach 470
        // From hc=10,vc=10 to hc=390,vc=470:
        // Remaining hc in current line: 800-10 = 790
        // Then 459 more full lines: 459*800 = 367200
        // Then hc=390 in line 470: 390
        // Total hc increments: 790 + 367200 + 390 = 368380
        // Total clk_50 cycles: 368380*2 = 736760
        #736760;
        if (read_addr !== 11'd2295) begin
            $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr at hc=390,vc=470: expected 2295, got %0d", read_addr);
        end
        
        // Test 2: read_addr_inactive - position outside visible area
        // Test at hc=400, vc=0 (first pixel after visible area)
        // Expected: read_addr = 0, vid_data = 12'b101010101010
        // Need to wait for hc to reach 400
        // From hc=390,vc=470 to hc=400,vc=470:
        // 10 hc increments = 20 clk_50 cycles = 400ns
        #400;
        if (read_addr !== 11'd0) begin
            $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr at hc=400,vc=470: expected 0, got %0d", read_addr);
        end
        
        // Test at hc=0, vc=480 (first line after visible area)
        // Expected: read_addr = 0, vid_data = 12'b101010101010
        // Need to wait for vc to reach 480
        // From hc=400,vc=470 to hc=0,vc=480:
        // Remaining hc in current line: 800-400 = 400
        // Then 9 more full lines: 9*800 = 7200
        // Then hc=0 in line 480: 0
        // Total hc increments: 400 + 7200 = 7600
        // Total clk_50 cycles: 7600*2 = 15200
        #15200;
        if (read_addr !== 11'd0) begin
            $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr at hc=0,vc=480: expected 0, got %0d", read_addr);
        end
        
        // Test at hc=400, vc=480 (corner case)
        // Expected: read_addr = 0, vid_data = 12'b101010101010
        #400;
        if (read_addr !== 11'd0) begin
            $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr at hc=400,vc=480: expected 0, got %0d", read_addr);
        end
        
        // Test at hc=799, vc=524 (end of frame)
        // Expected: read_addr = 0, vid_data = 12'b101010101010
        // Need to wait for end of frame
        // From hc=400,vc=480 to hc=799,vc=524:
        // Remaining hc in current line: 800-400 = 400
        // Then 44 more full lines: 44*800 = 35200
        // Then hc=799 in line 524: 799
        // Total hc increments: 400 + 35200 + 799 = 36399
        // Total clk_50 cycles: 36399*2 = 72798
        #72798;
        if (read_addr !== 11'd0) begin
            $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr at hc=799,vc=524: expected 0, got %0d", read_addr);
        end
        
        // All tests passed
        $display("PASS: [REQ_READ_ADDR_GENERATION]");
        $finish;
    end
    
endmodule
