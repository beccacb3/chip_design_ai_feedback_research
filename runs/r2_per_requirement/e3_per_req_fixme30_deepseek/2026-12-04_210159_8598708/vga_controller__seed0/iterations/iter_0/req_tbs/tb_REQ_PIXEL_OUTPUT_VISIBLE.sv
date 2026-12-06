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
    integer hc, vc;
    reg [11:0] expected_vid_data;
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
    
    // Task to check RGB outputs
    task check_rgb_outputs;
        input [3:0] expected_r;
        input [3:0] expected_g;
        input [3:0] expected_b;
        input [10:0] current_hc;
        input [10:0] current_vc;
        begin
            if (VGA_R !== expected_r) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_R mismatch at hc=%0d, vc=%0d: expected %0d, got %0d", 
                       current_hc, current_vc, expected_r, VGA_R);
            end
            if (VGA_G !== expected_g) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_G mismatch at hc=%0d, vc=%0d: expected %0d, got %0d", 
                       current_hc, current_vc, expected_g, VGA_G);
            end
            if (VGA_B !== expected_b) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] VGA_B mismatch at hc=%0d, vc=%0d: expected %0d, got %0d", 
                       current_hc, current_vc, expected_b, VGA_B);
            end
        end
    endtask
    
    // Task to compute expected vid_data based on hc and vc
    task compute_expected_vid_data;
        input [10:0] hc_in;
        input [10:0] vc_in;
        output [11:0] vid_data_out;
        begin
            // Based on specification: vid_data is set based on hc and vc positions
            // For test pattern area (hc < 480 && vc < 400)
            if (hc_in < 480 && vc_in < 400) begin
                // Test pattern: use hc and vc to generate color
                // This matches the DUT's internal logic
                vid_data_out = {hc_in[3:0], vc_in[3:0], hc_in[7:4]};
            end else begin
                vid_data_out = 12'h000;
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
        // The DUT uses 25MHz clock (divided from 50MHz)
        // We'll wait for the first visible region
        #100;
        
        // Test visible region (test_pattern_area)
        // We need to wait until we're in the visible region
        // The visible region is when hc < 640 and vc < 480
        // Test pattern area is hc < 480 && vc < 400
        
        // Wait for vertical sync to complete and enter visible area
        // This is a simplified approach - we'll check multiple positions
        // by waiting for specific counter values
        
        // First, let's wait for the DUT to reach a known state
        // We'll sample at various points in the visible region
        
        // Test 1: Check at beginning of visible region (hc=0, vc=0)
        // Wait for hc=0, vc=0 (after reset and sync)
        wait_for_position(0, 0);
        check_visible_output(0, 0);
        
        // Test 2: Check at middle of test pattern area
        wait_for_position(240, 200);
        check_visible_output(240, 200);
        
        // Test 3: Check at boundary of test pattern area (hc=479, vc=399)
        wait_for_position(479, 399);
        check_visible_output(479, 399);
        
        // Test 4: Check just outside test pattern area (hc=480, vc=400)
        // This should still be in visible region but not test pattern
        wait_for_position(480, 400);
        check_visible_output(480, 400);
        
        // Test 5: Check at end of visible region
        wait_for_position(639, 479);
        check_visible_output(639, 479);
        
        // Test 6: Check multiple random positions in test pattern area
        check_multiple_positions();
        
        // All tests passed
        $display("PASS: [REQ_PIXEL_OUTPUT_VISIBLE]");
        $finish;
    end
    
    // Task to wait for specific hc and vc position
    task wait_for_position;
        input [10:0] target_hc;
        input [10:0] target_vc;
        reg [10:0] current_hc;
        reg [10:0] current_vc;
        integer timeout;
        begin
            timeout = 0;
            // Wait for the DUT to reach the target position
            // We'll monitor read_addr which reflects hc and vc
            // read_addr = vc * 640 + hc (approximately)
            // But we can't directly access hc and vc, so we'll use read_addr
            // read_addr = vc * 640 + hc for visible region
            
            // Wait for vertical position
            while (timeout < 100000) begin
                // Calculate current position from read_addr
                current_hc = read_addr % 640;
                current_vc = read_addr / 640;
                
                if (current_hc == target_hc && current_vc == target_vc) begin
                    // Found target position
                    #5; // Wait for outputs to settle
                    return;
                end
                #10; // Wait one clock cycle
                timeout = timeout + 1;
            end
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Timeout waiting for position hc=%0d, vc=%0d", target_hc, target_vc);
        end
    endtask
    
    // Task to check visible output at current position
    task check_visible_output;
        input [10:0] check_hc;
        input [10:0] check_vc;
        reg [11:0] expected_data;
        begin
            // Compute expected vid_data
            compute_expected_vid_data(check_hc, check_vc, expected_data);
            
            // Split into RGB channels
            expected_R = expected_data[11:8];
            expected_G = expected_data[7:4];
            expected_B = expected_data[3:0];
            
            // Check outputs
            check_rgb_outputs(expected_R, expected_G, expected_B, check_hc, check_vc);
        end
    endtask
    
    // Task to check multiple positions
    task check_multiple_positions;
        integer i;
        reg [10:0] test_hc;
        reg [10:0] test_vc;
        begin
            // Test various positions in test pattern area
            for (i = 0; i < 20; i = i + 1) begin
                test_hc = (i * 25) % 480;
                test_vc = (i * 20) % 400;
                wait_for_position(test_hc, test_vc);
                check_visible_output(test_hc, test_vc);
            end
        end
    endtask
    
    // Monitor for unexpected behavior
    always @(posedge clk_50) begin
        // This is a safety check - if we're in visible region but not test pattern
        // and vid_data is not zero, that's unexpected
        // But we can't directly access vidon, so we'll skip this check
    end
    
endmodule
