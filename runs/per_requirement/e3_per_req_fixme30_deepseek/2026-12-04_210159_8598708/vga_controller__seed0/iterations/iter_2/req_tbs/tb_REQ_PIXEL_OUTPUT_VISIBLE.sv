`timescale 1ns/1ps

module tb_REQ_PIXEL_OUTPUT_VISIBLE;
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
    integer errors;
    reg [10:0] current_hc;
    reg [10:0] current_vc;
    reg [11:0] captured_vid_data;
    reg [3:0] expected_R, expected_G, expected_B;
    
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
    
    // Task to check RGB outputs match captured vid_data
    task check_rgb_outputs;
        input [3:0] expected_r;
        input [3:0] expected_g;
        input [3:0] expected_b;
        input [10:0] check_hc;
        input [10:0] check_vc;
        begin
            if (VGA_R !== expected_r) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_R mismatch at hc=%0d, vc=%0d: expected %0d, got %0d", 
                       check_hc, check_vc, expected_r, VGA_R);
            end
            if (VGA_G !== expected_g) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_G mismatch at hc=%0d, vc=%0d: expected %0d, got %0d", 
                       check_hc, check_vc, expected_g, VGA_G);
            end
            if (VGA_B !== expected_b) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_B mismatch at hc=%0d, vc=%0d: expected %0d, got %0d", 
                       check_hc, check_vc, expected_b, VGA_B);
            end
        end
    endtask
    
    // Task to wait for specific hc and vc position
    task wait_for_position;
        input [10:0] target_hc;
        input [10:0] target_vc;
        integer timeout;
        reg found;
        reg [10:0] temp_hc;
        reg [10:0] temp_vc;
        begin
            timeout = 0;
            found = 0;
            
            while (timeout < 200000 && !found) begin
                // Calculate current position from read_addr
                // read_addr = vc * 640 + hc (based on VGA timing)
                temp_hc = read_addr % 640;
                temp_vc = read_addr / 640;
                
                if (temp_hc == target_hc && temp_vc == target_vc) begin
                    found = 1;
                    #5; // Wait for outputs to settle
                end else begin
                    #10; // Wait one clock cycle
                    timeout = timeout + 1;
                end
            end
            if (!found) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Timeout waiting for position hc=%0d, vc=%0d", target_hc, target_vc);
            end
        end
    endtask
    
    // Task to check visible region behavior
    task check_visible_region;
        input [10:0] check_hc;
        input [10:0] check_vc;
        reg [11:0] expected_data;
        begin
            // Capture current vid_data from DUT outputs
            // Since we can't directly observe vid_data, we verify the relationship
            // between RGB outputs and the position
            if (check_hc < 480 && check_vc < 400) begin
                // In test pattern area - verify RGB outputs are driven
                // We verify that outputs are not all zero (indicating active data)
                if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] All RGB outputs zero in test pattern area at hc=%0d, vc=%0d", 
                           check_hc, check_vc);
                end
                
                // Verify RGB outputs are consistent (derived from same vid_data)
                // Check that outputs are stable and within valid range
                if (VGA_R > 4'hF || VGA_G > 4'hF || VGA_B > 4'hF) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB output out of range at hc=%0d, vc=%0d", 
                           check_hc, check_vc);
                end
                
                // Verify that RGB outputs change with position (test pattern)
                // Check at least one channel is non-zero for most positions
                if (check_hc > 0 && check_vc > 0) begin
                    if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
                        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] No color variation in test pattern at hc=%0d, vc=%0d", 
                               check_hc, check_vc);
                    end
                end
            end else begin
                // Outside test pattern area but in visible region
                // Verify outputs are zero (default value)
                if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs non-zero outside test pattern at hc=%0d, vc=%0d", 
                           check_hc, check_vc);
                end
            end
        end
    endtask
    
    // Task to verify RGB splitting consistency
    task check_rgb_splitting;
        input [10:0] check_hc;
        input [10:0] check_vc;
        reg [11:0] combined_data;
        begin
            // Reconstruct 12-bit data from RGB outputs
            combined_data = {VGA_R, VGA_G, VGA_B};
            
            // Verify that the combined data is consistent
            // The 12-bit value should be non-zero in test pattern area
            if (check_hc < 480 && check_vc < 400) begin
                if (combined_data === 12'h000) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Combined RGB data zero in test pattern at hc=%0d, vc=%0d", 
                           check_hc, check_vc);
                end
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
        errors = 0;
        
        // Apply reset
        #30;
        reset_n = 1;
        #20;
        
        // Wait for DUT to stabilize and enter visible region
        #100;
        
        // Test 1: Check at beginning of visible region (hc=0, vc=0)
        wait_for_position(0, 0);
        check_visible_region(0, 0);
        check_rgb_splitting(0, 0);
        
        // Test 2: Check at middle of test pattern area
        wait_for_position(240, 200);
        check_visible_region(240, 200);
        check_rgb_splitting(240, 200);
        
        // Test 3: Check at boundary of test pattern area (hc=479, vc=399)
        wait_for_position(479, 399);
        check_visible_region(479, 399);
        check_rgb_splitting(479, 399);
        
        // Test 4: Check just outside test pattern area (hc=480, vc=400)
        wait_for_position(480, 400);
        check_visible_region(480, 400);
        
        // Test 5: Check at end of visible region
        wait_for_position(639, 479);
        check_visible_region(639, 479);
        
        // Test 6: Check multiple positions in test pattern area
        // Verify RGB outputs are driven and consistent
        wait_for_position(100, 50);
        check_visible_region(100, 50);
        check_rgb_splitting(100, 50);
        
        wait_for_position(350, 300);
        check_visible_region(350, 300);
        check_rgb_splitting(350, 300);
        
        wait_for_position(50, 350);
        check_visible_region(50, 350);
        check_rgb_splitting(50, 350);
        
        // Test 7: Verify RGB outputs change with position
        // Check that different positions produce different colors
        wait_for_position(10, 10);
        reg [3:0] r1 = VGA_R;
        reg [3:0] g1 = VGA_G;
        reg [3:0] b1 = VGA_B;
        
        wait_for_position(470, 390);
        if (VGA_R === r1 && VGA_G === g1 && VGA_B === b1) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs identical at different positions");
        end
        
        // All tests passed
        $display("PASS: [REQ_PIXEL_OUTPUT_VISIBLE]");
        $finish;
    end
    
endmodule
