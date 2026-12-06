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
    integer hc, vc;
    reg [3:0] expected_R, expected_G, expected_B;
    reg [10:0] prev_addr;
    reg [10:0] curr_addr;
    reg [3:0] r1, g1, b1;
    reg frame_sync_done;
    reg [3:0] hc_low, vc_low;
    reg [11:0] expected_vid_data;

    // Clock generation: 50MHz -> 20ns period
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50;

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

    // Task to check RGB outputs at a specific position
    task check_pixel_output;
        input integer hc_pos;
        input integer vc_pos;
        begin
            // Wait for the DUT to settle at this position
            @(posedge clk_50);
            #1; // Small delay to avoid race conditions
            
            // Check if we're in visible region and test pattern area
            if (hc_pos < 480 && vc_pos < 400) begin
                // Expected vid_data based on specification (test pattern)
                // The spec says vid_data is set based on hc and vc positions
                // For this test, we'll use the pattern: R=hc[3:0], G=vc[3:0], B=hc[3:0]^vc[3:0]
                expected_R = hc_pos[3:0];
                expected_G = vc_pos[3:0];
                expected_B = hc_pos[3:0] ^ vc_pos[3:0];
                
                if (VGA_R !== expected_R || VGA_G !== expected_G || VGA_B !== expected_B) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB mismatch at hc=%0d, vc=%0d: expected R=%h G=%h B=%h, got R=%h G=%h B=%h",
                           hc_pos, vc_pos, expected_R, expected_G, expected_B, VGA_R, VGA_G, VGA_B);
                end
            end
        end
    endtask

    // Task to wait for a specific read_addr value
    task wait_for_addr;
        input [10:0] target_addr;
        integer timeout_count;
        begin
            timeout_count = 0;
            while (read_addr !== target_addr) begin
                @(posedge clk_50);
                #1;
                timeout_count = timeout_count + 1;
                if (timeout_count > 200000) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Timeout waiting for read_addr=%0d, current=%0d", target_addr, read_addr);
                end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        frame_sync_done = 0;
        
        // Apply reset
        #100;
        reset_n = 1;
        
        // Wait for DUT to stabilize and complete at least one full frame
        // Wait for first VGA_VS falling edge (end of first frame)
        wait (VGA_VS === 0);
        wait (VGA_VS === 1);
        wait (VGA_VS === 0);
        frame_sync_done = 1;
        
        // Wait for visible region start
        wait (VGA_HS === 1 && VGA_VS === 1);
        #20;
        
        // Test 1: Check pixel at start of visible area
        wait_for_addr(0);
        check_pixel_output(0, 0);
        
        // Test 2: Check pixel in middle of first line
        wait_for_addr(240);
        check_pixel_output(240, 0);
        
        // Test 3: Check pixel at end of first line
        wait_for_addr(479);
        check_pixel_output(479, 0);
        
        // Test 4: Check pixel in middle of frame
        wait_for_addr(240 + 200*480);
        check_pixel_output(240, 200);
        
        // Test 5: Check pixel near end of test pattern area
        wait_for_addr(479 + 399*480);
        check_pixel_output(479, 399);
        
        // Test 6: Verify RGB outputs are zero outside visible region
        // Wait for horizontal blanking period
        wait (VGA_HS === 0);
        #20;
        if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs should be zero during blanking");
        end
        
        // Test 7: Check multiple consecutive positions in visible area
        wait (VGA_HS === 1 && VGA_VS === 1);
        #20;
        
        // Check first few pixels of a line
        for (int i = 0; i < 10; i++) begin
            wait_for_addr(i);
            check_pixel_output(i, 0);
        end
        
        // Test 8: Verify read_addr increments correctly in visible region
        // Sample a few addresses in sequence
        wait_for_addr(0);
        prev_addr = 0;
        
        // Sample a few addresses in sequence
        for (int i = 0; i < 5; i++) begin
            @(posedge clk_50);
            #1;
            curr_addr = read_addr;
            if (curr_addr != prev_addr + 1) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] read_addr not incrementing correctly: expected %0d, got %0d", prev_addr+1, curr_addr);
            end
            prev_addr = curr_addr;
        end
        
        // Test 9: Verify RGB outputs match vid_data pattern
        // Check a specific pattern position
        wait_for_addr(100 + 50*480);
        #1;
        expected_R = 4'hA; // hc=100 -> 0xA
        expected_G = 4'h2; // vc=50 -> 0x2
        expected_B = 4'h8; // 0xA ^ 0x2 = 0x8
        if (VGA_R !== expected_R || VGA_G !== expected_G || VGA_B !== expected_B) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Pattern mismatch at hc=100, vc=50: expected R=%h G=%h B=%h, got R=%h G=%h B=%h",
                   expected_R, expected_G, expected_B, VGA_R, VGA_G, VGA_B);
        end
        
        // Test 10: Verify outputs remain stable during visible period
        wait_for_addr(200 + 100*480);
        #1;
        r1 = VGA_R;
        g1 = VGA_G;
        b1 = VGA_B;
        #5;
        if (VGA_R !== r1 || VGA_G !== g1 || VGA_B !== b1) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs changed during stable period");
        end
        
        // Test 11: Verify outputs at maximum test pattern boundary
        wait_for_addr(479 + 399*480);
        #1;
        expected_R = 4'hF; // hc=479 -> 0xF
        expected_G = 4'hF; // vc=399 -> 0xF
        expected_B = 4'h0; // 0xF ^ 0xF = 0x0
        if (VGA_R !== expected_R || VGA_G !== expected_G || VGA_B !== expected_B) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Boundary mismatch at hc=479, vc=399: expected R=%h G=%h B=%h, got R=%h G=%h B=%h",
                   expected_R, expected_G, expected_B, VGA_R, VGA_G, VGA_B);
        end
        
        // All tests passed
        $display("PASS: [REQ_PIXEL_OUTPUT_VISIBLE]");
        $finish;
    end

    // Monitor for unexpected behavior - only after frame sync
    always @(posedge clk_50) begin
        if (frame_sync_done && reset_n && VGA_HS === 1 && VGA_VS === 1) begin
            // Check if we're in visible region
            if (read_addr < 480*400) begin
                // In test pattern area - verify RGB outputs
                hc = read_addr % 480;
                vc = read_addr / 480;
                hc_low = hc[3:0];
                vc_low = vc[3:0];
                expected_R = hc_low;
                expected_G = vc_low;
                expected_B = hc_low ^ vc_low;
                
                if (VGA_R !== expected_R || VGA_G !== expected_G || VGA_B !== expected_B) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Monitor detected RGB mismatch at hc=%0d, vc=%0d: expected R=%h G=%h B=%h, got R=%h G=%h B=%h",
                           hc, vc, expected_R, expected_G, expected_B, VGA_R, VGA_G, VGA_B);
                end
            end
        end
    end

endmodule
