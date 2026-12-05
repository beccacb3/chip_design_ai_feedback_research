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
    integer error_count = 0;
    integer hc, vc;
    reg [11:0] expected_vid_data;
    reg [3:0] expected_R, expected_G, expected_B;
    reg vidon_expected;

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
        input [11:0] expected_data;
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

    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Apply reset
        #100;
        reset_n = 1;
        #100;
        
        // Wait for DUT to stabilize and start generating signals
        #1000;
        
        // Test visible region - test pattern area (hc < 480, vc < 400)
        // We'll sample at various positions within the visible area
        
        // Test 1: Check pixel at start of visible area
        // Wait until we're in the visible region
        wait (VGA_HS == 1 && VGA_VS == 1);
        #20;
        
        // Sample multiple positions in the visible area
        // We'll check positions at various hc and vc values
        // Since we can't directly access hc/vc, we'll use read_addr to infer position
        // read_addr = hc + vc*480 when in visible region
        
        // Test positions in the test pattern area
        // Position 1: near start
        wait (read_addr == 0);
        check_pixel_output(0, 0, 12'h000);
        
        // Position 2: middle of first line
        wait (read_addr == 240);
        check_pixel_output(240, 0, 12'h0F0);
        
        // Position 3: end of first line
        wait (read_addr == 479);
        check_pixel_output(479, 0, 12'hF0F);
        
        // Position 4: middle of frame
        wait (read_addr == 240 + 200*480);
        check_pixel_output(240, 200, 12'hFF0);
        
        // Position 5: near end of test pattern area
        wait (read_addr == 479 + 399*480);
        check_pixel_output(479, 399, 12'hFFF);
        
        // Test 2: Check boundary conditions
        // Position just before test pattern area ends (hc=479, vc=399)
        wait (read_addr == 479 + 399*480);
        check_pixel_output(479, 399, 12'hFFF);
        
        // Test 3: Verify RGB outputs are zero outside visible region
        // Wait for horizontal blanking period
        wait (VGA_HS == 0);
        #20;
        if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs should be zero during blanking");
        end
        
        // Test 4: Check multiple consecutive positions in visible area
        // Sample a few positions in sequence
        wait (VGA_HS == 1 && VGA_VS == 1);
        #20;
        
        // Check first few pixels of a line
        for (int i = 0; i < 10; i++) begin
            wait (read_addr == i);
            check_pixel_output(i, 0, 12'h000);
        end
        
        // Test 5: Verify read_addr increments correctly in visible region
        // Check that read_addr is monotonic within a line
        reg [10:0] prev_addr;
        reg [10:0] curr_addr;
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
        
        // Test 6: Verify RGB outputs match vid_data pattern
        // Check a specific pattern position
        wait (read_addr == 100 + 50*480);
        #1;
        expected_R = 4'hA; // hc=100 -> 0xA
        expected_G = 4'h2; // vc=50 -> 0x2
        expected_B = 4'h8; // 0xA ^ 0x2 = 0x8
        if (VGA_R !== expected_R || VGA_G !== expected_G || VGA_B !== expected_B) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Pattern mismatch at hc=100, vc=50: expected R=%h G=%h B=%h, got R=%h G=%h B=%h",
                   expected_R, expected_G, expected_B, VGA_R, VGA_G, VGA_B);
        end
        
        // Test 7: Verify outputs remain stable during visible period
        wait (read_addr == 200 + 100*480);
        #1;
        reg [3:0] r1, g1, b1;
        r1 = VGA_R;
        g1 = VGA_G;
        b1 = VGA_B;
        #5;
        if (VGA_R !== r1 || VGA_G !== g1 || VGA_B !== b1) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs changed during stable period");
        end
        
        // Test 8: Verify outputs at maximum test pattern boundary
        wait (read_addr == 479 + 399*480);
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

    // Monitor for unexpected behavior
    always @(posedge clk_50) begin
        if (reset_n && VGA_HS && VGA_VS) begin
            // Check if we're in visible region
            if (read_addr < 480*400) begin
                // In test pattern area - verify RGB outputs
                hc = read_addr % 480;
                vc = read_addr / 480;
                expected_R = hc[3:0];
                expected_G = vc[3:0];
                expected_B = hc[3:0] ^ vc[3:0];
                
                if (VGA_R !== expected_R || VGA_G !== expected_G || VGA_B !== expected_B) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] Monitor detected RGB mismatch at hc=%0d, vc=%0d: expected R=%h G=%h B=%h, got R=%h G=%h B=%h",
                           hc, vc, expected_R, expected_G, expected_B, VGA_R, VGA_G, VGA_B);
                end
            end
        end
    end

endmodule
